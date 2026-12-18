# Release checklist (maintainer)

How signed releases of CubbiFile are cut. CI builds are **verification
only** (debug-signed fallback, artifact `cubbifile-ci-verify`); signed
release artifacts are built locally from the exact tagged commit and
published with `gh`. Never move a published tag, and never reuse a
`versionCode` (Play consumes it permanently).

## 1. Version bump

- `pubspec.yaml`: `version: X.Y.Z+<build>`: bump build number on every
  uploadable artifact (e.g. `1.0.1+2` after `1.0.0+1`).
- Catalog pin (rev7): set `kCommunityCatalogRef` in
  `lib/domain/community_catalog.dart` to the exact commit SHA of
  `jjjardev/cubbifile-apps` reviewed for this release, in the same
  commit as the version bump. Never ship a pinned ref that has not
  served a full browse test.
- `lib/domain/app_meta.dart`: `kHostVersion` must equal the pubspec
  X.Y.Z in the same commit (it drives the minHost gate and the library
  banner; a unit test enforces the sync).
- Release builds without `key.properties` fail closed; CI sets
  `CUBBIFILE_ALLOW_DEBUG_SIGNING=1` for its debug-signed verification
  artifacts only. Never set it for a signed release.
- `CHANGELOG.md`: move the `[Unreleased]` entries under a new
  `[X.Y.Z] - <date>` heading; open a fresh `[Unreleased]` stub.
- `README.md` status line if the released version reference changes.

## 2. Pre-release sweep (must be green at the tag commit)

```sh
flutter analyze
flutter test
# spec trio (from the CubbiFile repo root):
bash $HOME/.agents/skills/the-artifact-method/scripts/verify-spec-outputs.sh spec
# secret audit: confirm signing material is untracked/ignored
git ls-files | grep -iE 'key\.properties|\.jks$|\.keystore$|passwords'   # expect nothing
git check-ignore android/key.properties                                  # expect it listed
```

## 3. Build from the tagged commit

```sh
git tag -a vX.Y.Z -m "CubbiFile X.Y.Z"   # annotated, at the release commit
GRADLE_OPTS="-Xmx1536m" flutter build apk --release
GRADLE_OPTS="-Xmx1536m" flutter build appbundle --release
GRADLE_OPTS="-Xmx1536m" flutter build apk --release --split-per-abi   # optional arm64 asset
cd android && ./gradlew --stop; pkill -f '[G]radleDaemon'; pkill -f '[K]otlinCompileDaemon'; cd ..
ps aux | grep -iE '[g]radle|[k]otlin'   # expect no daemons left
```

Toolchain pins (match CI): Flutter 3.41.7, JDK 17, platform
android-36, build-tools 36.1.0, NDK 28.2.13676358.

## 4. Verify signatures

```sh
$SDK/build-tools/36.1.0/apksigner verify --print-certs \
  build/app/outputs/flutter-apk/app-release.apk
# Certificate SHA-256 must equal the CubbiFile release fingerprint recorded
# at the signing ceremony (2026-12-19; keystore at ~/.cubbifile-signing,
# backup at ~/Desktop/CubbiFile-Signing-Backup):
# 3cd90a973e5e6a1bbecc2b0e2cb2bef5b9e8d22e298f6d40606d3eeda4ecc3cc
unzip -l build/app/outputs/bundle/release/app-release.aab | grep META-INF
```

If the fingerprint differs, stop: the wrong keystore is being used.

## 5. Stage assets, checksum, publish

```sh
mkdir -p /tmp/opencode/cubbifile-release-vX.Y.Z
cp build/app/outputs/flutter-apk/app-release.apk /tmp/opencode/cubbifile-release-vX.Y.Z/cubbifile-vX.Y.Z.apk
cp build/app/outputs/bundle/release/app-release.aab /tmp/opencode/cubbifile-release-vX.Y.Z/cubbifile-vX.Y.Z.aab
# optional: cp build/app/outputs/flutter-apk/app-arm64-v8a-release.apk .../cubbifile-vX.Y.Z-arm64.apk
(cd /tmp/opencode/cubbifile-release-vX.Y.Z && sha256sum cubbifile-vX.Y.Z* > SHA256SUMS.txt)
git push origin main && git push origin vX.Y.Z
# write release-notes.md for each release first
gh release create vX.Y.Z -R jjjardev/CubbiFile \
  --title "CubbiFile X.Y.Z" --notes-file release-notes.md \
  /tmp/opencode/cubbifile-release-vX.Y.Z/*
```

Release notes shape: what changed, install instructions (APK sideload /
AAB for Play), SHA-256 checksums, signing fingerprint, and honest
limits (e.g. Play/trademark gates still pending).

## 6. Post-release verification

```sh
gh release view vX.Y.Z -R jjjardev/CubbiFile --json assets --jq '.assets[].name'
gh run list -R jjjardev/CubbiFile --limit 3    # CI green on main + tag
```

Install the published APK on the test device (`adb install -r`) and
smoke-test before announcing. Signing keystore + passwords live outside
the repo (`~/.cubbifile-signing/cubbifile-release.jks`,
`passwords.txt`, plus the offline backup at `~/Desktop/CubbiFile-Signing-Backup/`); never commit them or add them to CI
without a protected-environment decision.
