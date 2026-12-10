#ifndef DREAM_ATLAS_BLOG_WEBP_H
#define DREAM_ATLAS_BLOG_WEBP_H

#include <stddef.h>
#include <stdint.h>

/* Converts premultiplied RGBA in place before encoding. Release output with DAWebPFree. */
size_t DAWebPEncode(uint8_t *rgba, int width, int height, int stride, float quality, uint8_t **output);
void DAWebPFree(void *output);

#endif
