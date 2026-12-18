# llvm-darwin-ppc

Modern LLVM and clang for **Mac OS X 10.5 Leopard on PowerPC** (G4 and G5).

| LLVM | Upstream base | Patches | Fork branch | MacPorts names | State |
|---|---|---|---|---|---|
| 23 | `llvmorg-23.1.8` | `patches/llvm-23/` | [`darwin-ppc-23`](https://github.com/cmstuberg/llvm-project/tree/darwin-ppc-23) | `llvm-23`, `clang-23`, `clang-mp-23`, `mlir-23`, `flang-23` | works |
| 22 | `llvmorg-22.1.8` | `patches/llvm-22/` | [`darwin-ppc-22`](https://github.com/cmstuberg/llvm-project/tree/darwin-ppc-22) | `llvm-22`, `clang-22`, `clang-mp-22` | works |

LLVM 22 is there because more MacPorts ports accept `llvm-22` today. Each
version is a separate series against its own upstream release; they install
side by side, like MacPorts' own `llvm-NN` ports.

LLVM removed its 32-bit Darwin PowerPC support between 2018 and 2025. These
patches put it back on top of an LLVM release and finish the parts that were
never done: an object-file writer, exception and debug info, emulated TLS, and
ABI compatibility with both Apple's gcc-4.0 and GCC 15. With them you get:

- a **cross compiler** that runs on a current Mac and builds C and C++20
  objects for 10.5 PowerPC, and
- **LLVM and clang running on the PowerPC Mac**, built with that cross
  compiler, with what MacPorts' own `llvm-NN`/`clang-NN` contain: all targets
  (PowerPC, x86, ARM, AArch64, AMDGPU, NVPTX, SPIR-V, WebAssembly, RISC-V and the
  rest), the LLVM tools, clang-tools-extra (clangd, clang-tidy, clang-format, ...)
  and lld, with shared `libLLVM` and `libclang-cpp`. With MacPorts they install as
  `llvm-NN` and `clang-NN` (`clang-mp-NN`, `clangd-mp-NN`, `llvm-config-mp-NN`,
  ...), and ports that need them build: `include-what-you-use` 0.27 works.

The working trees are the `darwin-ppc-NN` branches of
[cmstuberg/llvm-project](https://github.com/cmstuberg/llvm-project). This
repository has the same changes as patch series, plus build scripts and
MacPorts Portfiles. LLVM 22 and 23 carry the same changes; where a 22 detail
differs, the 22 series has its own commit for it.

## Status (December 2026)

Works:

- **C and C++** for `-arch ppc7400` (G4, default) and `-arch ppc970` (G5);
  `ppc750` (G3) code generation is there but untested on 10.5.
- **C++20** against GCC 15's libstdc++: exceptions, RTTI, `std::format`,
  `<regex>`, ranges, `std::thread`, `thread_local` (emulated TLS).
- **ABI**: matches Apple gcc-4.0 for C (126 generated cases of struct layout,
  by-value structs, returns, varargs and spills, in both calling directions)
  and g++ 15 for C++ record layout, so code from clang and GCC links together.
- **Mach-O objects** written directly (relocations match Apple's `as`), with
  `__eh_frame` and DWARF. `-arch` stamps the CPU subtype, so `lipo` can merge
  slices.
- **AltiVec**: functions that write vector registers mark them in VRSAVE,
  which the 10.5 kernel needs in order to save them across context switches.
- **MacPorts conventions**: `-stdlib=macports-libstdc++` is accepted; links find
  MacPorts' GCC runtime (libatomic, libgomp) and use the same libgcc_s pair as
  GCC; 64-bit atomics go through libatomic, as for GCC-built code; C++ gets the
  `<inttypes.h>` format macros a C99-era libc hides; `clang++-mp-NN` is C++.
- **Native clang on 10.5.8 (G5)**: passes clang's unit tests (25,188 of
  25,207; the rest are DirectoryWatcher, which is not implemented on 10.5) and
  builds C++20 programs with no extra flags. clangd, clang-tidy, clang-format and
  lld run there too; dsymutil is built without CoreFoundation.

Not yet:

- compiler-rt, libc++ and libunwind (C++ uses GCC 15's libstdc++).
- Apple assembler syntax in the integrated assembler: inline asm that uses
  `ha16()`/`lo16()` or `r3`-style register names.
- `$LDBL128` long double library-call names.
- VRSAVE bits are set but not cleared on return (safe; the kernel just saves
  a few more registers).
- 64-bit PowerPC Darwin (ppc64) is deliberately rejected.

## What you need

On the **build Mac** (any current macOS, Apple silicon or Intel):

- CMake and Ninja (e.g. from MacPorts), and an `llvm-project` checkout.
- The Mac OS X 10.5 SDK (`MacOSX10.5.sdk`, from Xcode 3.1 on Leopard).

On the **PowerPC Mac** (Mac OS X 10.5.8, G4 or G5), from MacPorts:

- `gcc15` (GCC 15 and its libstdc++), `ld64` with the `ld64_97` variant,
  `cctools`, `legacy-support`.

## Build the cross compiler

    git clone https://github.com/llvm/llvm-project.git
    cd llvm-project && git checkout llvmorg-23.1.8
    git am /path/to/llvm-darwin-ppc/patches/llvm-23/*.patch
    /path/to/llvm-darwin-ppc/build-cross.sh "$PWD" ~/llvm-ppc/build

(Or check out the fork's `darwin-ppc-23` branch instead of applying patches.)

The wrappers `ppc-darwin/ppc-clang` and `ppc-clang++` in the patched tree
expect this layout in `~/llvm-ppc`:

| Path | What |
|---|---|
| `build/` | the cross build from `build-cross.sh` |
| `sdk/MacOSX10.5.sdk` | the 10.5 SDK |
| `gcc15/c++` | `/opt/local/include/gcc15/c++` copied from the PowerPC Mac |
| `fixed/` | `math.h` and `architecture/ppc/math.h` from the PowerPC Mac's `/opt/local/lib/gcc15/gcc/powerpc-apple-darwin9/15.*/include-fixed/` (GCC's corrected SDK headers) |

Then:

    ppc-clang -O2 -c hello.c                    # G4 object
    ppc-clang -arch ppc970 -O2 -c hello.c       # G5 object
    ppc-clang++ -std=c++20 -O2 -c app.cpp

Link on the PowerPC Mac: `gcc-mp-15 hello.o -o hello`, and
`g++-mp-15 app.o -o app` for C++ (so GCC 15's libstdc++ comes along).

## clang on the PowerPC Mac

LLVM for a `powerpc-apple-darwin9` host is cross-compiled on the build Mac
with `ppc-darwin/xcc`, a compiler wrapper that compiles normally but records
each link step as a script. The build tree then goes to the PowerPC Mac, where
`ppc-darwin/xlink.sh` replays the links with GCC 15 and ld64-97: link
`libLLVM` first, then `libclang-cpp`, then the other libraries, then the tools.
`configure-ppchost.sh NN` has the full CMake configuration (all targets,
clang-tools-extra, lld, MLIR, flang, tools, dylibs, `HOST_LINK_VERSION=97`,
`GLIBCXX_USE_CXX11_ABI=OFF`, prefix `/opt/local/libexec/llvm-NN`; it expects the
checkouts and builds in `~/llvm-ppc`). Note that CMake link checks always pass
while links are only recorded, which is why `xlink.sh` drops a few linker
options ld64-97 lacks.
Links add MacPorts' legacy-support, GCC 15's libatomic and
`ppc-darwin/rt/os_version_check.c`, but not CoreFoundation: on 10.5 it loads
Apple's libstdc++, which clashes with GCC 15's.

Run natively, clang uses GCC 15's libstdc++ by default (CMake
`CLANG_PPC_DARWIN_GCC_PREFIX`, default `/opt/local`, and
`CLANG_PPC_DARWIN_GCC_VERSION`, default `15`), so `clang++-mp-23 app.cpp -o app`
works with no extra flags.

## Fortran (flang)

Upstream flang refuses to build on a 32-bit host. On 10.5 PowerPC it builds and
runs with a few fixes in the 23 series: module file checksums stay 64-bit,
descriptor dimensions are read at their real width (`CFI_index_t` is 32 bits),
MLIR's i1 arrays allow a 4-byte `bool`, over-aligned allocations use `valloc`
before 10.6 (no `posix_memalign`), and the backend can emit a 32-bit pointer in
a 64-bit slot of static data, as flang's type-info tables need.

The Fortran runtime, flang-rt, has Fortran sources, so `build-flangrt.sh NN`
first builds flang in the cross tree on the build Mac (it targets
`powerpc-apple-darwin9` by default), then builds flang-rt static with the cross
clang and stages it for `finish.sh`. On the PowerPC Mac,
`flang-mp-23 prog.f90 -o prog` compiles, links the runtime and runs.

## MacPorts

The ports for users live in the [ppc-ports](https://github.com/cmstuberg/ppc-ports)
overlay. `macports/` here has the templates they are generated from:
`llvm.Portfile.in`, `clang.Portfile.in`, `mlir.Portfile.in` and
`flang.Portfile.in` (with `files/common.tcl`, which splits the installed tree
between `llvm-NN`, `clang-NN`, `mlir-NN` and `flang-NN` as MacPorts does: clang,
clang-tools-extra and lld go with clang; flang-rt and the Fortran modules with flang),
`libclc.Portfile.in` (built on the Mac with clang), and
`devel/include-what-you-use`, MacPorts' Portfile adjusted for 10.5.
`package.sh` cuts an assembled tree into the per-port release archives with the
same classifier. Releases: `llvm-NN.x.y-ppcB` (LLVM, clang, tools) and
`mlir-NN.x.y-ppcB` (MLIR) for 22.1.8 and 23.1.8; `flang-23.1.8-ppcB` (flang,
flang-rt, modules) for 23.1.8.

## Checking the ABI

`ppc-darwin/abi-check` generates C test cases and runs them with clang- and
gcc-4.0-built halves in every combination; see its README.

## Licence

The patches and scripts are under LLVM's licence, Apache-2.0 with LLVM
Exceptions (`LICENSE.TXT`). The Portfiles under `macports/` follow MacPorts'
BSD-style licence, as the ports they are based on do.
