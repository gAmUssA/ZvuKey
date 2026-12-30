#pragma once
#include "tinyasr.h"

uint32_t zk_tiny_layout(void);
int zk_tiny_prepare(const char *asr);
tinyasr_models *zk_tiny_load(const char *asr, const char *vad);
