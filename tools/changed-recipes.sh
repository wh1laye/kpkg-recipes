#!/bin/bash
set -eu

BASE=${1:-origin/master}
git diff --name-only --diff-filter=AM "$BASE"...HEAD -- '*/*/*/*.kpkg' | sort
