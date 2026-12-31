#ifndef ZK_RUMBLE_H
#define ZK_RUMBLE_H
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

enum { ZK_RUMBLE_MAX_TOKENS = 96 };

// Mono 16 kHz PCM to 128 rows of log mel energies. All storage is caller-owned.
bool zk_rumble_mel(const float *pcm, int frames, const float *filters, size_t filterCount, float *features,
                   size_t featureCount);

// The caller authenticates the immutable mapping before use. Return a complete
// token count, zero for no words, or -1 for failure (including a missing end token).
int zk_rumble_decode(const void *weights, size_t bytes, const float *audio, size_t elements, int language,
                     int32_t *tokens, size_t capacity, void *state, bool (*stop)(void *));

#ifdef __cplusplus
}
#endif
#endif
