#!/usr/bin/env bash
# Rebuild lib/src/walkthrough/<site>_land_data.dart, the land under one of the
# tabernacle walkthrough's sites (see tool/build_site_land.dart). The Terrain
# Tiles it reads are kept in a cache outside the repository.
#
# Usage: tool/build-site-land.sh <sinai|kadesh|moab|shiloh|gibeon|carmel>
set -euo pipefail
cd "$(dirname "$0")/.."
site="${1:?usage: tool/build-site-land.sh <site>}"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/haqor/terrarium"
mkdir -p "${cache}"
out="lib/src/walkthrough/${site}_land_data.dart"
dart run tool/build_site_land.dart "${site}" "${cache}" "${out}"
dart format "${out}"
