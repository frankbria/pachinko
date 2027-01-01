#!/usr/bin/env bash
# Makes a signing key that is thrown away with the machine, and the
# android/key.properties that names it, so that CI can build a release without
# the real upload key. Same format as the real one (PKCS12), so the same code
# signs with both. Google Play would refuse what it signs.
set -euo pipefail
cd "$(dirname "$0")/.."

if [ -e android/key.properties ]; then
  echo "android/key.properties exists; leaving it alone" >&2
  exit 1
fi

store="$(mktemp -d)/throwaway.p12"
password="$(openssl rand -hex 16)"
keytool -genkeypair -storetype PKCS12 -keystore "$store" -alias upload \
  -keyalg RSA -keysize 2048 -validity 2 -dname "CN=Throwaway CI key" \
  -storepass "$password" -keypass "$password"
umask 077
cat > android/key.properties <<PROPERTIES
storeFile=$store
storePassword=$password
keyPassword=$password
keyAlias=upload
PROPERTIES
