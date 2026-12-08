# Spark Tools

[Português](README.pt-BR.md)

Helper programs that [Spark Browser](https://github.com/BadTonho/SparkBrowser) downloads on demand,
built and published here so they can be updated without a new Spark release.

| Tool | What Spark uses it for | Workflow | Manifest |
|------|------------------------|----------|----------|
| FFmpeg (LGPL build) | Joining the separate video and audio tracks of a stream, download previews | [`ffmpeg.yml`](.github/workflows/ffmpeg.yml) | [`manifests/ffmpeg.json`](manifests/ffmpeg.json) |

## How it works

1. A workflow builds the tool from its official, signature-checked source for every system
   Spark supports, and publishes the result in a release of this repository
   (`<tool>-<version>-<build>`), with the source and the license.
2. The same workflow writes the tool's **manifest**: which file to download for each system, its
   size and SHA-256, and the SHA-256 of the program inside. The manifest is signed with this
   repository's Ed25519 key and committed to `manifests/`.
3. Spark reads the manifest from `main`, checks the signature with the public key built into it,
   and only then downloads the file, checking both hashes before the program is used.

Spark also carries a copy of the manifest that was current when it was built, so it works even when
this repository cannot be reached.

## Manifests

```json
{
  "payload": "{\"schema\":1,\"tool\":\"ffmpeg\",\"serial\":1,...}",
  "signature": "<base64 Ed25519 signature of the payload bytes>"
}
```

The payload is kept as a string so its bytes are exactly the ones signed. Inside it:

| Field | Meaning |
|-------|---------|
| `schema` | Format version, `1`. |
| `tool` | The tool's name, the same as the manifest file. |
| `serial` | Grows by one with every manifest. Spark never accepts a serial lower than one it has seen, so an old manifest cannot be replayed. |
| `version`, `build` | The tool's version and the build of that version (the release tag is `<tool>-<version>-<build>`). |
| `published` | When it was signed (UTC). |
| `assets` | One entry per system (`windows-x86_64`, `linux-x86_64`): `url`, `sha256` and `bytes` of the download, and `program_sha256` of the program inside. |

Check a manifest by hand (needs `jq` and OpenSSL 3):

```sh
scripts/verify-manifest.sh manifests/ffmpeg.json
```

## Publishing a new build

Run the tool's workflow from the **Actions** tab (or `gh workflow run ffmpeg.yml -f version=9.1 -f build=4`).
Use a new build number for every run; the release tag must not exist yet. When the workflow finishes,
the new manifest is on `main` and Spark picks it up on its next check.

## The signing key

- The private key is the secret `TOOLS_SIGNING_KEY` (Ed25519, PEM) of the `signing` environment, which only workflows running from `main` can use. The workflow checks it first and stops before building when it does not match the public key. A copy is kept
  offline by the maintainer; it is never committed.
- The public key is [`keys/signing-key.pub.pem`](keys/signing-key.pub.pem) and is built into Spark.
  The signing script refuses a secret that does not match it.
- To replace the key, add the new public key to Spark first (Spark accepts a list), release Spark,
  and only then change the secret and this file.

## Licenses

The scripts in this repository are under the [Apache License 2.0](LICENSE). The programs published
in the releases keep their own licenses (FFmpeg: LGPL 2.1 or later), which are attached to every
release together with the exact source they were built from.
