#include "RussianInference.h"

#include <onnxruntime_cxx_api.h>
#include <algorithm>
#include <cmath>
#include <vector>

namespace {
constexpr size_t editCount = 842;
constexpr int64_t vocabularySize = 120138;
constexpr double threshold = 0.8;

bool confident(const float *start, size_t count, size_t target) {
    const auto peak = *std::max_element(start, start + count);
    double total = 0;
    for (size_t i = 0; i < count; ++i) {
        total += std::exp(double(start[i] - peak));
    }
    return std::exp(double(start[target] - peak)) >= threshold * total;
}

bool shapeMatches(const Ort::Value &output, size_t tokens, size_t width) {
    if (!output.IsTensor()) return false;
    const auto info = output.GetTensorTypeAndShapeInfo();
    return info.GetElementType() == ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT &&
        info.GetShape() == std::vector<int64_t>{1, int64_t(tokens), int64_t(width)};
}

bool validInput(const int64_t *tokens, size_t count, const int32_t *positions,
                size_t words, int64_t vocabulary) {
    if (!tokens || !positions || count < 3 || count > 242 || words == 0 || words >= count) return false;
    for (size_t i = 0; i < count; ++i) {
        if (tokens[i] < 0 || tokens[i] >= vocabulary) return false;
    }
    for (size_t i = 0; i < words; ++i) {
        if (positions[i] < 0 || size_t(positions[i]) >= count - 1 ||
            (i > 0 && positions[i] <= positions[i - 1])) return false;
    }
    return true;
}

constexpr size_t punctuationWidth = 33;

// Each RUPunct mark has three case variants. Sum their probabilities so an
// uncertain capital letter cannot decide whether a comma is present.
int32_t punctuation(const float *scores) {
    const auto peak = *std::max_element(scores, scores + punctuationWidth);
    double mass[punctuationWidth / 3] = {};
    double total = 0;
    for (size_t i = 0; i < punctuationWidth; ++i) {
        const double weight = std::exp(double(scores[i] - peak));
        mass[i / 3] += weight;
        total += weight;
    }
    constexpr int32_t noMark = 10;
    const auto best = std::max_element(mass, mass + punctuationWidth / 3);
    return *best >= threshold * total ? int32_t(best - mass) : noMark;
}
}  // namespace

struct ZVKTagger {
    Ort::Env env{ORT_LOGGING_LEVEL_FATAL, "QuickFix"};
    Ort::MemoryInfo memory = Ort::MemoryInfo::CreateCpu(OrtArenaAllocator, OrtMemTypeDefault);
    Ort::Session session{nullptr};

    explicit ZVKTagger(const char *path) {
        Ort::SessionOptions options;
        // The extension can afford read-only file pages, but not a private copy of the weights.
        options.SetGraphOptimizationLevel(GraphOptimizationLevel::ORT_DISABLE_ALL);
        options.SetIntraOpNumThreads(4);
        options.SetInterOpNumThreads(1);
        options.DisableCpuMemArena();
        options.DisableMemPattern();
        options.AddConfigEntry("session.intra_op.allow_spinning", "0");
        options.AddConfigEntry("session.inter_op.allow_spinning", "0");
        options.AddConfigEntry("session.disable_prepacking", "1");
        options.AddConfigEntry("session.use_memory_mapped_ort_model", "1");
        options.AddConfigEntry("session.use_ort_model_bytes_for_initializers", "1");
        session = Ort::Session(env, path, options);
    }

    Ort::Value input(std::vector<int64_t> &values) {
        int64_t shape[] = {1, int64_t(values.size())};
        return Ort::Value::CreateTensor<int64_t>(memory, values.data(), values.size(), shape, 2);
    }

    bool punctuate(const int64_t *tokens, size_t count, const int32_t *positions,
                   size_t words, int32_t *marks) {
        std::vector<int64_t> ids(tokens, tokens + count);
        std::vector<int64_t> mask(count, 1);
        std::vector<int64_t> types(count, 0);
        const char *keys[] = {"input_ids", "attention_mask", "token_type_ids"};
        const char *outputs[] = {"logits"};
        Ort::Value inputs[] = {input(ids), input(mask), input(types)};
        const auto result = session.Run(Ort::RunOptions{nullptr}, keys, inputs, 3, outputs, 1);
        if (result.size() != 1 || !shapeMatches(result[0], count, punctuationWidth)) return false;
        const auto logits = result[0].GetTensorData<float>();
        for (size_t i = 0; i < words; ++i) {
            marks[i] = punctuation(logits + positions[i] * punctuationWidth);
        }
        return true;
    }

    bool predict(const int64_t *tokens, size_t count, const int32_t *positions, size_t words,
                 int32_t *labels) {
        std::vector<int64_t> ids(tokens, tokens + count);
        std::vector<int64_t> mask(count, 1);
        const char *keys[] = {"input_ids", "attention_mask"};
        const char *outputs[] = {"logits_labels", "logits_d"};
        Ort::Value inputs[] = {input(ids), input(mask)};
        const auto result = session.Run(Ort::RunOptions{nullptr}, keys, inputs, 2, outputs, 2);
        if (result.size() != 2 || !shapeMatches(result[0], count, editCount) ||
            !shapeMatches(result[1], count, 2)) return false;

        const auto errors = result[1].GetTensorData<float>();
        const auto edits = result[0].GetTensorData<float>();
        // Require both sentence-level evidence of an error and confidence in each edit.
        bool detected = false;
        for (size_t i = 0; i < words && !detected; ++i) {
            detected = confident(errors + positions[i] * 2, 2, 1);
        }
        for (size_t i = 0; i < words; ++i) {
            labels[i] = 0;
            if (!detected) continue;
            const auto scores = edits + positions[i] * editCount;
            const size_t choice = std::max_element(scores, scores + editCount) - scores;
            if (choice && confident(scores, editCount, choice)) labels[i] = int32_t(choice);
        }
        return true;
    }
};

ZVKTagger *ZVKTaggerOpen(const char *path) {
    if (!path) return nullptr;
    try {
        return new ZVKTagger(path);
    } catch (...) {
        // C++ exceptions cannot cross Swift. A missing session selects the local rules.
        return nullptr;
    }
}

void ZVKTaggerClose(ZVKTagger *tagger) {
    delete tagger;
}

bool ZVKTaggerRun(ZVKTagger *tagger, const int64_t *tokens, size_t count,
                  const int32_t *positions, size_t words, int32_t *labels) {
    if (!tagger || !labels || !validInput(tokens, count, positions, words, vocabularySize)) return false;
    try {
        return tagger->predict(tokens, count, positions, words, labels);
    } catch (...) {
        return false;
    }
}

bool ZVKPunctuationRun(ZVKTagger *tagger, const int64_t *tokens, size_t count,
                       const int32_t *positions, size_t words, int32_t *marks) {
    if (!tagger || !marks || !validInput(tokens, count, positions, words, 83828) ||
        tokens[0] != 2 || tokens[count - 1] != 3 || positions[0] != 1) return false;
    try {
        return tagger->punctuate(tokens, count, positions, words, marks);
    } catch (...) {
        return false;
    }
}
