#include "BlogWebP.h"
#include "src/webp/encode.h"

size_t DAWebPEncode(uint8_t *rgba, int width, int height, int stride, float quality, uint8_t **output) {
    for (int y = 0; y < height; ++y) {
        uint8_t *pixel = rgba + (size_t)y * (size_t)stride;
        for (int x = 0; x < width; ++x, pixel += 4) {
            unsigned alpha = pixel[3];
            if (alpha == 0 || alpha == 255) continue;
            for (int channel = 0; channel < 3; ++channel) {
                unsigned value = pixel[channel];
                pixel[channel] = value >= alpha ? 255 : (uint8_t)((value * 255 + alpha / 2) / alpha);
            }
        }
    }
    return WebPEncodeRGBA(rgba, width, height, stride, quality, output);
}

void DAWebPFree(void *output) {
    WebPFree(output);
}
