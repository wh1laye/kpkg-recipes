#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
while IFS= read -r f; do
  uri=$(sed -n 's/^SRC_URI="\(.*\)"$/\1/p' "$f" | head -1)
  url=${uri%% *}
  h=$(curl -fL --retry 2 "$url" | sha256sum | cut -d' ' -f1)
  sed -i "s#^SRC_URI=.*#&\nSHA256=\"$h\"#" "$f"
  printf '%s %s\n' "$h" "$f"
done < <(grep -L '^SHA256=' $(find . -name '*.kpkg'))
