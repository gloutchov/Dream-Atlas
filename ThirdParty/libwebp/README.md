# libwebp 1.6.0

Source [release v1.6.0](https://chromium.googlesource.com/webm/libwebp/+/refs/tags/v1.6.0), commit `4fa21912338357f89e4fd51cf2368325b59e9bd9`.

The upstream [source archive](https://storage.googleapis.com/downloads.webmproject.org/releases/webp/libwebp-1.6.0.tar.gz) has SHA-256 `e4ab7009bf0629fd11982d4c2aa83964cf244cffba7347ecd39019a9e38c4564`. This directory contains its unmodified C sources and headers from `src/dec`, `src/dsp`, `src/enc`, `src/utils`, `src/webp` and `sharpyuv`. `COPYING` and `PATENTS` are distributed in the app bundle.

SwiftPM builds the library from these sources and links it into Dream Atlas. `BlogWebP.c` and `include/BlogWebP.h` expose only encoding to the blog module. To update, verify the upstream tag and archive, replace the same source subset and notices, and rebuild and test the package.
