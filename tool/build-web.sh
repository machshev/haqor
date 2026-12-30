#!/usr/bin/env bash
# Build the installable offline PWA. Run inside `nix develop`.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
app="$here/.."

cd "$app"
bash "$here/build-web-hub.sh"
bash "$here/build-word-counts.sh"
dart run "$here/patch_bindings.dart"
flutter build web --release "$@"
dart run "$here/generate_service_worker.dart"

echo "PWA bundle ready in build/web"
