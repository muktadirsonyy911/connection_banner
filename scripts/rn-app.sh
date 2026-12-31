#!/bin/bash
# Makes a new React Native app that uses the package the way npm delivers it,
# so CI builds what users install: scripts/rn-app.sh <new folder> [React Native version]
# Needs "npm ci" to have run in react-native/.
set -euo pipefail
[ $# = 1 ] || [ $# = 2 ] || { echo "usage: scripts/rn-app.sh <new folder> [React Native version]" >&2; exit 1; }
[ ! -e "$1" ] || { echo "$1 already exists" >&2; exit 1; }
mkdir -p "$1"
out="$(cd "$1" && pwd)"
cd "$(dirname "$0")/../react-native"
version=${2:-$(node -p "require('./package.json').devDependencies['react-native']")}
npm pack --silent --pack-destination "$out" > /dev/null

cd "$out"
npx --yes @react-native-community/cli@21.1.2 init RnExample --version "$version" --skip-install --skip-git-init
cd RnExample
npm install --no-audit --no-fund ../react-native-connection-banner-*.tgz
cat > App.tsx <<'APP'
import React, { useState } from 'react';
import { Text, View } from 'react-native';
import {
  ConnectionBannerProvider,
  useConnection,
  useOnReconnect,
} from 'react-native-connection-banner';

function Home() {
  const { status } = useConnection();
  const [reloads, setReloads] = useState(0);
  useOnReconnect(() => setReloads(n => n + 1));
  return (
    <View>
      <Text>{`${status}, reloaded ${reloads} times`}</Text>
    </View>
  );
}

export default function App() {
  return (
    <ConnectionBannerProvider serverUrl="https://example.com">
      <Home />
    </ConnectionBannerProvider>
  );
}
APP
npx tsc --noEmit
