#!/bin/sh
# Build the revived Darwin/PowerPC clang as a cross compiler (run on the build Mac).
#   ./build-cross.sh /path/to/llvm-project /path/to/build
# llvm-project must be at llvmorg-23.1.8 with patches/*.patch applied
# (git am patches/*.patch). Needs cmake and ninja (MacPorts).
set -e
SRC=${1:?llvm-project checkout}; BUILD=${2:?build dir}
cmake -G Ninja -S "$SRC/llvm" -B "$BUILD" \
  -DCMAKE_BUILD_TYPE=Release -DLLVM_ENABLE_ASSERTIONS=ON \
  -DLLVM_TARGETS_TO_BUILD=PowerPC -DLLVM_ENABLE_PROJECTS=clang \
  -DLLVM_PARALLEL_LINK_JOBS=2 -DLLVM_INCLUDE_BENCHMARKS=OFF \
  -DLLVM_INCLUDE_EXAMPLES=OFF -DLLVM_ENABLE_ZSTD=OFF -DLLVM_ENABLE_LIBXML2=OFF \
  -DLLVM_DEFAULT_TARGET_TRIPLE=powerpc-apple-darwin9 \
  -DCMAKE_OSX_ARCHITECTURES=arm64
nice -n 10 ninja -C "$BUILD" -j6 clang llc llvm-mc llvm-objdump
