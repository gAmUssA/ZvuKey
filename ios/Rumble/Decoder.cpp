#include "Rumble.h"
#include "arch/qwen3_asr/decoder.h"
#include "ggml-alloc.h"
#include "ggml-cpu.h"
#include "transcribe-mel.h"
#include <algorithm>
#include <cmath>
#include <memory>
#include <numeric>
#include <stdexcept>

namespace {
using namespace transcribe::qwen3_asr;
constexpr int hidden = 1024;
constexpr int vocabulary = 99630;
constexpr int layers = 14;
constexpr int heads = 8;
constexpr int dimension = 128;
constexpr size_t packedBytes = 279563136;

struct Cache : transcribe::causal_lm::KvCache {
    ~Cache() { free(); }
};

auto context(size_t bytes) {
    auto ctx = ggml_init({bytes, nullptr, true});
    if (!ctx) throw std::bad_alloc();
    return std::unique_ptr<ggml_context, decltype(&ggml_free)>(ctx, ggml_free);
}

// The app has placed the two feed-forward projections side by side. Map the
// pinned layout directly, without loading a tokenizer or copying any weights.
QwenAsrWeights bindWeights(ggml_context *ctx, const void *data) {
    QwenAsrWeights weights{};
    size_t offset = 0;
    auto take = [&](ggml_type type, int width, int rows = 1) {
        auto tensor = ggml_new_tensor_2d(ctx, type, width, rows);
        if (!tensor || ggml_nbytes(tensor) > packedBytes - offset) throw std::invalid_argument("tensor");
        tensor->data = const_cast<uint8_t *>(static_cast<const uint8_t *>(data) + offset);
        offset += ggml_nbytes(tensor);
        return tensor;
    };
    weights.dec_final.norm_w = take(GGML_TYPE_F32, hidden);
    weights.dec_embed.token_w = take(GGML_TYPE_Q8_0, hidden, vocabulary);
    for (int i = 0; i < layers; ++i) {
        const auto format = i == 0 || i == layers - 1 ? GGML_TYPE_Q6_K : GGML_TYPE_Q5_K;
        auto &block = weights.dec_blocks.emplace_back();
        block.attn_k_w = take(GGML_TYPE_Q8_0, hidden, hidden);
        block.attn_k_norm = take(GGML_TYPE_F32, dimension);
        block.norm_attn_w = take(GGML_TYPE_F32, hidden);
        block.attn_o_w = take(format, 2048, hidden);
        block.attn_q_w = take(format, hidden, 2048);
        block.attn_q_norm = take(GGML_TYPE_F32, dimension);
        block.attn_v_w = take(GGML_TYPE_Q8_0, hidden, hidden);
        block.ffn_down_w = take(GGML_TYPE_Q6_K, 3072, hidden);
        block.norm_ffn_w = take(GGML_TYPE_F32, hidden);
        block.ffn_gate_up_w = take(format, hidden, 6144);
    }
    if (offset != packedBytes) throw std::invalid_argument("layout");
    return weights;
}

QwenAsrHParams dimensions() {
    QwenAsrHParams hp{};
    hp.enc_output_dim = hp.dec_hidden = hidden;
    hp.dec_n_layers = layers;
    hp.dec_vocab_size = vocabulary;
    hp.dec_n_heads = 16;
    hp.dec_n_kv_heads = heads;
    hp.dec_head_dim = dimension;
    hp.dec_intermediate = 3072;
    hp.dec_rms_norm_eps = 1e-6f;
    hp.dec_rope_theta = 1000000;
    hp.dec_max_position_embeddings = 65536;
    return hp;
}

int decode(const void *data, const float *audio, int count, int language, int32_t *result, void *state,
           bool (*stop)(void *)) {
    auto tensors = context(256 * ggml_tensor_overhead());
    auto weights = bindWeights(tensors.get(), data);
    auto hp = dimensions();
    std::unique_ptr<ggml_backend, decltype(&ggml_backend_free)> cpu(ggml_backend_cpu_init(), ggml_backend_free);
    if (!cpu) return -1;
    ggml_backend_cpu_set_n_threads(cpu.get(), 4);
    ggml_backend_cpu_set_abort_callback(cpu.get(), stop, state);

    // Prompt and language IDs are from the pinned Kaption asr.json.
    std::vector<int32_t> sequence{99563, 7932, 198, 99624, 99627, 99628, 99564, 198, 99563, 808, 198, 99588};
    const int prefix = static_cast<int>(sequence.size());
    sequence.insert(sequence.end(), count, 99595);
    sequence.insert(sequence.end(), {99589, 99564, 198, 99563, 56032, 198, 10087, language, 99623});
    int past = static_cast<int>(sequence.size());
    const int limit = past + ZK_RUMBLE_MAX_TOKENS;
    Cache cache;
    if (!transcribe::causal_lm::kv_init(cache, cpu.get(), limit, heads, dimension, layers, GGML_TYPE_F16)) return -1;
    auto allocate = [&]() {
        auto ptr = ggml_gallocr_new(ggml_backend_get_default_buffer_type(cpu.get()));
        if (!ptr) throw std::bad_alloc();
        return std::unique_ptr<ggml_gallocr, decltype(&ggml_gallocr_free)>(ptr, ggml_gallocr_free);
    };
    const auto blocked = ggml_fp32_to_fp16(-INFINITY);
    int32_t token;
    {
        auto graph = context(4 << 20);
        auto prefill = build_prefill_graph(graph.get(), weights, hp, cache, past, count, prefix, past - count - prefix,
                                           true, true);
        auto allocator = allocate();
        if (!prefill.graph || !ggml_gallocr_alloc_graph(allocator.get(), prefill.graph)) return -1;
        std::copy(sequence.begin(), sequence.end(), static_cast<int32_t *>(prefill.input_ids_in->data));
        std::copy_n(audio, count * hidden, static_cast<float *>(prefill.enc_out_in->data));
        auto position = static_cast<int32_t *>(prefill.positions_in->data);
        std::iota(position, position + past, 0);
        auto mask = static_cast<ggml_fp16_t *>(prefill.mask_in->data);
        for (int i = 0; i < past; ++i) {
            std::fill_n(mask + i * past, i + 1, 0);
            std::fill(mask + i * past + i + 1, mask + (i + 1) * past, blocked);
        }
        if (ggml_backend_graph_compute(cpu.get(), prefill.graph) != GGML_STATUS_SUCCESS) return -1;
        auto scores = static_cast<const float *>(prefill.out->data);
        auto best = std::max_element(scores, scores + vocabulary);
        if (!std::isfinite(*best)) return -1;
        token = static_cast<int32_t>(best - scores);
    }
    cache.n = cache.head = past;
    auto graph = context(4 << 20);
    auto step = build_step_graph(graph.get(), weights, hp, cache, limit, true);
    auto allocator = allocate();
    if (!step.graph || !ggml_gallocr_alloc_graph(allocator.get(), step.graph)) return -1;
    for (int i = 0; i < ZK_RUMBLE_MAX_TOKENS; ++i, ++past) {
        if (stop(state)) return -1;
        if (token == 99564 || token == 99562) return i;
        if (token < 0 || token >= 99562) return -1;
        result[i] = token;
        *static_cast<int32_t *>(step.input_id_in->data) = token;
        *static_cast<int32_t *>(step.position_in->data) = past;
        *static_cast<int64_t *>(step.kv_idx_in->data) = past;
        auto mask = static_cast<ggml_fp16_t *>(step.mask_in->data);
        std::fill_n(mask, past + 1, 0);
        std::fill(mask + past + 1, mask + limit, blocked);
        if (ggml_backend_graph_compute(cpu.get(), step.graph) != GGML_STATUS_SUCCESS) return -1;
        token = *static_cast<const int32_t *>(step.out->data);
    }
    return -1;
}
} // namespace

