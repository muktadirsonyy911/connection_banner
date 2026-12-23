# Releasing

1. `scripts/set-version.sh 0.2.0`
2. `scripts/sync-binaries.sh`, then `scripts/test-all.sh`
3. Update the changelogs, commit, and push the tag `v0.2.0`. The release workflow does the rest.

## Once, before the first release

| Where | What |
|---|---|
| GitHub | The repository `muktadirsonyy911/connection_banner`. If it lives elsewhere, change the address in `gradle.properties`, the podspecs, the pubspecs and `react-native/package.json` |
| Maven Central | Prove you own the `io.github.muktadirsonyy911` namespace. Secrets: `MAVEN_CENTRAL_USERNAME`, `MAVEN_CENTRAL_PASSWORD`, `SIGNING_KEY`, `SIGNING_KEY_PASSWORD` |
| CocoaPods | `pod trunk register`. Secret: `COCOAPODS_TRUNK_TOKEN` |
| pub.dev | Publish the first version of both packages by hand, then allow GitHub Actions in each package's admin page |
| npm | Secret: `NPM_TOKEN` |

The Flutter and React Native packages carry the Android core and the XCFramework inside
themselves, so they do not wait for Maven Central or CocoaPods.
