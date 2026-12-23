#!/bin/bash
# Once per Mac: saves the Maven Central token and a signing key in ~/.gradle/gradle.properties,
# outside this repository. Asks for the secrets; shows none of them.
set -euo pipefail
cd "$(dirname "$0")/.."
file=~/.gradle/gradle.properties

fail() { echo "✗ $*" >&2; exit 1; }
ask() { # ask <variable> <question>, without showing the answer
  local answer
  read -r -s -p "$2: " answer; echo
  [ -n "$answer" ] || fail "Nothing entered. Nothing was saved."
  printf -v "$1" %s "$answer"
}

command -v gpg >/dev/null || fail "Run first: brew install gnupg"

echo "From https://central.sonatype.com/account, Generate User Token (paste; nothing shows):"
ask username "Username"
ask password "Password"

echo "Choose a password for the signing key, and keep it somewhere safe:"
ask passphrase "Key password"
ask again "Once more"
[ "$passphrase" = "$again" ] || fail "The two are different. Nothing was saved."

sign() { gpg --batch --yes --quiet --pinentry-mode loopback --passphrase-fd 0 "$@" <<<"$passphrase"; }
owner="$(git config user.name) <$(git config user.email)>"
key_id() { gpg --list-secret-keys --with-colons "=$owner" 2>/dev/null | awk -F: '$1 == "fpr" { print $10; exit }'; }

key=$(key_id || true)
if [ -z "$key" ]; then
  echo "… Making a signing key for $owner"
  sign --quick-generate-key "$owner" rsa4096 sign never
  key=$(key_id)
fi
secret=$(sign --export-secret-keys --armor "$key" | grep -v -e '^-----' -e '^$' -e '^=' | tr -d '\r\n') ||
  fail "Can't open the signing key: wrong password for the key you already have?"
[ -n "$secret" ] || fail "The signing key came out empty. Nothing was saved."

echo "… Sending the public half to keyserver.ubuntu.com"
# Over HTTPS: gpg's own way out is blocked on some networks.
gpg --export --armor "$key" |
  curl -fsS --retry 3 -o /dev/null --data-urlencode keytext@- https://keyserver.ubuntu.com/pks/add ||
  fail "Can't reach the key server. Nothing was saved; run this again."

# A backslash has a meaning in .properties files.
line() { printf '%s=%s\n' "$1" "${2//\\/\\\\}"; }
umask 077
mkdir -p ~/.gradle
new=$(mktemp ~/.gradle/gradle.properties.XXXXXX)
[ ! -f "$file" ] || grep -v -E '^(mavenCentral(Username|Password)|signingInMemoryKey(Password)?)=' "$file" >"$new" || true
{
  line mavenCentralUsername "$username"
  line mavenCentralPassword "$password"
  line signingInMemoryKeyPassword "$passphrase"
  line signingInMemoryKey "$secret"
} >>"$new"
mv "$new" "$file"
echo "✓ Saved in $file. Now: scripts/release.sh --check"
