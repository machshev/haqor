#!/usr/bin/env bash
# Render the walkthrough index's thumbnails (assets/walkthroughs/<id>.png),
# each model's first station, after a model or its first station changes.
#
#   tool/build-walk-thumbnails.sh [model-id]
set -euo pipefail
cd "$(dirname "$0")/.."
WALK_MODEL="${1:-}" flutter test tool/walk_thumbnails_test.dart
# Quantised to a palette: a third of the size, no visible loss at this scale.
files=(assets/walkthroughs/${1:-*}.png)
if command -v pngquant >/dev/null; then
  pngquant --force --ext .png --quality 70-90 --speed 1 "${files[@]}"
else
  nix shell nixpkgs#pngquant -c \
    pngquant --force --ext .png --quality 70-90 --speed 1 "${files[@]}"
fi
du -ch assets/walkthroughs/*.png | tail -1
