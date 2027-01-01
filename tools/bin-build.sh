#!/bin/bash
set -uo pipefail
REPO=${1:?usage: bin-build.sh recipe-tree output-dir}
OUT=${2:?usage: bin-build.sh recipe-tree output-dir}
KPKG=${KPKG:-kpkg}
BUDGET=${BUDGET:-14400}
CACHE=${CACHE:-/var/cache/kpkg/binpkgs}
LOGS=${LOGS:-/var/tmp/ci-logs}
PART=${PART:-1900M}
ASSETS=${ASSETS:-}
mkdir -p "$OUT" "$CACHE" "$LOGS"
: > "$LOGS/report.txt"

declare -A FILE DEPS BAD
while IFS= read -r f; do
  rel=${f#"$REPO"/}
  p=${rel%/*/*}
  FILE[$p]=$f
  DEPS[$p]=$(sed -n 's/^R\{0,1\}DEPEND="\(.*\)"/\1/p' "$f" | tr '\n' ' ')
done < <(find "$REPO" -mindepth 4 -maxdepth 4 -name '*.kpkg' | sort -V)

field() { sed -n "s/^$1=//p" "$2" | head -n 1; }

order=$(for p in "${!FILE[@]}"; do
  echo "$p $p"
  for d in ${DEPS[$p]}; do [ -z "${FILE[$d]:-}" ] || echo "$d $p"; done
done | LC_ALL=C sort | tsort 2>/dev/null)

for p in toolchain/python toolchain/meson; do
  [ -n "${FILE[$p]:-}" ] || continue
  $KPKG unhold "${p##*/}" >/dev/null 2>&1
  $KPKG --allow-root-build --no-strict-sandbox install -y -o --bin --rebuild "$p" > "$LOGS/base_${p##*/}.log" 2>&1 || { tail -n 30 "$LOGS/base_${p##*/}.log"; echo "failed to refresh $p" >&2; exit 1; }
done

built=0 failed=0 blocked=0 left=0
start=$(date +%s)
for p in $order; do
  f=${FILE[$p]}
  dir=${f%/*}
  nv=${dir##*/}
  cat=${p%%/*}
  read -r _ _ key < <($KPKG binkey "$p")
  if [ -z "${key:-}" ]; then BAD[$p]=1; failed=$((failed+1)); echo "failed $p: no key" >> "$LOGS/report.txt"; continue; fi
  if [ -f "$dir/$nv.kpkbin.meta" ] && [ "$(field key "$dir/$nv.kpkbin.meta")" = "$key" ]; then
    old=$(field file "$dir/$nv.kpkbin.meta")
    [ "$(field parts "$dir/$nv.kpkbin.meta")" = 1 ] || old=$old.00
    if [ -z "$ASSETS" ] || grep -qxF "$old" "$ASSETS"; then continue; fi
  fi
  if grep -q '^pre_install()' "$f"; then continue; fi
  why=
  if grep -q '^SRC_URI=' "$f" && ! grep -q '^SHA256=' "$f"; then why="no SHA256"; fi
  for d in ${DEPS[$p]}; do
    [ -z "${BAD[$d]:-}" ] || $KPKG files "${d##*/}" >/dev/null 2>&1 || why="dependency $d is not built"
  done
  if [ -n "$why" ]; then BAD[$p]=1; blocked=$((blocked+1)); echo "blocked $p: $why" >> "$LOGS/report.txt"; continue; fi
  if [ $(($(date +%s) - start)) -ge "$BUDGET" ]; then left=$((left+1)); continue; fi
  log=$LOGS/${p//\//_}.log
  echo "==> $p"
  tar=$CACHE/$cat-$nv-${key:0:16}.tar.gz
  $KPKG unhold "${p##*/}" >/dev/null 2>&1
  if { ! $KPKG --allow-root-build --no-strict-sandbox install -y -o --bin --rebuild "$p" > "$log" 2>&1 && ! grep -q 'refusing to update the bootloader' "$log"; } || [ ! -f "$tar" ]; then
    BAD[$p]=1; failed=$((failed+1)); echo "failed $p" >> "$LOGS/report.txt"; grep -m 40 -E 'error:|Error:|CMake Error|ERROR:|\*\*\* |undefined reference|ninja: ' "$log"; tail -n 30 "$log"; continue
  fi
  to=$OUT/$p/$nv
  mkdir -p "$to"
  file=$(printf '%s' "$cat-$nv-${key:0:16}.kpkbin" | tr -c 'A-Za-z0-9._-' '_')
  if [ "$(stat -c %s "$tar")" -gt "$(numfmt --from=iec "$PART")" ]; then
    split -b "$PART" -d -a 2 "$tar" "$to/$file."
    parts=$(find "$to" -name "$file.[0-9][0-9]" | wc -l)
  else
    cp "$tar" "$to/$file"
    parts=1
  fi
  { grep -Ev '^(parts|file|release)=' "$tar.meta"; echo "parts=$parts"; echo "file=$file"; } > "$to/$nv.kpkbin.meta"
  built=$((built+1)); echo "built $p" >> "$LOGS/report.txt"
done
echo "built=$built failed=$failed blocked=$blocked left=$left" | tee -a "$LOGS/report.txt"
