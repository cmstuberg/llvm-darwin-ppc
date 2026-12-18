#!/bin/sh
# package.sh VERSION FULLVER PART...: cut ~/llvm-ppc/release/tree-VERSION (the assembled
# tree copied from the quad) into release archives with the same classifier the
# Portfiles use. PART: llvm (llvm+clang files) or mlir.
#   package.sh 23 23.1.8 mlir  ->  release/mlir-23.1.8-darwin9-ppc.tar.xz
set -e
V=$1; FV=$2; shift 2
R=$HOME/llvm-ppc/release; T=$R/tree-$V; D=opt/local/libexec/llvm-$V
cd $T/$D
find bin include lib share \( -type f -o -type l \) 2>/dev/null > /tmp/pk-$V.all
for part in "$@"; do
  cat > /tmp/pk.tcl <<TCL
source $R/common.tcl
set want [lindex \$argv 0]
set f [open /tmp/pk-$V.all]
while {[gets \$f l] >= 0} {
  set o [ppc_owner \$l]
  if {(\$want eq "llvm" && (\$o eq "llvm" || \$o eq "clang")) || \$o eq \$want} { puts "$D/\$l" }
}
TCL
  tclsh /tmp/pk.tcl $part > /tmp/pk-$V-$part.list
  out=$R/$part-$FV-darwin9-ppc.tar.xz
  ( cd $T && COPYFILE_DISABLE=1 tar --format=gnutar --no-xattrs --uid 0 --gid 0 -cf - -T /tmp/pk-$V-$part.list ) | /opt/local/bin/xz -T8 -6 > $out
  echo "$(basename $out) files=$(wc -l < /tmp/pk-$V-$part.list) size=$(stat -f %z $out) sha256=$(shasum -a 256 $out | cut -c1-64) rmd160=$(/opt/local/bin/openssl dgst -rmd160 $out | sed "s/.*= //")"
done
