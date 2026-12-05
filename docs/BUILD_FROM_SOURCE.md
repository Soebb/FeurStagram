# Build from source

This guide explains how to build Feurstagram yourself. The build downloads the
pinned, public Morphe source projects and compiles them locally with Gradle.
**No GitHub account, Personal Access Token, or GitHub Packages credentials are
required.**

## Requirements

- JDK 21
- Android SDK with the required platform/build-tools installed and
  `ANDROID_HOME` (or `ANDROID_SDK_ROOT`) configured
- `curl`, `tar`, and `perl` (used by the Morphe source bootstrap script)
- A supported Instagram APK (arm64-v8a from a trusted source such as APKMirror)

## Steps

1. Clone the repository.
   ```sh
   git clone https://github.com/Soebb/FeurStagram.git
   cd FeurStagram
   ```

2. Build and apply the patches to your Instagram APK.
   ```sh
   ./build.sh instagram.apk
   ```
   On the first run, the bootstrap script downloads pinned public source
   archives for Morphe Gradle Plugin 1.3.2, Morphe Patcher 1.5.2, and Morphe
   Patches Library 1.2.0 into `build/morphe-sources/`. They are compiled as
   local Gradle composite builds. Later runs reuse the cached sources.

   Add `--clone` to install alongside stock Instagram, and `--install` to push
   to a connected device:
   ```sh
   ./build.sh instagram.apk --clone --install
   ```

3. Install the signed result (if you did not pass `--install`).
   ```sh
   adb install -r feurstagram.apk
   ```

## Development on a phone

Build and install **FeurStagram Dev** with `--dev --install`.

```sh
./build.sh instagram.apk --dev --install
```

`--dev` produces `feurstagram-dev.apk` with the package
`com.instagram.android.feurstagram.dev` and its own app data and sign-in session.
Use a dedicated Instagram test account and keep the same signing key across
builds so `adb install -r` preserves the session. Add `--debug` for the optional
ADB debug bridge. Update the development app by rebuilding with `--dev`.

## Signing

The bundle is signed during the build. Set `FEURSTAGRAM_KEYSTORE_PASS` (and
optionally `FEURSTAGRAM_KEY_PASS`) to sign with `feurstagram.keystore`;
otherwise a throwaway keystore is generated. Do not commit your keystore, and
keep the same one to reinstall without losing app data.

## Notes

- The Morphe source versions are pinned in `scripts/bootstrap-morphe.sh`.
  To update them, change the version constants there and test a clean build.
- The bootstrap cache lives under `build/` and can be removed to force a fresh
  download.
- Only use APKs from trusted sources.
- Patches are fingerprint-based, so a new Instagram version usually only needs a
  rebuild.
- If the build fails, check open issues or create a bug report.
