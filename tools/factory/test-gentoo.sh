#!/bin/bash
set -eu

HERE=$(cd "$(dirname "$0")" && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/tree/metadata/md5-cache/app-misc" "$T/dist" "$T/root/toolchain/gcc/gcc-1" "$T/root/system/glibc/glibc-1" "$T/root/system/zlib/zlib-1"
for p in toolchain/gcc system/glibc system/zlib; do : > "$T/root/$p/${p#*/}-1/${p#*/}-1.kpkg"; done
printf 'data' > "$T/dist/good-1.0.tar.gz"
B=$(b2sum "$T/dist/good-1.0.tar.gz" | cut -d' ' -f1)

fixture() {
  mkdir -p "$T/tree/app-misc/$1"
  printf 'EAPI=8\nDESCRIPTION=Test $(x) tool\nHOMEPAGE=https://example.org\nKEYWORDS=amd64\nLICENSE=GPL-2+\nIUSE=doc +zlib\nSRC_URI=mirror://gnu/x/good-1.0.tar.gz\nRDEPEND=zlib? ( >=sys-libs/zlib-1.2:= ) doc? ( app-doc/none )\n' > "$T/tree/metadata/md5-cache/app-misc/$1-1.0"
  printf 'EAPI=8\n%s\n' "$2" > "$T/tree/app-misc/$1/$1-1.0.ebuild"
  printf 'DIST good-1.0.tar.gz 4 BLAKE2B %s\n' "$3" > "$T/tree/app-misc/$1/Manifest"
}

fixture good "" "$B"
fixture custom "src_install() {
:
}" "$B"
fixture tampered "" 00

run() { python3 "$HERE/gentoo.py" --tree "$T/tree" --root "$T/root" --distdir "$T/dist" --kpkg "${KPKG:-}" "$@"; }
fail() { echo "FAIL  $1"; exit 1; }

run app-misc/custom app-misc/tampered > "$T/out" && fail "rejected packages were ported"
grep -q 'custom: has custom' "$T/out" || fail "custom phases are not rejected"
grep -q 'tampered: archive does not match' "$T/out" || fail "a bad checksum is not rejected"
run app-misc/good > "$T/out" || { cat "$T/out"; fail "the plain package was not ported"; }
f=$T/root/tools/good/good-1.0/good-1.0.kpkg
grep -q '^SRC_URI="https://ftp.gnu.org/gnu/x/good-1.0.tar.gz"' "$f" || fail "SRC_URI"
grep -q '^RDEPEND="system/glibc system/zlib"' "$f" || fail "RDEPEND"
grep -q "^SHA256=\"$(sha256sum "$T/dist/good-1.0.tar.gz" | cut -d' ' -f1)\"" "$f" || fail "SHA256"
echo "gentoo port tests passed"
