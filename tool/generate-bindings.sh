#!/usr/bin/env bash
# Rinf's generated signed i64 codec uses ByteData accessors unavailable on web.
set -euo pipefail
cd "$(dirname "$0")/.."
rinf gen
dart run tool/patch_bindings.dart

# Flutter copies web/pkg as-is. Warn web developers without requiring a
# Rust web build for native-only work.
if [[ -f web/pkg/hub.js ]]; then
  missing=$(comm -23 \
    <(grep -hoE 'rinf_send_dart_signal_[a-z0-9_]+' lib/src/bindings/signals/*.dart | sort -u) \
    <(grep -oE 'rinf_send_dart_signal_[a-z0-9_]+' web/pkg/hub.js | sort -u))
  if [[ -n "$missing" || ! -s web/pkg/hub_bg.wasm ]]; then
    echo "Warning: stale Rust web bindings. Run 'bash tool/build-web-hub.sh' before flutter run -d chrome." >&2
  fi
fi
