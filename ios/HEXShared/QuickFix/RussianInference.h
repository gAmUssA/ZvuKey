#ifndef ZVK_RUSSIAN_INFERENCE_H
#define ZVK_RUSSIAN_INFERENCE_H

#include <stdbool.h>
#include <stdint.h>
#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct ZVKTagger ZVKTagger;

ZVKTagger *ZVKTaggerOpen(const char *path);
void ZVKTaggerClose(ZVKTagger *tagger);

/// Produces one edit label for each word's first subword, including the start token.
bool ZVKTaggerRun(ZVKTagger *tagger, const int64_t *tokens, size_t count,
                  const int32_t *positions, size_t words, int32_t *labels);

/// Produces one punctuation class per word. No word or case replacements.
bool ZVKPunctuationRun(ZVKTagger *tagger, const int64_t *tokens, size_t count,
                       const int32_t *positions, size_t words, int32_t *marks);

#ifdef __cplusplus
}
#endif

#endif
