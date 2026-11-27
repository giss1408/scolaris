#!/usr/bin/env bash
# The web build (output: build/web). Everything it loads comes from our own server: CanvasKit and fonts are inside the build.
set -euo pipefail
cd "$(dirname "$0")/.."
flutter pub get
flutter build web --release --csp --no-web-resources-cdn --web-renderer canvaskit --dart-define-from-file=env/web.json
