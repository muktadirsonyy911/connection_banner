#!/bin/bash
# Sets one version in every package: scripts/set-version.sh 0.2.0
set -euo pipefail
cd "$(dirname "$0")/.."
new=${1:?Usage: scripts/set-version.sh <version>}
old=$(sed -n 's/^VERSION_NAME=//p' gradle.properties)

files=(
  gradle.properties
  flutter/connection_banner/pubspec.yaml
  flutter/connection_banner/android/build.gradle.kts
  flutter/connection_banner/ios/connection_banner.podspec
  flutter/connection_banner_dio/pubspec.yaml
  react-native/package.json
  react-native/android/build.gradle
)
OLD=$old NEW=$new perl -pi -e \
  's/((?:VERSION_NAME=|^version: |"version": "|s\.version = .|core-android:|connection_banner: \^))\Q$ENV{OLD}\E/$1$ENV{NEW}/' \
  "${files[@]}"
echo "$old -> $new. Now run scripts/sync-binaries.sh and update the changelogs."