bool zk_rumble_mel(const float *pcm, int frames, const float *filters, size_t filterCount, float *features,
                   size_t featureCount) {
    if (!pcm || !features || !filters || frames < 4800 || frames > 128000 || filterCount != 128 * 201 ||
        featureCount != 128 * static_cast<size_t>(frames / 160))
        return false;
    try {
        transcribe::MelConfig config{};
        config.n_fft = 400;
        config.pre_emphasis = 0;
        config.window_type = "hann_periodic";
        config.normalize = "per_utterance";
        config.filterbank.assign(filters, filters + filterCount);
        std::vector<float> mel;
        int rows = 0, cols = 0;
        if (transcribe::MelFrontend(config).compute(pcm, frames, mel, rows, cols, 2) != TRANSCRIBE_OK || rows != 128 ||
            cols != frames / 160 || mel.size() != featureCount)
            return false;
        std::copy(mel.begin(), mel.end(), features);
        return true;
    } catch (const std::exception &) {
        return false;
    }
}

int zk_rumble_decode(const void *weights, size_t bytes, const float *audio, size_t elements, int language,
                     int32_t *tokens, size_t capacity, void *state, bool (*stop)(void *)) {
    if (!weights || !audio || !tokens || !stop || bytes != packedBytes || elements == 0 || elements % hidden != 0 ||
        elements > 104 * hidden || capacity < ZK_RUMBLE_MAX_TOKENS || (language != 7558 && language != 5688) ||
        stop(state))
        return -1;
    try {
        return decode(weights, audio, static_cast<int>(elements / hidden), language, tokens, state, stop);
    } catch (const std::exception &) {
        return -1;
    }
}
