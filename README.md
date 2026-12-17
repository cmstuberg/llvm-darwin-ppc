# llvm-darwin-ppc

Modern LLVM and clang for **Mac OS X 10.5 Leopard on PowerPC** (G4 and G5).

| LLVM | Upstream base | Patches | Fork branch | MacPorts names | State |
|---|---|---|---|---|---|
| 23 | `llvmorg-23.1.8` | `patches/llvm-23/` | [`darwin-ppc-23`](https://github.com/cmstuberg/llvm-project/tree/darwin-ppc-23) | `llvm-23`, `clang-23`, `clang-mp-23` | works (below) |
| 22 | latest 22.1.x | `patches/llvm-22/` | `darwin-ppc-22` | `llvm-22`, `clang-22`, `clang-mp-22` | in progress |

LLVM 22 is there because more MacPorts ports accept `llvm-22` today. Each
version is a separate series against its own upstream release; they install
side by side, like MacPorts' own `llvm-NN` ports.

LLVM removed its 32-bit Darwin PowerPC support between 2018 and 2025. These
patches put it back on top of an LLVM release and finish the parts that were
never done: an object-file writer, exception and debug info, emulated TLS, and
ABI compatibility with both Apple's gcc-4.0 and GCC 15. With them you get:

- a **cross compiler** that runs on a current Mac and builds C and C++20
  objects for 10.5 PowerPC, and
- **clang itself running on the PowerPC Mac**, built with that cross compiler.
  With MacPorts it installs as `clang-mp-23` and `clang++-mp-23`, and ports that
  need `llvm-23`/`clang-23` build. `include-what-you-use` 0.27 builds and works.

The working trees are the `darwin-ppc-NN` branches of
[cmstuberg/llvm-project](https://github.com/cmstuberg/llvm-project). This
repository has the same changes as patch series, plus build scripts and
MacPorts Portfiles. Everything below describes LLVM 23 unless it says otherwise.

## Status of LLVM 23 (December 2026)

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
- **Native clang on 10.5.8 (G5)**: passes clang's unit tests (25,188 of
  25,207; the rest are DirectoryWatcher, which is not implemented on 10.5) and
  builds C++20 programs with no extra flags.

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

clang for a `powerpc-apple-darwin9` host is cross-compiled on the build Mac
with `ppc-darwin/xcc`, a compiler wrapper that compiles normally but records
each link step as a script. The build tree then goes to the PowerPC Mac, where
`ppc-darwin/xlink.sh` replays the links with GCC 15 and ld64-97. CMake
settings used for the host build: `LLVM_HOST_TRIPLE=powerpc-apple-darwin9`,
`HOST_LINK_VERSION=97`, `HAVE_LIBRT=OFF`, `GLIBCXX_USE_CXX11_ABI=OFF`,
precompiled headers off, `CMAKE_INSTALL_PREFIX=/opt/local/libexec/llvm-23`.
Links add MacPorts' legacy-support, GCC 15's libatomic and
`ppc-darwin/rt/os_version_check.c`, but not CoreFoundation: on 10.5 it loads
Apple's libstdc++, which clashes with GCC 15's.

Run natively, clang uses GCC 15's libstdc++ by default (CMake
`CLANG_PPC_DARWIN_GCC_PREFIX`, default `/opt/local`, and
`CLANG_PPC_DARWIN_GCC_VERSION`, default `15`), so `clang++-mp-23 app.cpp -o app`
works with no extra flags.

## MacPorts

`macports/` has three Portfiles for the PowerPC Mac:

- `lang/llvm-23` and `lang/clang-23` install the prebuilt host tree into the
  same layout as MacPorts' own ports. Set `ppc_llvm_stage` at the top of each
  to where you unpacked the installed tree.
- `devel/include-what-you-use` is MacPorts' Portfile adjusted for 10.5
  (C++17 with GCC 15, no Python 3.14 step).

Install each with

    sudo port -n -D /absolute/path/to/macports/lang/llvm-23 install

(`-n` because the index's own llvm-23 wants libc++, which 10.5 does not have).

## Checking the ABI

`ppc-darwin/abi-check` generates C test cases and runs them with clang- and
gcc-4.0-built halves in every combination; see its README.

## Licence

The patches and scripts are under LLVM's licence, Apache-2.0 with LLVM
Exceptions (`LICENSE.TXT`). The Portfiles under `macports/` follow MacPorts'
BSD-style licence, as the ports they are based on do.
