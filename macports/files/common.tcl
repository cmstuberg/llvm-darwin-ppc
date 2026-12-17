# Shared by the llvm-NN and clang-NN Portfiles (Darwin PowerPC fork).
# Which paths of the installed tree belong to the clang port (as in MacPorts'
# own split: clang, clang-tools-extra and lld go with clang).
proc ppc_owned_by_clang {rel} {
    set parts [file split $rel]
    set top [lindex $parts 0]
    set name [lindex $parts end]
    switch -- $top {
        bin {
            return [regexp {^(clang.*|c-index-test|diagtool|find-all-symbols|git-clang-format|hmaptool|modularize|pp-trace|run-clang-tidy|amdgpu-arch|nvptx-arch|offload-arch|ld\.lld|ld64\.lld|lld|lld-link|wasm-ld)$} $name]
        }
        include { return [expr {[lindex $parts 1] in {clang clang-c clang-tidy lld}}] }
        share   { return [expr {[lindex $parts 1] in {clang clang-doc}}] }
        lib {
            set second [lindex $parts 1]
            if {$second eq "cmake"} { return [expr {[lindex $parts 2] in {clang lld}}] }
            if {$second eq "clang"} { return 1 }
            return [regexp {^(libclang.*|liblld.*|libfindAllSymbols\.a)$} $second]
        }
    }
    return 0
}

# Copy the part of the tree at $stage selected by $want (1: clang's, 0: llvm's)
# into $dest, and link every program into ${prefix}/bin with an -mp-NN suffix.
proc ppc_install_part {stage dest bindest suffix want} {
    set n 0
    foreach top {bin include lib share} {
        if {![file isdirectory $stage/$top]} continue
        foreach f [ppc_walk $stage $top] {
            if {[ppc_owned_by_clang $f] != $want} continue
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
