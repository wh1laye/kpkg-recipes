#!/bin/bash
set -euo pipefail
OUT=${1:?usage: bin-publish.sh output-dir public-key}
PUB=$(realpath "${2:?usage: bin-publish.sh output-dir public-key}")
: "${BINPKG_KEY:?the secret BINPKG_KEY is not set}"
REPO=$(cd "$(dirname "$0")/.." && pwd)
OUT=$(realpath "$OUT")
key=$(mktemp)
trap 'rm -f "$key"' EXIT
printf '%s\n' "$BINPKG_KEY" | tr -d '\r' > "$key"
sed -n 2p "$PUB" | tr -d '\r' | grep -qxE 'RW[A-Za-z0-9+/]{54}' || { echo "::error::binhost.pub is not a minisign public key, generate a new pair with minisign -G -W -E" >&2; exit 1; }
sed -n 2p "$key" | grep -qxE 'RW[A-Za-z0-9+/]{209}=' || { echo "::error::BINPKG_KEY must hold the whole minisign secret key file, generate it with minisign -G -W -E" >&2; exit 1; }
cd "$REPO"
TAG=${TAG:-binpkgs}
MAX_ASSETS=${MAX_ASSETS:-950}
declare -A WHERE COUNT
DEST=$TAG

create() {
  gh release create "$1" --latest=false --title "$1" --notes "Signed binary packages for kpkg"
  COUNT[$1]=0
}

load() {
  local tag name
  while read -r tag; do
    [[ $tag =~ ^"$TAG"(-[0-9]+)?$ ]] || continue
    COUNT[$tag]=0
    while read -r name; do
      WHERE[$name]=$tag
      COUNT[$tag]=$((COUNT[$tag]+1))
    done < <(gh release view "$tag" --json assets -q '.assets[].name')
  done < <(gh release list -L 100 --json tagName -q '.[].tagName')
}

pick() {
  local i=1
  DEST=${WHERE[$1]:-}
  [ -z "$DEST" ] || return 0
  DEST=$TAG
  while :; do
    [ -n "${COUNT[$DEST]:-}" ] || create "$DEST"
    [ $((COUNT[$DEST]+$2)) -gt "$MAX_ASSETS" ] || return 0
    i=$((i+1))
    DEST=$TAG-$i
  done
}

load

push() {
  local i
  for i in 1 2 3 4 5; do
    git push -q origin HEAD:master && return 0
    git pull -q --rebase origin master
  done
  return 1
}

while IFS= read -r meta; do
  rel=${meta#"$OUT"/}
  dir=${rel%/*}
  nv=${dir##*/}
  pkg=${dir%/*}
  case $dir in *..*|*' '*) echo "bad path $dir" >&2; exit 1 ;; esac
  [ -f "$REPO/$dir/$nv.kpkg" ] || { echo "skipped $dir: the recipe is gone"; continue; }
  [ "$(sed -n 's/^package=//p' "$meta")" = "${pkg%/*}/$nv" ] || { echo "wrong package name in $rel" >&2; exit 1; }
  file=$(sed -n 's/^file=//p' "$meta")
  case $file in ''|.*|*[!A-Za-z0-9._-]*) echo "bad file name in $rel" >&2; exit 1 ;; esac
  src=${meta%/*}/$file
  if [ -f "$src" ]; then files=("$src"); else files=("$src".[0-9][0-9]); fi
  sum=$(cat "${files[@]}" | sha256sum | cut -c1-64)
  [ "$sum" = "$(sed -n 's/^sha256=//p' "$meta")" ] || { echo "SHA256 mismatch for $rel" >&2; exit 1; }
  pick "${files[0]##*/}" "${#files[@]}"
  sed -i '/^release=/d' "$meta"
  [ "$DEST" = "$TAG" ] || echo "release=$DEST" >> "$meta"
  minisign -S -W -s "$key" -m "$meta" -x "$meta.minisig" -t "kpkbin $pkg $nv" >/dev/null
  minisign -V -p "$PUB" -m "$meta" -x "$meta.minisig" >/dev/null || { echo "BINPKG_KEY does not match binhost.pub" >&2; exit 1; }
  gh release upload "$DEST" "${files[@]}" --clobber
  for f in "${files[@]}"; do
    [ -n "${WHERE[${f##*/}]:-}" ] || COUNT[$DEST]=$((COUNT[$DEST]+1))
    WHERE[${f##*/}]=$DEST
  done
  find "$REPO/$pkg" -name '*.kpkbin.*' -delete
  cp "$meta" "$meta.minisig" "$REPO/$dir/"
  git add -A -- "$pkg"
  git diff --cached --quiet && continue
  git commit -qm "chore: binary package $pkg $nv"
  push
  echo "published $pkg $nv to $DEST"
done < <(find "$OUT" -name '*.kpkbin.meta' | sort)
