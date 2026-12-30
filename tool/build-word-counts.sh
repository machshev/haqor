#!/usr/bin/env bash
# Write the counts the word cloud page draws from (web/wordcloud/data) out of
# the bundled database. tool/build-web.sh runs this; run it alone before
# `flutter run -d chrome` or serving web/ to try the page.
set -euo pipefail

app="$(cd "$(dirname "$0")/.." && pwd)"
cd "$app"
rm -rf web/wordcloud/data
cargo run --release -p word_counts -- assets/db web/wordcloud/data
