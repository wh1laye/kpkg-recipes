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
for name in cargo-c librsvg glycin; do
  for f in "$repo"/*/"$name"/*/*.kpkg; do
    ver=$(sed -n 's/^VERSION=//p' "$f")
    asset=$name-$ver-vendored.tar.gz
    if gh release view vendor --json assets -q '.assets[].name' 2>/dev/null | grep -qx "$asset"; then
      gh release download vendor -p "$asset" -O "$work/$asset" --clobber
    else
      mkdir -p "$work/$name-$ver"
      if [ "$name" = cargo-c ]; then
        curl -fsSL --retry 3 "https://github.com/lu-zero/cargo-c/archive/refs/tags/v$ver.tar.gz" | tar xz -C "$work/$name-$ver" --strip-components=1
        curl -fsSL --retry 3 -o "$work/$name-$ver/Cargo.lock" "https://github.com/lu-zero/cargo-c/releases/download/v$ver/Cargo.lock"
      elif [ "$name" = glycin ]; then
        curl -fsSL --retry 3 "https://github.com/GNOME/glycin/archive/refs/tags/$ver.tar.gz" | tar xz -C "$work/$name-$ver" --strip-components=1
      else
        curl -fsSL --retry 3 "https://archive.ubuntu.com/ubuntu/pool/main/libr/librsvg/librsvg_$ver.orig.tar.xz" | tar xJ -C "$work/$name-$ver" --strip-components=1
      fi
      (cd "$work/$name-$ver" && mkdir -p .cargo && cargo vendor --locked vendor > .cargo/config.toml)
      { tar -C "$work" --sort=name --owner=0 --group=0 --mtime=@0 -cf - "$name-$ver" || [ "$?" = 1 ]; } | gzip -n > "$work/$asset"
      gh release view vendor >/dev/null 2>&1 || gh release create vendor --title vendor --notes "Vendored source archives"
      gh release upload vendor "$work/$asset"
    fi
    sum=$(sha256sum < "$work/$asset" | cut -d' ' -f1)
    if grep -q '^SHA256=' "$f"; then
      sed -i "s/^SHA256=.*/SHA256=\"$sum\"/" "$f"
    else
      sed -i "/^SRC_URI=/a SHA256=\"$sum\"" "$f"
    fi
  done
done
for f in "$repo"/libs/shared-mime-info/*/*.kpkg; do
  ver=$(sed -n 's/^VERSION=//p' "$f")
  asset=shared-mime-info-$ver.tar.bz2
  if gh release view vendor --json assets -q '.assets[].name' 2>/dev/null | grep -qx "$asset"; then
    gh release download vendor -p "$asset" -O "$work/$asset" --clobber
  else
    curl -fsSL --retry 3 --retry-all-errors -o "$work/$asset" "https://gitlab.freedesktop.org/xdg/shared-mime-info/-/archive/$ver/$asset"
    sum=$(sha256sum < "$work/$asset" | cut -d' ' -f1)
    case $sum in
      32dc32ae39ff1c1bf8434dd3b36770b48538a1772bc0298509d034f057005992|531291d0387eb94e16e775d7e73788d06d2b2fdd8cd2ac6b6b15287593b6a2de) ;;
      *) echo "unexpected checksum for $asset: $sum" >&2; exit 1 ;;
    esac
    gh release view vendor >/dev/null 2>&1 || gh release create vendor --title vendor --notes "Vendored source archives"
    gh release upload vendor "$work/$asset"
  fi
  sum=$(sha256sum < "$work/$asset" | cut -d' ' -f1)
  sed -i "s/^SHA256=.*/SHA256=\"$sum\"/" "$f"
done
vend() {
  local id=$1 kind=$2 gh_repo=$3 tag=$4 rev=${5:-} name f ver asset dir url
  name=${id##*/}
  case $gh_repo in https://*) url=$gh_repo ;; *) url=https://github.com/$gh_repo ;; esac
  for f in "$repo/$id"/*/*.kpkg; do
    ver=$(sed -n 's/^VERSION=//p' "$f")
    asset=$name-$ver${rev:+-$rev}-vendored.tar.gz
    dir=$work/$name-$ver
    if gh release view vendor --json assets -q '.assets[].name' 2>/dev/null | grep -qx "$asset"; then
      gh release download vendor -p "$asset" -O "$work/$asset" --clobber
    else
      if [ "$kind" = git ]; then
        git clone -q --depth 1 --recurse-submodules --shallow-submodules --branch "$tag" "$url" "$dir"
      else
        git clone -q --depth 1 --branch "$tag" "$url" "$dir"
      fi
      case $kind in
        cargo) (
          cd "$dir"
          out=vendor
          [ ! -e vendor ] || out=vendor-crates
          sync=()
          [ ! -f dolby_vision/Cargo.toml ] || sync=(--sync dolby_vision/Cargo.toml)
          mkdir -p .cargo
          cargo vendor "${sync[@]}" "$out" >> .cargo/config.toml
        ) ;;
        go) (cd "$dir" && GOTOOLCHAIN=auto go mod vendor) ;;
        git) [ ! -f "$dir/meson.build" ] || (cd "$dir" && { command -v meson >/dev/null || pip install --break-system-packages -q meson; } && meson subprojects download) ;;
      esac
      find "$dir" -name .git -prune -exec rm -rf {} +
      { tar -C "$work" --sort=name --owner=0 --group=0 --mtime=@0 -cf - "$name-$ver" || [ "$?" = 1 ]; } | gzip -n > "$work/$asset"
      gh release view vendor >/dev/null 2>&1 || gh release create vendor --title vendor --notes "Vendored source archives"
      gh release upload vendor "$work/$asset"
      rm -rf "$dir"
    fi
    sum=$(sha256sum < "$work/$asset" | cut -d' ' -f1)
    if grep -q '^SHA256=' "$f"; then
      sed -i "s/^SHA256=.*/SHA256=\"$sum\"/" "$f"
    else
      sed -i "/^SRC_URI=/a SHA256=\"$sum\"" "$f"
    fi
    rm -f "$work/$asset"
  done
}
while read -r id kind gh_repo tag rev; do
  set +e
  (set -e; vend "$id" "$kind" "$gh_repo" "$tag" "$rev")
  rc=$?
  set -e
  [ "$rc" = 0 ] || echo "::warning::could not vendor $id"
done < "$repo/tools/vendor.list"
