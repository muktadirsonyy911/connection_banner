#!/bin/bash
# Builds the core and copies it into the iOS, Flutter and React Native packages,
# which ship it inside themselves. Run it after any change in core/.
set -euo pipefail
cd "$(dirname "$0")/.."

./gradlew :core:assembleConnectionCoreReleaseXCFramework

framework=core/build/XCFrameworks/release/ConnectionCore.xcframework
# Smaller, and without the paths of the machine that built it.
find "$framework" -name ConnectionCore -type f -exec xcrun strip -S {} \;
for dir in ios/Frameworks \
  flutter/connection_banner/ios/connection_banner/Frameworks \
  react-native/ios/Frameworks; do
  mkdir -p "$dir"
  rm -rf "$dir/ConnectionCore.xcframework"
  cp -R "$framework" "$dir/"
done

core=io/github/muktadirsonyy911/connection-banner-core-android
rm -rf "build/localMaven/$core" # No older versions.
./gradlew :core:publishAndroidPublicationToBundleRepository
for dir in flutter/connection_banner/android/maven react-native/android/maven; do
  rm -rf "$dir"
  mkdir -p "$dir/$core"
  cp -R "build/localMaven/$core/." "$dir/$core/"
  # Signatures are for Maven Central only.
  find "$dir" -name '*.asc*' -type f -delete
done
echo "Synced."
