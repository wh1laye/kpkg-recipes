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
KEEP_DAYS=${KEEP_DAYS:-14}
MAX_ASSETS=${MAX_ASSETS:-850}
gh release view "$TAG" >/dev/null 2>&1 || gh release create "$TAG" --latest=false --title "$TAG" --notes "Signed binary packages for kpkg"

push() {
  local i
  for i in 1 2 3 4 5; do
    git push -q origin HEAD:master && return 0
    git pull -q --rebase origin master
  done
  return 1
}

used=$(mktemp)
trap 'rm -f "$key" "$used"' EXIT
prune() {
  local total name created limit
  find "$REPO" -name '*.kpkbin.meta' -exec sed -n 's/^file=//p' {} + > "$used"
  limit=$(date -u -d "-$KEEP_DAYS days" +%Y-%m-%dT%H:%M:%SZ)
  total=$(gh release view "$TAG" --json assets -q '.assets | length')
  while read -r name created; do
    grep -qxF "${name%.[0-9][0-9]}" "$used" && continue
    [[ $created < $limit ]] || [ "$total" -gt "$MAX_ASSETS" ] || continue
    gh release delete-asset "$TAG" "$name" -y && total=$((total-1))
  done < <(gh release view "$TAG" --json assets -q '.assets | sort_by(.createdAt) | .[] | "\(.name) \(.createdAt)"')
  [ "$total" -lt 950 ] || echo "::warning::release $TAG holds $total files, the limit is 1000"
}

prune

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
  minisign -S -W -s "$key" -m "$meta" -x "$meta.minisig" -t "kpkbin $pkg $nv" >/dev/null
  minisign -V -p "$PUB" -m "$meta" -x "$meta.minisig" >/dev/null || { echo "BINPKG_KEY does not match binhost.pub" >&2; exit 1; }
  gh release upload "$TAG" "${files[@]}" --clobber
  find "$REPO/$pkg" -name '*.kpkbin.*' -delete
  cp "$meta" "$meta.minisig" "$REPO/$dir/"
  git add -A -- "$pkg"
  git diff --cached --quiet && continue
  git commit -qm "chore: binary package $pkg $nv"
  push
  echo "published $pkg $nv"
done < <(find "$OUT" -name '*.kpkbin.meta' | sort)

prune
