#!/usr/bin/env bash
# Makes the upload key for Google Play, once. It writes two files into the folder "keys" (never
# committed): the key in base64 and its password, for the secrets ANDROID_KEYSTORE and
# ANDROID_KEYSTORE_PASSWORD. Keep a copy in a safe place. A lost upload key can be replaced in the Play
# Console; needs keytool (part of Java).
set -euo pipefail
cd "$(dirname "$0")/.."
[ ! -e keys/android.jks ] || { echo "There is a key already: keys/android.jks" >&2; exit 1; }
mkdir -p keys; chmod 700 keys; umask 077
word="$(head -c 24 /dev/urandom | base64 | tr -dc 'A-Za-z0-9')"
keytool -genkeypair -keystore keys/android.jks -storetype PKCS12 -keyalg RSA -keysize 2048 -validity 10000 -alias upload -storepass "$word" -dname "CN=Tapish"
base64 -w0 keys/android.jks > keys/ANDROID_KEYSTORE.txt
printf '%s' "$word" > keys/ANDROID_KEYSTORE_PASSWORD.txt
echo "Made: keys/ANDROID_KEYSTORE.txt and keys/ANDROID_KEYSTORE_PASSWORD.txt"
