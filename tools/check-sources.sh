#!/bin/bash
set -u

HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(dirname "$HERE")

if [ "${1:-}" = "--one" ]; then
  f=$2
  rel=${f#"$REPO"/}
  field() { sed -n "s/^$1=\"\{0,1\}\([^\"]*\)\"\{0,1\}\$/\1/p" "$f" | head -1; }
  SRC_URI=$(field SRC_URI)
  SHA256=$(field SHA256)
  [ -n "${SRC_URI:-}" ] || exit 0
  if [ -z "${SHA256:-}" ]; then printf 'FAIL  %s: SHA256 is missing\n' "$rel"; exit 1; fi
  candidates() {
    local u=$1 base
    printf '%s\n' "$u"
    base=${u##*/}
    case $u in
      https://mirrors.edge.kernel.org/pub/*) printf '%s\n' "https://cdn.kernel.org/pub/${u#https://mirrors.edge.kernel.org/pub/}" "https://www.kernel.org/pub/${u#https://mirrors.edge.kernel.org/pub/}" ;;
      https://www.kernel.org/pub/*) printf '%s\n' "https://cdn.kernel.org/pub/${u#https://www.kernel.org/pub/}" ;;
      https://www.nano-editor.org/dist/*) printf '%s\n' "https://ftpmirror.gnu.org/gnu/nano/$base" "https://ftp.gnu.org/gnu/nano/$base" ;;
      https://ftpmirror.gnu.org/gnu/*) printf '%s\n' "https://ftp.gnu.org/gnu/${u#https://ftpmirror.gnu.org/gnu/}" ;;
    esac
  }
  read -r -a sums <<< "$SHA256"
  i=0
  for url in $SRC_URI; do
    case $url in
      http://*|https://*|ftp://*) ;;
      *) continue ;;
    esac
    want=${sums[$i]:-}
    i=$((i+1))
    sum=""
    http_bad=0
    tmp=$(mktemp)
    for cand in $(candidates "$url"); do
      curl -fsSL --retry 2 --retry-delay 3 --retry-all-errors --connect-timeout 15 --max-time 600 -o "$tmp" "$cand"
      rc=$?
      if [ "$rc" = 0 ]; then sum=$(sha256sum < "$tmp" | cut -d' ' -f1); break; fi
      [ "$rc" = 22 ] && http_bad=1
    done
    rm -f "$tmp"
    if [ -z "$sum" ]; then
      if [ "$http_bad" = 1 ]; then printf 'FAIL  %s: %s returns an HTTP error\n' "$rel" "$url"; exit 1; fi
      printf 'WARN  %s: %s could not be reached, skipped\n' "$rel" "$url"
      continue
    fi
    if [ "$sum" != "$want" ]; then printf 'FAIL  %s: SHA256 mismatch for %s (recipe %s, source %s)\n' "$rel" "$url" "$want" "$sum"; exit 1; fi
    printf 'PASS  %s\n' "$rel"
  done
  exit 0
fi

command -v curl >/dev/null 2>&1 || { echo "curl is required" >&2; exit 1; }
command -v sha256sum >/dev/null 2>&1 || { echo "sha256sum is required" >&2; exit 1; }

if [ "$#" -gt 0 ]; then
  files=("$@")
else
  mapfile -t files < <(find "$REPO" -name '*.kpkg' -not -path '*/.git/*' | sort)
fi

printf '%s\0' "${files[@]}" | xargs -0 -n1 -P "${JOBS:-8}" bash "$0" --one | sort > "${TMPDIR:-/tmp}/check-sources.$$"
rc=${PIPESTATUS[1]}
grep '^\(FAIL\|WARN\)' "${TMPDIR:-/tmp}/check-sources.$$" >&2 || true
bad=$(grep -c '^FAIL' "${TMPDIR:-/tmp}/check-sources.$$" || true)
rm -f "${TMPDIR:-/tmp}/check-sources.$$"
printf 'sources: %d checked, %d failed\n' "${#files[@]}" "$bad"
[ "$rc" = 0 ] && [ "$bad" = 0 ]
