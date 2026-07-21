#!/usr/bin/env bash
set -euo pipefail

# Run once from a machine with Flutter installed. It generates the Android
# platform boilerplate without replacing the Dart source in this repository.
cd "$(dirname "$0")/.."
flutter create --platforms=android --org com.medqbank .

echo "Android platform created. Next: add the on-device OCR handler described in README.md."
