#!/usr/bin/env bash
# Checks the signature of a manifest with the published key and prints what it says.
#
#   scripts/verify-manifest.sh manifests/ffmpeg.json
set -euo pipefail

MANIFEST="$1"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
jq -j '.payload' "$MANIFEST" > "$WORK/payload"
jq -r '.signature' "$MANIFEST" | base64 -d > "$WORK/signature"
openssl pkeyutl -verify -pubin -inkey "$HERE/keys/signing-key.pub.pem" -rawin \
  -in "$WORK/payload" -sigfile "$WORK/signature"
jq . "$WORK/payload"
