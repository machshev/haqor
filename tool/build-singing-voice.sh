#!/usr/bin/env bash
# Measures the reader's singing voice anew into assets/audio/voice/singer.bin.
#
# Fetches the "thorsten" German voice for Piper (medium; both its recordings
# and the voice it was trained on are CC0) and has it say each consonant with
# each vowel. The consonants of the older pronunciation come from the "clartts"
# Classical Arabic voice (CC BY 4.0). Needs nix, for Python and its libraries,
# and about two minutes.
# The voice varies a little from one saying to the next, so a rebuilt file
# differs from the last without anything having changed.
set -euo pipefail
cd "$(dirname "$0")/.."

voices=https://huggingface.co/rhasspy/piper-voices/resolve/main
model=de/de_DE/thorsten/medium/de_DE-thorsten-medium.onnx
older=ar/ar_JO/clartts/medium/ar_JO-clartts-medium.onnx
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
curl -fsSL -o "$work/voice.onnx" "$voices/$model"
curl -fsSL -o "$work/voice.json" "$voices/$model.json"
curl -fsSL -o "$work/older.onnx" "$voices/$older"
curl -fsSL -o "$work/older.json" "$voices/$older.json"

python=$(nix build --no-link --print-out-paths --impure --expr '
  (import (builtins.getFlake "nixpkgs") { }).python3.withPackages
    (p: [ p.numpy p.onnx p.onnxruntime p.pyworld ])')
# The work is spread over processes: a thread each is enough.
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
mkdir -p assets/audio/voice
"$python/bin/python3" -I tool/singing_voice/build_voice.py \
  "$work/voice.onnx" "$work/voice.json" assets/audio/voice/singer.bin
"$python/bin/python3" -I tool/singing_voice/add_older_sounds.py \
  "$work/older.onnx" "$work/older.json" assets/audio/voice/singer.bin
