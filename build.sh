#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
TARGET="${1:-vivoactive3}"
case "$TARGET" in
  vivoactive3|vivoactive3m) ;;
  *) printf 'Unsupported device: %s\n' "$TARGET" >&2; exit 2 ;;
esac
: "${GARMIN_KEY:?Set GARMIN_KEY to the absolute path of your developer key (.der)}"
COMPILER="${MONKEYC:-monkeyc}"
mkdir -p bin
"$COMPILER" -f monkey.jungle -d "$TARGET" -y "$GARMIN_KEY" -o "bin/MountainHUD-${TARGET}.prg"
echo "Built bin/MountainHUD-${TARGET}.prg"
