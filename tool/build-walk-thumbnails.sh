#!/usr/bin/env bash
# Render the site, event and item thumbnails for the explorer.
#
#   tool/build-walk-thumbnails.sh [model-id]
set -euo pipefail
cd "$(dirname "$0")/.."
WALK_MODEL="${1:-}" flutter test tool/walk_thumbnails_test.dart
# Quantised to a palette: a third of the size, no visible loss at this scale.
files=(assets/walkthroughs/${1:-*}.png)
if [[ -n ${1:-} ]]; then
  shopt -s nullglob
  files+=(assets/walkthroughs/"$1"-{item,event}-*.png)
fi
if command -v pngquant >/dev/null; then
  pngquant --force --ext .png --speed 5 "${files[@]}"
else
  nix shell nixpkgs#pngquant -c \
    pngquant --force --ext .png --speed 5 "${files[@]}"
fi
du -ch assets/walkthroughs/*.png | tail -1
