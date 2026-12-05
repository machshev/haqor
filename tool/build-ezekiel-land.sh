#!/usr/bin/env bash
# Rebuild lib/src/walkthrough/ezekiel_land_data.dart, the land under the
# walkthrough "The temple of Ezekiel's vision" (see
# tool/build_ezekiel_land.dart). The Terrain Tiles it reads are kept in a
# cache outside the repository.
set -euo pipefail
cd "$(dirname "$0")/.."
cache="${XDG_CACHE_HOME:-$HOME/.cache}/haqor/terrarium"
mkdir -p "${cache}"
dart run tool/build_ezekiel_land.dart "${cache}" \
  lib/src/walkthrough/ezekiel_land_data.dart
dart format lib/src/walkthrough/ezekiel_land_data.dart
