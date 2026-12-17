#!/usr/bin/env bash
# Rebuild assets/map/basemap.json from Natural Earth (public domain) at a
# pinned release and, over Israel and Transjordan, OpenBible.info's Bible
# geocoding data at a pinned commit (CC BY 4.0, its OpenStreetMap geometry
# ODbL 1.0; the same commit haqor-core's scripts/fetch-openbible-geocoding.sh
# reads), assets/map/relief/ from the Terrain Tiles (SRTM, public domain), and
# assets/map/roads.json from Itiner-e's atlas of Roman roads (CC BY 4.0) at a
# pinned Zenodo record and checksum.
# The builder reads the synced assets/db/haqor.db to retain detail near
# mapped places. Rebuild sea routes with tool/fetch-sea-routes.sh after
# changing coastlines and review the maps before committing the assets.
set -euo pipefail
cd "$(dirname "$0")/.."
readonly release="v5.1.2"
readonly base_url="https://raw.githubusercontent.com/nvkelso/natural-earth-vector/${release}/geojson"
readonly openbible="https://github.com/openbibleinfo/Bible-Geocoding-Data"
readonly openbible_commit="7eb18a5ee62f27b9b93bd6689ea272d76dd23b8f"
work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT
for layer in ne_10m_land ne_10m_lakes ne_10m_rivers_lake_centerlines \
  ne_10m_rivers_europe; do
  curl -sS -L --fail --retry 3 --output "${work}/${layer}.geojson" "${base_url}/${layer}.geojson"
done
# git checks every file against the commit's hash.
git -C "${work}" init --quiet openbible
git -C "${work}/openbible" fetch --quiet --depth 1 "${openbible}" "${openbible_commit}"
git -C "${work}/openbible" checkout --quiet FETCH_HEAD
dart run tool/build_basemap.dart "${work}" "${work}/openbible" assets/db/haqor.db assets/map/basemap.json
readonly itinere_url="https://zenodo.org/api/records/17122148/files/itinere_roads.geojson/content"
readonly itinere_sha256="4f8f5cf99f387bab2c509b1bf50143e9a3117691e316f2f46a9bb1d3d4b1cc34"
curl -sS -L --fail --retry 3 --output "${work}/itinere_roads.geojson" "${itinere_url}"
echo "${itinere_sha256}  ${work}/itinere_roads.geojson" | sha256sum --check --quiet
dart run tool/build_roads.dart "${work}/itinere_roads.geojson" \
  "${work}/ne_10m_rivers_lake_centerlines.geojson" assets/map/roads.json
# The Terrain Tiles dataset is not versioned; it has been unchanged since 2018.
readonly tiles_url="https://s3.amazonaws.com/elevation-tiles-prod/terrarium"
mkdir -p "${work}/tiles"
for tile in $(dart run tool/build_relief.dart --tiles); do
  curl -sS -L --fail --retry 3 --output "${work}/tiles/${tile//\//_}.png" "${tiles_url}/${tile}.png"
done
dart run tool/build_relief.dart "${work}/tiles" assets/map/relief
