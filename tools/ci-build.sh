#!/bin/bash
set -uo pipefail
REPO=${1:?usage: ci-build.sh recipe-tree state-file}
STATE=${2:?usage: ci-build.sh recipe-tree state-file}
KPKG=${KPKG:-kpkg}
BUDGET=${BUDGET:-14400}
LOGS=${LOGS:-/var/tmp/ci-logs}
REPORT=$LOGS/report.txt
mkdir -p "$LOGS"
touch "$STATE"
: > "$REPORT"

declare -A FILE DEPS BAD
while IFS= read -r f; do
  rel=${f#"$REPO"/}
  p=${rel%/*/*}
  FILE[$p]=$f
  DEPS[$p]=$(sed -n 's/^R\{0,1\}DEPEND="\(.*\)"/\1/p' "$f" | tr '\n' ' ')
done < <(find "$REPO" -mindepth 4 -maxdepth 4 -name '*.kpkg' | sort -V)

order=$(for p in "${!FILE[@]}"; do
  echo "$p $p"
  for d in ${DEPS[$p]}; do [ -z "${FILE[$d]:-}" ] || echo "$d $p"; done
done | LC_ALL=C sort | tsort 2>/dev/null)

key() { (cd "$(dirname "$1")" && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum | sha256sum | cut -c1-64); }

built=0 failed=0 blocked=0 left=0
start=$(date +%s)
for p in $order; do
  k=$(key "${FILE[$p]}")
  if grep -qxF "$p $k" "$STATE"; then continue; fi
  why=
  if grep -q '^SRC_URI=' "${FILE[$p]}" && ! grep -q '^SHA256=' "${FILE[$p]}"; then why="no SHA256"; fi
  for d in ${DEPS[$p]}; do [ -z "${BAD[$d]:-}" ] || why="dependency $d is not built"; done
  if [ -n "$why" ]; then
    BAD[$p]=1; blocked=$((blocked+1)); echo "blocked $p: $why" >> "$REPORT"; continue
  fi
  if [ $(($(date +%s) - start)) -ge "$BUDGET" ]; then left=$((left+1)); continue; fi
  log=$LOGS/${p//\//_}.log
  echo "==> $p"
  if $KPKG --allow-root-build --no-strict-sandbox install -y -o --binpkg --force "$p" > "$log" 2>&1; then
    { grep -v "^$p " "$STATE"; echo "$p $k"; } > "$STATE.new"
    mv "$STATE.new" "$STATE"
    built=$((built+1)); echo "built $p" >> "$REPORT"
  else
    BAD[$p]=1; failed=$((failed+1)); echo "failed $p" >> "$REPORT"; tail -n 30 "$log"
  fi
done
echo "built=$built failed=$failed blocked=$blocked left=$left" | tee -a "$REPORT"
[ "$failed" = 0 ]
