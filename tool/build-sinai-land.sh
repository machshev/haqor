#!/usr/bin/env bash
# Rebuild lib/src/walkthrough/sinai_land_data.dart, the land about Jabal
# al-Lawz under the walkthrough "The tabernacle at Sinai" (see
# tool/build_sinai_land.dart). The Terrain Tiles it reads are kept in a cache
# outside the repository.
set -euo pipefail
cd "$(dirname "$0")/.."
cache="${XDG_CACHE_HOME:-$HOME/.cache}/haqor/terrarium"
mkdir -p "${cache}"
dart run tool/build_sinai_land.dart "${cache}" lib/src/walkthrough/sinai_land_data.dart
dart format lib/src/walkthrough/sinai_land_data.dart
