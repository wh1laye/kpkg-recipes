#!/bin/bash
set -eu

HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(dirname "$(dirname "$HERE")")
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
W=$TMP/work
mkdir -p "$W"
(cd "$REPO" && tar cf - --exclude=./.git .) | tar xf - -C "$W"
F="python3 $HERE/factory.py --root $W"
fail=0
ok() { printf 'PASS  %s\n' "$1"; }
bad() { printf 'FAIL  %s\n' "$1"; fail=$((fail+1)); }

printf '#!/bin/sh\nexit 0\n' > "$TMP/kpkg"
chmod +x "$TMP/kpkg"
printf '{"libs/popt": "1.20", "tools/htop": "3.4.0", "system/zlib": "1.3.1"}\n' > "$TMP/fixture.json"

python3 -m py_compile "$HERE/factory.py" && ok "compiles" || bad "compiles"
$F validate > "$TMP/v.out" && ok "validate tree" || { cat "$TMP/v.out"; bad "validate tree"; }

$F check --fixture "$TMP/fixture.json" --report "$TMP/report.md" > "$TMP/c.out" || true
grep -q 'OUTDATED *libs/popt' "$TMP/c.out" && grep -q 'OUTDATED *tools/htop' "$TMP/c.out" && ! grep -q 'OUTDATED *system/zlib' "$TMP/c.out" && grep -q 'libs/popt' "$TMP/report.md" && ok "check report" || bad "check report"

cp -a "$W" "$TMP/before"
$F update --dry-run --fixture "$TMP/fixture.json" > "$TMP/d.out"
grep -q 'DRY   libs/popt: 1.19 -> 1.20' "$TMP/d.out" && diff -r "$W" "$TMP/before" >/dev/null && ok "update dry-run" || bad "update dry-run"

FACTORY_FAKE_SHA=1 $F --kpkg "$TMP/kpkg" update --fixture "$TMP/fixture.json" > "$TMP/u.out" || true
if [ -f "$W/libs/popt/popt-1.20/popt-1.20.kpkg" ] && [ ! -e "$W/libs/popt/popt-1.19" ] && grep -q '^VERSION=1.20$' "$W/libs/popt/popt-1.20/popt-1.20.kpkg" && grep -q 'popt-1.20.tar.gz' "$W/libs/popt/popt-1.20/popt-1.20.kpkg" && grep -q 'libs/popt. updated from 1.19 to 1.20' "$W/CHANGELOG.md" && [ -f "$W/tools/htop/htop-3.4.0/htop-3.4.0.kpkg" ]; then ok "update write"; else cat "$TMP/u.out"; bad "update write"; fi

for t in autotools cmake meson cargo go python; do
  $F new --dry-run --type "$t" --category libs --name "demo-$t" --version 1.0.0 --uri 'https://example.org/demo-@VERSION@.tar.gz' > "$TMP/n.out" && grep -q "PACKAGE=demo-$t" "$TMP/n.out" && ok "new dry-run $t" || bad "new dry-run $t"
  FACTORY_FAKE_SHA=1 $F --kpkg "$TMP/kpkg" new --type "$t" --category libs --name "demo-$t" --version 1.0.0 --uri 'https://example.org/demo-@VERSION@.tar.gz' --description "Demo $t package" --license MIT > "$TMP/n.out" 2>&1 && ok "new write $t" || { cat "$TMP/n.out"; bad "new write $t"; }
done

$F validate > "$TMP/v.out" && ok "validate result" || { cat "$TMP/v.out"; bad "validate result"; }
KPKG="$TMP/kpkg" bash "$W/tools/test-recipes.sh" > "$TMP/t.out" 2>&1 && ok "test-recipes on result" || { tail -5 "$TMP/t.out"; bad "test-recipes on result"; }

printf '\nfactory: %d failed\n' "$fail"
[ "$fail" = 0 ]
