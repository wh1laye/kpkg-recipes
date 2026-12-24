#!/bin/bash
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
for f in "$repo"/toolchain/cbindgen/*/*.kpkg; do
  ver=$(sed -n 's/^VERSION=//p' "$f")
  asset=cbindgen-$ver-vendored.tar.gz
  if gh release view vendor --json assets -q '.assets[].name' 2>/dev/null | grep -qx "$asset"; then continue; fi
  git clone -q --depth 1 --branch "v$ver" https://github.com/mozilla/cbindgen "$work/cbindgen-$ver"
  (cd "$work/cbindgen-$ver" && mkdir -p .cargo && cargo vendor --locked vendor > .cargo/config.toml && rm -rf .git)
  tar -C "$work" --sort=name --owner=0 --group=0 --mtime=@0 -cf - "cbindgen-$ver" | gzip -n > "$work/$asset"
  gh release view vendor >/dev/null 2>&1 || gh release create vendor --title vendor --notes "Vendored source archives"
  gh release upload vendor "$work/$asset"
done
