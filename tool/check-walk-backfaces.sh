#!/usr/bin/env bash
# Look for walls seen through: surfaces built with one face that the walker
# can come round behind (see tool/walk_backface_check.dart). Walks a grid
# out from every station and looks four ways from each point it reaches.
#
#   tool/check-walk-backfaces.sh [model] [--step N] [--bounds x0,z0,x1,z1]
#                                [--out DIR] [--threshold N]
#
# step is the grid's spacing in cubits (10 by default); bounds limit the
# walk (by default a hundred cubits round the stations). Parts seen through
# in N or more pixels of a 96×72 view (25 by default) are listed with
# their worst view; with --out, a render of it is written there, magenta
# where a surface is seen from behind.
set -euo pipefail
cd "$(dirname "$0")/.."
model="" step="" bounds="" out="" threshold=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --step) step="$2"; shift 2 ;;
    --bounds) bounds="$2"; shift 2 ;;
    --out) out="$2"; shift 2 ;;
    --threshold) threshold="$2"; shift 2 ;;
    -h|--help) sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *)
      if [[ -z "${model}" ]]; then model="$1"
      else echo "unexpected argument: $1" >&2; exit 2
      fi
      shift ;;
  esac
done
if [[ -n "${out}" ]]; then out="$(mkdir -p "${out}" && cd "${out}" && pwd)"; fi
WALK_MODEL="${model}" WALK_STEP="${step}" WALK_BOUNDS="${bounds}" \
  WALK_OUT="${out}" WALK_THRESHOLD="${threshold}" \
  flutter test --reporter silent tool/walk_backface_check.dart \
  | sed -u -e 's/^Shell: //' -e '/^Resolving\|^Got dep\|^  [a-z_]* [0-9]\|newer versions\|pub outdated\|^Downloading/d'
