# Atrium Android build

Atrium is intended to be built in a private GitHub repository with GitHub Actions.
No local Android/Flutter SDK is required for normal releases.

## GitHub Actions secrets

The workflow `.github/workflows/atrium-android.yml` expects four repository secrets:

- `ATRIUM_KEYSTORE_B64` — base64-encoded release keystore
- `ATRIUM_KEY_ALIAS` — release key alias
- `ATRIUM_STORE_PASSWORD` — keystore password
- `ATRIUM_KEY_PASSWORD` — key password

The release key itself must never be committed to the repository.

## Build target

The default Atrium workflow builds only Android ARM64 (`arm64-v8a`) and uploads:

- `Atrium-v<version>-arm64-v8a.apk`
- `Atrium-APK-SHA256.txt`

The APK signature is verified with Android `apksigner` before upload.

## Upstream core

The original FlClash project keeps `core/Clash.Meta` as a git submodule. The source ZIP
used to bootstrap Atrium did not preserve the gitlink, so the Atrium workflow explicitly
clones the public `chen08209/Clash.Meta` repository's `FlClash` branch during CI.
