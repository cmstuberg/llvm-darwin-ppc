#!/bin/sh
# Configure a PowerPC-host (powerpc-apple-darwin9) LLVM/clang build, compiled here
# through xcc/xc++ and linked later on the PowerPC Mac.
#   configure-ppchost.sh VERSION   e.g. 23 -> src, build, build-ppchost
#                                       22 -> src-22, build-22, build-ppchost-22
set -e
V=${1:?LLVM major version}
H=$HOME/llvm-ppc
if [ "$V" = 23 ]; then SRC=$H/src; NAT=$H/build; OUT=$H/build-ppchost
else SRC=$H/src-$V; NAT=$H/build-$V; OUT=$H/build-ppchost-$V; fi
export PATH=/opt/local/bin:$PATH XCC_BUILD=$OUT
nice ninja -C "$NAT" llvm-tblgen clang-tblgen clang-tidy-confusable-chars-gen \
  mlir-tblgen mlir-pdll mlir-src-sharder mlir-linalg-ods-yaml-gen mlir-irdl-to-cpp > /dev/null
cmake -G Ninja -S "$SRC/llvm" -B "$OUT" \
  -DCMAKE_C_COMPILER=$H/bin/xcc -DCMAKE_CXX_COMPILER=$H/bin/xc++ \
  -DCMAKE_SYSTEM_NAME=Darwin -DCMAKE_SYSTEM_PROCESSOR=powerpc \
  -DCMAKE_OSX_SYSROOT=$H/sdk/MacOSX10.5.sdk -DCMAKE_OSX_DEPLOYMENT_TARGET=10.5 \
  -DCMAKE_AR=/usr/bin/ar -DCMAKE_RANLIB=/usr/bin/ranlib \
  -DCLANGD_BUILD_XPC=OFF -DHAVE_LINKER_FLAG_LONG_PLT=OFF -DFLANG_ENABLE_FLANG_RT=OFF \
  -DCMAKE_BUILD_TYPE=Release -DLLVM_ENABLE_ASSERTIONS=ON \
  -DCMAKE_INSTALL_PREFIX=/opt/local/libexec/llvm-$V -DLIBCLANG_LIBRARY_VERSION=$V \
  -DLLVM_HOST_TRIPLE=powerpc-apple-darwin9 -DLLVM_DEFAULT_TARGET_TRIPLE=powerpc-apple-darwin9 \
  -DLLVM_TARGETS_TO_BUILD=all -DLLVM_ENABLE_PROJECTS="clang;clang-tools-extra;lld;mlir;flang" \
  -DLLVM_TABLEGEN=$NAT/bin/llvm-tblgen -DCLANG_TABLEGEN=$NAT/bin/clang-tblgen \
  -DLLVM_NATIVE_TOOL_DIR=$NAT/bin \
  -DCLANG_TIDY_CONFUSABLE_CHARS_GEN=$NAT/bin/clang-tidy-confusable-chars-gen \
  -DMLIR_TABLEGEN=$NAT/bin/mlir-tblgen -DMLIR_PDLL_TABLEGEN=$NAT/bin/mlir-pdll \
  -DMLIR_SRC_SHARDER_TABLEGEN=$NAT/bin/mlir-src-sharder \
  -DMLIR_LINALG_ODS_YAML_GEN=$NAT/bin/mlir-linalg-ods-yaml-gen -DMLIR_IRDL_TO_CPP=$NAT/bin/mlir-irdl-to-cpp \
  -DHOST_LINK_VERSION=97 -DHAVE_LIBRT=OFF -DGLIBCXX_USE_CXX11_ABI=OFF \
  -DCMAKE_DISABLE_PRECOMPILE_HEADERS=ON -DLLVM_PARALLEL_LINK_JOBS=1 \
  -DLLVM_ENABLE_ZLIB=OFF -DLLVM_ENABLE_ZSTD=OFF -DLLVM_ENABLE_LIBXML2=OFF \
  -DLLVM_ENABLE_CURL=OFF -DLLVM_ENABLE_HTTPLIB=OFF -DLLVM_ENABLE_LIBEDIT=OFF \
  -DLLVM_ENABLE_FFI=OFF -DLLVM_BUILD_TOOLS=ON -DCLANG_BUILD_TOOLS=ON \
  -DLLVM_BUILD_LLVM_DYLIB=ON -DLLVM_LINK_LLVM_DYLIB=ON -DCLANG_LINK_CLANG_DYLIB=ON \
  -DLLVM_INCLUDE_UTILS=ON -DLLVM_INCLUDE_TESTS=ON -DLLVM_BUILD_TESTS=OFF \
  -DCLANG_INCLUDE_TESTS=ON -DLLVM_INCLUDE_BENCHMARKS=OFF -DLLVM_INCLUDE_EXAMPLES=OFF \
  -DLLVM_INCLUDE_DOCS=OFF -DCLANG_INCLUDE_DOCS=OFF -DCLANG_ENABLE_ARCMT=OFF \
  -DCLANG_ENABLE_STATIC_ANALYZER=OFF -DCLANG_ENABLE_OBJC_REWRITER=OFF \
  -DCLANG_PPC_DARWIN_GCC_PREFIX=/opt/local -DCLANG_PPC_DARWIN_GCC_VERSION=15
