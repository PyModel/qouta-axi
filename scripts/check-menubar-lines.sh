#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

# Scope to the new companion; existing CLI sources are outside this gate.
check='FNR == 1001 { print FILENAME ": exceeds 1000 lines"; failed = 1 } END { exit failed }'
awk "$check" docs/menubar-prototype.html
find menubar \( -name .build -o -name .swiftpm -o -name dist \) -prune -o \
  -type f \( -name '*.swift' -o -name '*.sh' -o -name '*.plist' \) -print0 |
  xargs -0 awk "$check" /dev/null
