#!/bin/bash
set -eu

HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(dirname "$HERE")
KPKG=${KPKG:-kpkg}
KDIR=""
if [ -n "${KRYONUX_DIR:-}" ] && [ -d "$KRYONUX_DIR" ]; then
  KDIR=$(cd "$KRYONUX_DIR" && pwd)
  case $KDIR/ in "$REPO"/*) ;; *) KDIR="" ;; esac
fi
CHECK_ROOT=$REPO
if [ -n "$KDIR" ]; then
  CHECK_ROOT=$(mktemp -d)
  trap 'rm -rf "$CHECK_ROOT"' EXIT
  (cd "$REPO" && tar cf - --exclude=./.git --exclude=".${KDIR#"$REPO"}" .) | tar xf - -C "$CHECK_ROOT"
fi
CATS="system fs network toolchain build tools libs boot init admin"

command -v "$KPKG" >/dev/null 2>&1 || [ -x "$KPKG" ] || { echo "kpkg is not available, set KPKG=/path/to/kpkg" >&2; exit 1; }

fail=0
total=0
err() { printf 'FAIL  %s: %s\n' "$1" "$2"; fail=$((fail+1)); }

while IFS= read -r f; do
  total=$((total+1))
  rel=${f#"$REPO"/}
  IFS=/ read -r cat name dir file extra <<< "$rel"
  if [ -n "${extra:-}" ] || [ -z "${file:-}" ]; then err "$rel" "expected category/name/name-version/name-version.kpkg"; continue; fi
  case " $CATS " in *" $cat "*) ;; *) err "$rel" "unknown category $cat"; continue ;; esac
  pkg=$(sed -n 's/^PACKAGE=//p' "$f" | head -1)
  ver=$(sed -n 's/^VERSION=//p' "$f" | head -1)
  [ "$pkg" = "$name" ] || err "$rel" "PACKAGE is $pkg, the directory is $name"
  [ "$dir" = "$name-$ver" ] || err "$rel" "directory is $dir, expected $name-$ver"
  [ "$file" = "$name-$ver.kpkg" ] || err "$rel" "file name is $file, expected $name-$ver.kpkg"
  if grep -n '^[[:space:]]*#' "$f" >/dev/null; then err "$rel" "recipes must not contain comments"; fi
  if grep -qP '\t' "$f"; then err "$rel" "tabs are not allowed, use two spaces"; fi
  if grep -qE '^(KEYWORDS|CATEGORY|EAPI|inherit)\b|^src_|^pkg_' "$f"; then err "$rel" "Gentoo style keys or function names are not allowed"; fi
  out=$("$KPKG" lint "$f" 2>&1) && rc=0 || rc=$?
  if [ "$rc" != 0 ] && [ "${REQUIRE_SHA256:-0}" != 1 ] && ! grep -q '^SHA256=' "$f" && [ -z "$(printf '%s\n' "$out" | grep -v 'SHA256 is missing' | grep -v '^[[:space:]]*$' || true)" ]; then
    rc=0
  fi
  if [ "$rc" != 0 ]; then
    err "$rel" "$(printf '%s' "$out" | head -3 | tr '\n' ' ')"
  fi
  if [ "$rc" = 0 ] && [ "${REQUIRE_SHA256:-0}" = 1 ] && grep -q '^SRC_URI=' "$f" && ! grep -qE '^SHA256="?[0-9a-fA-F]{64}' "$f"; then
    err "$rel" "SHA256 is missing or empty, a recipe without a checksum is never released"
  fi
  for d in $(sed -n 's/^\(DEPEND\|RDEPEND\)="\(.*\)"/\2/p' "$f"); do
    case $d in
      */*) [ -n "$(find "$REPO/$d" -name '*.kpkg' 2>/dev/null | head -1)" ] || err "$rel" "dependency $d has no recipe in this tree" ;;
      *) err "$rel" "dependency $d must be category/name" ;;
    esac
  done
done < <(find "$REPO" -name '*.kpkg' -not -path '*/.git/*' -not -path "$REPO/kryonux/*" ${KDIR:+-not -path "$KDIR/*"} | sort)

if [ -e "$REPO/.gitmodules" ]; then err ".gitmodules" "a leftover from the old repository, remove it"; fi
for old in $(grep -rIil -E 'cloud(pkg|os)' "$REPO" --exclude-dir=.git --exclude-dir=kryonux ${KDIR:+--exclude-dir="$(basename "$KDIR")"} --exclude=CHANGELOG.md --exclude=test-recipes.sh 2>/dev/null || true); do err "${old#"$REPO"/}" "contains an old CloudPkg or CloudOS name, remove the file or rename it"; done
for wf in "$REPO"/.github/workflows/*.yml; do
  [ -f "$wf" ] || continue
  case $(basename "$wf") in recipes.yml|recipes-build.yml|recipe-factory.yml|fill-checksums.yml|release.yml|gentoo-port.yml) ;; *) err "${wf#"$REPO"/}" "unknown workflow, only recipes.yml, recipes-build.yml, recipe-factory.yml, fill-checksums.yml, release.yml and gentoo-port.yml belong here" ;; esac
done

if [ -n "${KRYONUX_DIR:-}" ] && [ -f "$KRYONUX_DIR/tools/stage3/kryonux-packages.list" ]; then
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    [ -n "$(find "$REPO/$p" -name '*.kpkg' 2>/dev/null | head -1)" ] || err "stage3 list" "$p has no recipe"
  done < "$KRYONUX_DIR/tools/stage3/kryonux-packages.list"
fi

if [ -n "${KRYONUX_DIR:-}" ] || command -v "$KPKG" >/dev/null 2>&1 || [ -x "$KPKG" ]; then
  if tree_out=$("$KPKG" check "$CHECK_ROOT" 2>&1); then :; else
    bad=$(printf '%s\n' "$tree_out" | grep '^kpkg: /\|unknown category\|has no recipe\|SHA256' || true)
    [ "${REQUIRE_SHA256:-0}" = 1 ] || bad=$(printf '%s\n' "$bad" | grep -v 'SHA256 is missing' || true)
    while IFS= read -r l; do
      [ -n "$l" ] || continue
      err "tree" "$l"
    done <<< "$bad"
  fi
fi
if [ -f "$REPO/tools/fastfetch/fastfetch-2.70.0/files/config.jsonc" ] && [ -n "${KRYONUX_DIR:-}" ] && ! cmp -s "$REPO/tools/fastfetch/fastfetch-2.70.0/files/config.jsonc" "$KRYONUX_DIR/tools/stage3/fastfetch.jsonc"; then err "tools/fastfetch" "files/config.jsonc differs from tools/stage3/fastfetch.jsonc"; fi

if [ -f "$REPO/README.md" ]; then
  shown=$(grep -o 'holds \*\*[0-9]* recipes' "$REPO/README.md" | grep -o '[0-9]*' | head -1 || true)
  [ "${shown:-}" = "$total" ] || err "README.md" "recipe count is ${shown:-missing}, the tree has $total"
fi

printf '\nrecipes: %d checked, %d failed\n' "$total" "$fail"
[ "$fail" = 0 ] || exit 1
