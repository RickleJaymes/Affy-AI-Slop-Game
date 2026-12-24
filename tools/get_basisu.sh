#!/usr/bin/env bash
# Builds the Basis Universal encoder in the version Godot 4.8 reads, for tools/squeeze.py. Needs git and g++, takes half a minute.
# Usage: tools/get_basisu.sh <where to put the program>
set -eu
OUT="$(realpath -m "$1")"
[ -x "$OUT" ] && exit 0
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
git clone -q --filter=blob:none --no-checkout https://github.com/BinomialLLC/basis_universal.git "$TMP/src"
cd "$TMP/src"
git sparse-checkout set --no-cone '/*.*' /encoder /transcoder /zstd
git checkout -q b1110111d4a93c7dd7de93ce3d9ed8fcdfd114f2
mkdir o
ls encoder/*.cpp encoder/3rdparty/*.cpp transcoder/basisu_transcoder.cpp basisu_tool.cpp | xargs -P "$(nproc)" -I{} sh -c \
  'g++ -std=c++17 -O2 -msse4.1 -DBASISU_SUPPORT_SSE=1 -DBASISU_SUPPORT_KTX2_ZSTD=1 -fno-strict-aliasing -w -c {} -o o/$(basename {} .cpp).o'
gcc -O2 -w -c zstd/zstd.c -o o/zstd.o
mkdir -p "$(dirname "$OUT")"
g++ o/*.o -o "$OUT" -lpthread
