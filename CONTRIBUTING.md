# Contributing to Saman

## Report an issue

Search [existing issues](https://github.com/israelor6/saman/issues) first. For a selection bug, include the app where it happens, your macOS and Saman versions, and a reproduction using a sample sentence. Use the private route in [SECURITY.md](SECURITY.md) for a vulnerability.

## Send a change

Fork the repo, branch from `main`, and open a pull request. Explain the behavior change and what you verified. For visual changes, share screenshots using sample data. Keep equivalent copy in all interface languages under `Resources/*.lproj`, and check keyboard interaction and reading direction in English, Hebrew, and Spanish.

Build on an Apple silicon Mac with the macOS 27 SDK.

```sh
./scripts/build.sh
./build/Saman.app/Contents/MacOS/Saman --check --skip-models
```

With English and Hebrew translation models installed, run the full `--check` as well. Verify Accessibility and Open at Login manually when changing those flows.

The static website lives in `docs/`. Preview it with `python3 -m http.server --directory docs 8000` and open `http://localhost:8000`. GitHub Pages publishes this folder from `main`.

## Release checklist

1. Update the marketing and build versions in `Resources/Info.plist` and add a changelog entry.
2. Build and run the full on-device check.
3. Prepare the ZIP and checksum. Use the Developer ID steps below for notarized releases. For an ad hoc preview, use `./scripts/package.sh` and state the signing status in the release notes.
4. Generate the signed Sparkle feed from the final ZIP using the steps below. Create a draft GitHub release for the tested commit and attach `Saman-macOS.zip`, `Saman-macOS.zip.sha256`, and `appcast.xml` together. Test the ZIP by downloading and opening it on another Mac or in a clean macOS VM. Keep the asset names so the website download and the in-app update feed both resolve through the latest public release.
5. After publishing, use **Check for Updates…** in the new build to verify the public feed. If an earlier Sparkle-enabled build is available, confirm it installs and relaunches the new build.

### In-app update feed

Increase `CFBundleVersion` with each release. Sparkle compares it to the installed build number and verifies EdDSA signatures on the feed and archive. The signing key is stored in the release Mac's login Keychain under the Sparkle account `israelor6.saman`. Keep a secure backup of that key so future releases can update existing installs.

```sh
./scripts/appcast.sh v1.8.0 build/notarized/Saman-macOS.zip
```

Pass the release notes Markdown file as a third argument to display those notes in the update prompt. The script writes `appcast.xml` alongside the final ZIP. For a noninteractive release environment, `SAMAN_SPARKLE_KEY_FILE` can point to a protected file containing the existing Sparkle signing key. Generate the feed again whenever the ZIP changes.

### Developer ID distribution

The Apple Developer Program account holder creates a [Developer ID Application certificate](https://developer.apple.com/help/account/certificates/create-developer-id-certificates). Install it with its private key in Keychain. Use `security find-identity -v -p codesigning` to find the certificate's full name.

Set up a Keychain profile for Apple's notary service. The command prompts for an [app-specific password](https://support.apple.com/en-us/102654).

```sh
xcrun notarytool store-credentials saman-notary --apple-id "YOUR_APPLE_ID" --team-id "YOUR_TEAM_ID"
```

Build the release package using the identity from Keychain.

```sh
./scripts/notarize.sh "Developer ID Application: Your Name (TEAMID)" saman-notary
```

The script builds in a temporary directory, signs with the hardened runtime and a secure timestamp, and submits the app to Apple. After acceptance it staples the ticket and checks the app extracted from the final ZIP with Gatekeeper. The ZIP and checksum go into `build/notarized/`. See [Apple's notarization workflow](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow) for details.

Use `./scripts/package.sh` for ad-hoc-signed development builds.
