#!/usr/bin/env bash
# Syncs official `.dlmod` packs from the companion repository
# (https://github.com/DenisVargaeu/daylog-modules) into `docs/modules/`
# and validates all packs.
set -euo pipefail

APP_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MODULES_REPO="${1:-$APP_ROOT/modules}"

if [ ! -d "$MODULES_REPO/modules" ]; then
  MODULES_REPO="$APP_ROOT/../daylog-modules"
fi

if [ ! -d "$MODULES_REPO/modules" ]; then
  echo "Modules submodule/repo not found. Run:"
  echo "  git submodule update --init --recursive"
  exit 1
fi

python3 "$MODULES_REPO/scripts/validate_modules.py"
mkdir -p "$APP_ROOT/docs/modules"
rm -f "$APP_ROOT/docs/modules/"*.dlmod
cp "$MODULES_REPO/modules/"*.dlmod "$APP_ROOT/docs/modules/"
echo "Synced $(ls -1 "$APP_ROOT/docs/modules/"*.dlmod | wc -l) .dlmod packs into docs/modules/."
