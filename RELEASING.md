# Releasing

Write what changed under `## 0.2.0` in the three `CHANGELOG.md` files, commit, then:

```bash
scripts/release.sh 0.2.0
```

It sets the version everywhere, builds, tests, commits, tags and pushes, then uploads to pub.dev,
npm, Maven Central and CocoaPods at the same time. The tag is the release for Swift Package
Manager. If one of them fails, run the same command again: it skips what is already published.

```bash
scripts/release.sh --check          # which accounts are ready
scripts/release.sh 0.2.0 pub npm    # only some of them
```

## Accounts, once

| Where | How |
|---|---|
| pub.dev | `dart pub login`. The Google account you use owns the packages |
| npm | `npm login`. If your account asks for a code on every publish, use an access token that is allowed to skip it: `npm config set //registry.npmjs.org/:_authToken <token>` |
| CocoaPods | `pod trunk register <email> '<name>'`, then open the link in the email |
| Maven Central | See below |

### Maven Central

1. Sign in to https://central.sonatype.com with GitHub. That gives you the
   `io.github.muktadirsonyy911` namespace.
2. On your [account page](https://central.sonatype.com/account) there, generate a user token.
3. `brew install gnupg`, then `scripts/setup-maven.sh`. It asks for the token, makes a signing key,
   and saves both in `~/.gradle/gradle.properties`, outside this repository. Never paste them
   anywhere else.

The Flutter and React Native packages carry the Android core and the XCFramework inside
themselves, so they do not wait for Maven Central or CocoaPods.
