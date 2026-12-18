#!/bin/sh
# build-flangrt.sh VERSION: build flang-rt (the Fortran runtime and intrinsic
# modules) for powerpc-apple-darwin9 on the build Mac, and stage it into
# stage-VERSION for finish.sh to carry to the PowerPC Mac.
#
# flang-rt contains Fortran sources, so a flang that targets PowerPC must run
# here first: it is built in the cross tree (build / build-VERSION), whose
# default target is powerpc-apple-darwin9. Its module files (.mod) are text and
# host independent; the runtime's C++ is compiled with the cross clang.
set -e
V=${1:?version}
H=$HOME/llvm-ppc
export PATH=/opt/local/bin:$PATH
if [ "$V" = 23 ]; then SRC=$H/src; X=$H/build; else SRC=$H/src-$V; X=$H/build-$V; fi
B=$H/build-flangrt-$V; ST=$H/stage-$V

# 1. flang in the cross tree (compiler-rt is needed by flang's CMake).
(cd $SRC && git sparse-checkout add compiler-rt flang flang-rt runtimes)
cmake -S $SRC/llvm -B $X -DLLVM_ENABLE_PROJECTS="clang;clang-tools-extra;lld;mlir;flang" \
  -DFLANG_ENABLE_FLANG_RT=OFF > $H/cfg-crossflang-$V.log 2>&1
nice -n 10 ninja -C $X flang > $H/crossflang-$V.log 2>&1

# 2. flang-rt, static, for 10.5 PowerPC.
rm -rf $B
cmake -G Ninja -S $SRC/runtimes -B $B \
  -DLLVM_ENABLE_RUNTIMES=flang-rt \
  -DCMAKE_C_COMPILER=$H/bin/ppc-clang -DCMAKE_CXX_COMPILER=$H/bin/ppc-clang++ \
  -DCMAKE_Fortran_COMPILER=$X/bin/flang -DCMAKE_Fortran_COMPILER_WORKS=ON \
  -DCMAKE_SYSTEM_NAME=Darwin -DCMAKE_SYSTEM_PROCESSOR=powerpc \
  -DCMAKE_OSX_SYSROOT=$H/sdk/MacOSX10.5.sdk -DCMAKE_OSX_DEPLOYMENT_TARGET=10.5 \
  -DCMAKE_AR=/usr/bin/ar -DCMAKE_RANLIB=/usr/bin/ranlib \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/opt/local/libexec/llvm-$V \
  -DLLVM_DEFAULT_TARGET_TRIPLE=powerpc-apple-darwin9 -DLLVM_TARGET_TRIPLE=powerpc-apple-darwin9 \
  -DFLANG_RT_INCLUDE_TESTS=OFF -DFLANG_RT_ENABLE_SHARED=OFF -DFLANG_RT_ENABLE_STATIC=ON \
  -DCMAKE_TRY_COMPILE_TARGET_TYPE=STATIC_LIBRARY > $H/cfg-flangrt-$V.log 2>&1
nice -n 10 ninja -C $B > $H/flangrt-$V.log 2>&1

# 3. Stage it (finish.sh copies stage-VERSION to the PowerPC Mac).
DESTDIR=$ST ninja -C $B install > /dev/null
ls -la $ST/opt/local/libexec/llvm-$V/lib/clang/$V/lib/darwin/libflang_rt.runtime.a
