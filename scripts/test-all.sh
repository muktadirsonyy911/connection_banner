#!/bin/bash
# Every automated test but the Swift ones, which need a simulator (see CI).
set -euo pipefail
cd "$(dirname "$0")/.."
./gradlew :core:testAndroidHostTest :core:iosSimulatorArm64Test :android:okhttp:testDebugUnitTest
for package in connection_banner connection_banner_dio; do
  (cd "flutter/$package" && flutter analyze . && flutter test)
done
(cd react-native && npm run typecheck && npm test)
