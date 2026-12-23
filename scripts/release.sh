#!/bin/bash
# Publishes one version everywhere with one command.
#
#   scripts/release.sh 0.1.0             every platform
#   scripts/release.sh 0.1.0 pub npm     only these: pub npm maven cocoapods
#   scripts/release.sh --check           which accounts are ready; changes nothing
#
# Swift Package Manager needs only the git tag, which every release makes.
# Run it again after a failure: what is already published is skipped.
set -uo pipefail
cd "$(dirname "$0")/.."

ALL="pub npm maven cocoapods"
GROUP_PATH=io/github/muktadirsonyy911
LOGS=build/release

if ! java -version >/dev/null 2>&1; then
  studio="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
  [ -d "$studio" ] && export JAVA_HOME="${JAVA_HOME:-$studio}"
fi
export LANG="${LANG:-en_US.UTF-8}"

fail() { echo "✗ $*" >&2; exit 1; }
answers() { curl -fsS -o /dev/null "$1" 2>/dev/null; }

# --- Accounts ---------------------------------------------------------------

gradle_has() {
  local env="ORG_GRADLE_PROJECT_$1"
  [ -n "${!env:-}" ] || grep -q "^$1=." ~/.gradle/gradle.properties 2>/dev/null
}

ready() {
  case $1 in
    pub) [ -s "${PUB_CREDENTIALS:-$HOME/Library/Application Support/dart/pub-credentials.json}" ] ;;
    npm) npm whoami >/dev/null 2>&1 ;;
    maven) gradle_has mavenCentralUsername && gradle_has mavenCentralPassword &&
      gradle_has signingInMemoryKey ;;
    cocoapods) pod trunk me >/dev/null 2>&1 ;;
  esac
}

how_to_sign_in() {
  case $1 in
    pub) echo "run: dart pub login" ;;
    npm) echo "run: npm login" ;;
    maven) echo "run: scripts/setup-maven.sh (see RELEASING.md)" ;;
    cocoapods) echo "run: pod trunk register <email> '<name>', then open the link in the email" ;;
  esac
}

check_accounts() {
  local target missing=0
  for target in "$@"; do
    if ready "$target"; then
      echo "✓ $target"
    else
      echo "✗ $target: $(how_to_sign_in "$target")"
      missing=1
    fi
  done
  return $missing
}

if [ "${1:-}" = --check ]; then
  # shellcheck disable=SC2086
  check_accounts $ALL
  exit
fi

# --- What to publish --------------------------------------------------------

version=${1:-}
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "Usage: scripts/release.sh <version> [$ALL]"
shift
targets="${*:-$ALL}"
for target in $targets; do
  [[ " $ALL " == *" $target "* ]] || fail "Unknown platform: $target (one of: $ALL)"
done

published() {
  case $1 in
    pub) answers "https://pub.dev/api/packages/connection_banner/versions/$version" &&
      answers "https://pub.dev/api/packages/connection_banner_dio/versions/$version" ;;
    npm) answers "https://registry.npmjs.org/react-native-connection-banner/$version" ;;
    maven) answers "https://repo.maven.apache.org/maven2/$GROUP_PATH/connection-banner/$version/connection-banner-$version.pom" ;;
    cocoapods) curl -fsS https://trunk.cocoapods.org/api/v1/pods/ConnectionBanner 2>/dev/null |
      grep -q "\"name\":\"$version\"" ;;
  esac
}

# --- Before anything is changed ---------------------------------------------

echo "Accounts"
# shellcheck disable=SC2086
check_accounts $targets ||
  fail "Sign in first, or name only the platforms that are ready: scripts/release.sh $version pub npm"

[ "$(git branch --show-current)" = main ] || fail "Not on main."
[ -z "$(git status --porcelain)" ] || fail "There are uncommitted changes."
git fetch -q origin main --tags || fail "Can't reach the git remote."
git merge-base --is-ancestor origin/main HEAD || fail "main is behind origin: run git pull."
for file in flutter/connection_banner flutter/connection_banner_dio react-native; do
  grep -qx "## $version" "$file/CHANGELOG.md" ||
    fail "$file/CHANGELOG.md has no \"## $version\". Write what changed, commit, and run again."
done

echo
echo "This publishes $version to: $targets"
echo "A published version can't be replaced, only followed by a newer one."
read -r -p "Type the version to go on: " answer
[ "$answer" = "$version" ] || fail "Stopped. Nothing was published."
mkdir -p "$LOGS"

# --- Version, tests, tag ----------------------------------------------------

if git rev-parse -q --verify "refs/tags/$version" >/dev/null; then
  [ "$(git rev-parse "$version^{commit}")" = "$(git rev-parse HEAD)" ] ||
    fail "The tag $version exists on another commit. Use a new version, or: git checkout -B main $version"
  echo "✓ $version is tagged already: going on from there"
else
  step() {
    echo "… $1"
    "${@:2}" >"$LOGS/prepare.log" 2>&1 || { tail -30 "$LOGS/prepare.log"; fail "$1 failed. Nothing was published."; }
  }
  step "Setting the version" scripts/set-version.sh "$version"
  step "Building the core" scripts/sync-binaries.sh
  step "Testing" scripts/test-all.sh
  git add -A
  git diff --cached --quiet || git commit -q -m "Version $version" || fail "Commit failed."
  git tag "$version" || fail "Tag failed."
fi
git push -q --atomic origin main "refs/tags/$version" || fail "Push failed. Nothing was published."
echo "✓ Swift Package Manager (tag $version)"

# --- Publish ----------------------------------------------------------------

publish_pub() {
  # The Dio adapter needs the main package, so it goes second.
  local package
  for package in connection_banner connection_banner_dio; do
    answers "https://pub.dev/api/packages/$package/versions/$version" && continue
    (cd "flutter/$package" && flutter pub publish --force) || return 1
  done
}
publish_npm() { (cd react-native && npm publish --access public); }
publish_maven() { ./gradlew publishAndReleaseToMavenCentral; }
publish_cocoapods() { pod trunk push ConnectionBanner.podspec; }

publish() {
  rm -f "$LOGS/$1.result"
  [[ " $targets " == *" $1 "* ]] || return 0
  if published "$1"; then
    echo "already published" >"$LOGS/$1.result"
  elif "publish_$1" >"$LOGS/$1.log" 2>&1 </dev/null; then
    echo "published" >"$LOGS/$1.result"
  else
    echo "FAILED: see $LOGS/$1.log" >"$LOGS/$1.result"
  fi
  echo "  $1: $(cat "$LOGS/$1.result")"
}

echo "Publishing (a few minutes)"
publish pub &
publish npm &
# One after the other: both compile, which is too much at once for a small Mac.
(publish maven; publish cocoapods) &
wait

failed=""
for target in $targets; do
  grep -q FAILED "$LOGS/$target.result" 2>/dev/null && failed="$failed $target"
done
if [ -n "$failed" ]; then
  for target in $failed; do echo; echo "== $target"; tail -15 "$LOGS/$target.log"; done
  echo
  fail "Not published:$failed. Fix it and run again: scripts/release.sh $version$failed"
fi
echo "✓ $version is out. Maven Central can take up to an hour to show it."
