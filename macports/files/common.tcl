# Shared by the llvm-NN and clang-NN Portfiles (Darwin PowerPC fork).
# Which port a path of the installed tree belongs to, as in MacPorts' own split:
# clang, clang-tools-extra and lld go with clang; MLIR is its own port;
# everything else is llvm.
proc ppc_owner {rel} {
    set parts [file split $rel]
    set top [lindex $parts 0]
    set name [lindex $parts end]
    set second [lindex $parts 1]
    switch -- $top {
        bin {
            if {[regexp {^(flang|flang-[0-9]+|flang-new|bbc|f18-parse-demo|fir-lsp-server|fir-opt|tco)$} $name]} { return flang }
            if {[regexp {^(mlir-.*|tblgen-lsp-server|tblgen-to-irdl)$} $name]} { return mlir }
            if {[regexp {^(clang.*|c-index-test|diagtool|find-all-symbols|git-clang-format|hmaptool|modularize|pp-trace|run-clang-tidy|amdgpu-arch|nvptx-arch|offload-arch|ld\.lld|ld64\.lld|lld|lld-link|wasm-ld)$} $name]} { return clang }
        }
        include {
            if {$second in {flang flang-rt}} { return flang }
            if {$second in {mlir mlir-c}} { return mlir }
            if {$second in {clang clang-c clang-tidy lld}} { return clang }
        }
        share {
            if {$second eq "mlir"} { return mlir }
            if {$second in {clang clang-doc}} { return clang }
        }
        lib {
            if {$second eq "cmake"} {
                set third [lindex $parts 2]
                if {$third eq "flang"} { return flang }
                if {$third eq "mlir"} { return mlir }
                if {$third in {clang lld}} { return clang }
                return llvm
            }
            if {$second eq "clang"} {
                # Fortran intrinsic modules and the Fortran runtime
                if {[lindex $parts 3] eq "finclude" || [string match libflang_rt* $name]} { return flang }
                return clang
            }
            if {[regexp {^(libCUF.*|libFIR.*|libflang.*|libFlang.*|libFortran.*|libHLFIR.*|libMIF.*)$} $second]} { return flang }
            if {[regexp {^(libMLIR.*|libmlir_.*)$} $second]} { return mlir }
            if {$second eq "objects-Release" && [string match obj.MLIR* [lindex $parts 2]]} { return mlir }
            if {[regexp {^(libclang.*|liblld.*|libfindAllSymbols\.a)$} $second]} { return clang }
        }
    }
    return llvm
}

# Copy the part of the tree at $stage that belongs to port $want
# into $dest, and link every program into ${prefix}/bin with an -mp-NN suffix.
proc ppc_install_part {stage dest bindest suffix want} {
    # want: llvm, clang, mlir or flang
    set n 0
    foreach top {bin include lib share} {
        if {![file isdirectory $stage/$top]} continue
        foreach f [ppc_walk $stage $top] {
            if {[ppc_owner $f] ne $want} continue
            set src $stage/$f
            set dst $dest/$f
            file mkdir [file dirname $dst]
            if {[file type $src] eq "link"} {
                ln -sf [file readlink $src] $dst
            } else {
                file copy -force $src $dst
            }
            incr n
            if {$top eq "bin"} {
                ln -sf ../libexec/[file tail $dest]/bin/[file tail $f] $bindest/[file tail $f]-$suffix
            }
        }
    }
    return $n
}

# Files and symlinks under $root/$sub, as paths relative to $root.
proc ppc_walk {root sub} {
    set out {}
    foreach p [glob -nocomplain -directory $root/$sub *] {
        set rel $sub/[file tail $p]
        if {[file type $p] eq "directory"} {
            set out [concat $out [ppc_walk $root $rel]]
        } else {
            lappend out $rel
        }
    }
    return $out
}
