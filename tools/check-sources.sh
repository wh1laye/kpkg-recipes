#!/bin/bash
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(dirname "$HERE")
DEEP=${1:-}
fail=0
total=0
while IFS= read -r f; do
  rel=${f#"$REPO"/}
  uris=$(sed -n 's/^SRC_URI="\{0,1\}\([^"]*\)"\{0,1\}$/\1/p' "$f" | head -1)
  sums=$(sed -n 's/^SHA256="\{0,1\}\([^"]*\)"\{0,1\}$/\1/p' "$f" | head -1)
  [ -n "$uris" ] || continue
  set -- $sums
  urls=$(printf '%s\n' "$uris" | awk '{for(i=1;i<=NF;i++){if($i=="->"){i++;continue}print $i}}')
  for u in $urls; do
    total=$((total+1))
    want=${1:-}; [ $# -gt 0 ] && shift
    case $u in https://*) ;; *) echo "FAIL  $rel: not https: $u"; fail=$((fail+1)); continue ;; esac
    code=$(curl -sIL --proto =https --max-redirs 10 --connect-timeout 10 --max-time 30 --retry 2 -o /dev/null -w '%{http_code}' "$u" 2>/dev/null)
    case $code in 405|403|501) code=$(curl -sL --proto =https --max-redirs 10 --connect-timeout 10 --max-time 30 -r 0-0 -o /dev/null -w '%{http_code}' "$u" 2>/dev/null) ;; esac
    case $code in 2*) ;; *) echo "FAIL  $rel: HTTP $code $u"; fail=$((fail+1)); continue ;; esac
    if [ "$DEEP" = --sha ]; then
      got=$(curl -sfL --proto =https --max-redirs 10 --connect-timeout 10 --retry 2 "$u" | sha256sum | cut -c1-64)
      if [ "$got" != "$want" ]; then
        echo "FAIL  $rel: SHA256 expected $want actual $got"; fail=$((fail+1)); continue
      fi
    fi
    echo "ok    $rel"
  done
done < <(find "$REPO" -name '*.kpkg' | sort)
echo "$total source(s) checked, $fail failed"
[ "$fail" = 0 ]
