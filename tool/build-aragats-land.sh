#!/usr/bin/env bash
# Rebuild lib/src/walkthrough/aragats_land_data.dart, the land of Mount
# Aragats under the walkthroughs "The garden of Eden" and "The ark on the
# mountains of Ararat" (see tool/build_aragats_land.dart). The Terrain Tiles
# it reads are kept in a cache outside the repository; the rivers come from
# haqor-core's data/place_overrides.json.
set -euo pipefail
cd "$(dirname "$0")/.."
core="${HAQOR_CORE:-../haqor-core}"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/haqor/terrarium"
mkdir -p "${cache}"
dart run tool/build_aragats_land.dart "${cache}" "${core}" \
  lib/src/walkthrough/aragats_land_data.dart
dart format lib/src/walkthrough/aragats_land_data.dart
