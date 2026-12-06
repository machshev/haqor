#!/usr/bin/env bash
# Check the walkthroughs' stations for what shows through the land or a
# floor, or is left out though nothing hides it (see
# tool/walk_depth_check.dart). Takes some seconds for every model.
#
#   tool/check-walk-depth.sh [model [station]] [--out DIR] [--threshold N]
#
# model is a walkthrough's id (ezekiel, solomon, david, ...), station its
# number as the app shows it. Stations with N or more pixels wrong (120 by
# default; a few stations show tens of pixels at edges) are marked "!".
# With --out, a render of each is written there, red where something
# shows through and blue where something is lost.
set -euo pipefail
cd "$(dirname "$0")/.."
model="" station="" out="" threshold=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --out) out="$2"; shift 2 ;;
    --threshold) threshold="$2"; shift 2 ;;
    -h|--help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *)
      if [[ -z "${model}" ]]; then model="$1"
      elif [[ -z "${station}" ]]; then station="$1"
      else echo "unexpected argument: $1" >&2; exit 2
      fi
      shift ;;
  esac
done
if [[ -n "${out}" ]]; then out="$(mkdir -p "${out}" && cd "${out}" && pwd)"; fi
WALK_MODEL="${model}" WALK_STATION="${station}" WALK_OUT="${out}" \
  WALK_THRESHOLD="${threshold}" \
  flutter test --reporter silent tool/walk_depth_check.dart \
  | sed -u -e 's/^Shell: //' -e '/^Resolving\|^Got dep\|^  [a-z_]* [0-9]\|newer versions\|pub outdated/d'
