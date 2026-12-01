#!/usr/bin/env bash
# Rebuild assets/map/trails.json, the ways the place maps draw journey legs no
# highway serves (see tool/build_trails.dart). Run after syncing haqor.db
# (tool/sync-dbs.sh) when journeys, sequences or places change, or after
# rebuilding the roads; review the maps afterwards. The Terrain Tiles it reads
# are kept in a cache outside the repository.
set -euo pipefail
cd "$(dirname "$0")/.."
cache="${XDG_CACHE_HOME:-$HOME/.cache}/haqor/terrarium"
mkdir -p "${cache}"
dart run tool/build_trails.dart assets/db/haqor.db "${cache}" assets/map/trails.json
