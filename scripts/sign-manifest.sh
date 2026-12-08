#!/usr/bin/env bash
# Writes the signed manifest of a published tool build, which Spark reads to know what to download.
#
#   SIGNING_KEY=<Ed25519 private key, PEM> \
#     scripts/sign-manifest.sh <tool> <version> <build> <release tag> <files folder> <manifest>
#
# The folder holds, for every target, the program `<tool>-<version>-<target>[.exe]` and the file
# Spark downloads, the same name with `.gz`. The serial is one more than the one in the manifest
# being replaced, so Spark never goes back to an older manifest. The payload is signed as written
# and kept as a string, so its bytes are exactly the ones signed (README.md, "Manifests").
set -euo pipefail

TOOL="$1"
VERSION="$2"
BUILD="$3"
TAG="$4"
FILES="$5"
MANIFEST="$6"
: "${SIGNING_KEY:?SIGNING_KEY must hold the private key}"
REPOSITORY="${GITHUB_REPOSITORY:-TonhoStudios/spark-tools}"
HERE="$(cd "$(dirname "$0")/.." && pwd)"

PREVIOUS=0
if [ -f "$MANIFEST" ]; then
  PREVIOUS="$(jq -r '.payload | fromjson | .serial' "$MANIFEST")"
fi
SERIAL=$((PREVIOUS + 1))

ASSETS='{}'
for TARGET in windows-x86_64 linux-x86_64; do
  PROGRAM="$TOOL-$VERSION-$TARGET"
  [ "$TARGET" = windows-x86_64 ] && PROGRAM="$PROGRAM.exe"
  FILE="$PROGRAM.gz"
  ASSETS="$(jq -c \
    --arg target "$TARGET" \
    --arg url "https://github.com/$REPOSITORY/releases/download/$TAG/$FILE" \
    --arg sha256 "$(sha256sum "$FILES/$FILE" | cut -d' ' -f1)" \
    --argjson bytes "$(stat -c %s "$FILES/$FILE")" \
    --arg program "$(sha256sum "$FILES/$PROGRAM" | cut -d' ' -f1)" \
    '. + {($target): {url: $url, sha256: $sha256, bytes: $bytes, program_sha256: $program}}' \
    <<<"$ASSETS")"
done

PAYLOAD="$(jq -cn \
  --arg tool "$TOOL" \
  --argjson serial "$SERIAL" \
  --arg version "$VERSION" \
  --arg build "$BUILD" \
  --arg published "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --argjson assets "$ASSETS" \
  '{schema: 1, tool: $tool, serial: $serial, version: $version, build: $build, published: $published, assets: $assets}')"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
(umask 077 && printf '%s\n' "$SIGNING_KEY" > "$WORK/key.pem")
printf '%s' "$PAYLOAD" > "$WORK/payload"
openssl pkeyutl -sign -inkey "$WORK/key.pem" -rawin -in "$WORK/payload" -out "$WORK/signature"
# The key must be the one whose public half is published here and built into Spark.
openssl pkeyutl -verify -pubin -inkey "$HERE/keys/signing-key.pub.pem" -rawin \
  -in "$WORK/payload" -sigfile "$WORK/signature" >/dev/null

mkdir -p "$(dirname "$MANIFEST")"
jq -n --arg payload "$PAYLOAD" --arg signature "$(base64 -w0 "$WORK/signature")" \
  '{payload: $payload, signature: $signature}' > "$MANIFEST"
echo "Signed $MANIFEST (serial $SERIAL):"
jq -r '.payload | fromjson' "$MANIFEST"
