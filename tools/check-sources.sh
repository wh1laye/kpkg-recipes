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
  for url in $SRC_URI; do
    case $url in
      http://*|https://*|ftp://*) ;;
      *) continue ;;
    esac
    sum=""
    for cand in $(candidates "$url"); do
      sum=$(curl -fsSL --retry 5 --retry-delay 10 --retry-all-errors --connect-timeout 30 --max-time 1800 "$cand" | sha256sum | cut -d' ' -f1; exit "${PIPESTATUS[0]}") && break
      sum=""
    done
    [ -n "$sum" ] || { printf 'FAIL  %s: %s is not reachable\n' "$rel" "$url"; exit 1; }
    if [ "$sum" != "$SHA256" ]; then printf 'FAIL  %s: SHA256 mismatch for %s (recipe %s, source %s)\n' "$rel" "$url" "$SHA256" "$sum"; exit 1; fi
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

printf '%s\0' "${files[@]}" | xargs -0 -n1 -P "${JOBS:-4}" bash "$0" --one | sort > "${TMPDIR:-/tmp}/check-sources.$$"
rc=${PIPESTATUS[1]}
grep '^FAIL' "${TMPDIR:-/tmp}/check-sources.$$" >&2 || true
bad=$(grep -c '^FAIL' "${TMPDIR:-/tmp}/check-sources.$$" || true)
rm -f "${TMPDIR:-/tmp}/check-sources.$$"
printf 'sources: %d checked, %d failed\n' "${#files[@]}" "$bad"
[ "$rc" = 0 ] && [ "$bad" = 0 ]
