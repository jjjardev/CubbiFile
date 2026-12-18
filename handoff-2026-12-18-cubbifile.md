# Handoff: CubbiFile rebrand, hardening and device test (2026-12-19)

Project: `/home/jjjarder/Desktop/PROJECTS/JJJARDEV/CubbiFile`
Fresh git repo (no remote yet). Local commits on `main`, nothing pushed:

| Commit | What |
|---|---|
| `90b1245` | Full-wipeout rebrand Monofile -> CubbiFile in a new repository |
| `f08756f` | Round-1 audit fixes |
| `4da1bba` | Round-2 audit fixes |
| `6865568` | Round-3 audit fixes |
| `ddca2b4` | Dialog controllers/notifiers owned until route exit animation (`DialogOwner`) |
| `7b9e3ad` | Hardening: intake queue, ref-counted quiesce, journals, crypto AAD, move format v2 |
| `d84e60e` | Trust scan only inspects the SQL argument; runner reload deferred until unquiesced |
| `a0aff99` | Test for quiesce refcount + deferred code reload |
| `f587c0a` | Version/offline line moved from library header to Settings > About |
| `9f52b2c` | Legacy Monofile app-export intake conversion (D115) |

Current checks: `flutter analyze` clean, `flutter test` 166 passing,
`flutter build apk --debug` builds. Version line restarted at `1.0.0+1`
(`kHostVersion = '1.0.0'`). Spec: `spec/spec.md` revision 27, D113 records
the rebrand, D114 the hardening/drift alignment, D115 the Monofile export intake converter.

## Fixed in this session

- **Paste-intake crash** (`_dependents.isEmpty` / `LateInitializationError`):
  root cause was `TextEditingController.dispose()` right after `showDialog`
  returns while the dialog is still animating out (`A TextEditingController
  was used after being disposed`). `lib/dialog_owner.dart` now owns dialog
  controllers until route removal; fixed paste, backup password/unlock, tags,
  rename, duplicate, Convert, New, Improve, design-theme, custom-prompt and
  console-fix dialogs.
- Trust scan false positive: `_hasBuiltSql` used a 200-char window after
  `db.query(` and flagged safe parameterized apps with nearby string
  concatenation; it now scans only the first argument expression.
- Native intake: launch intent no longer replayed on activity recreation;
  file reads moved off main thread; ordered bounded pending queue;
  `SEND_MULTIPLE` enqueues every stream; open-app extras only accepted on an
  internal `OPEN_APP` action with canonical UUID shape.
- Storage/runtime: ref-counted quiesce with runner listeners that roll back
  open Python transactions; mounted runners reload code when it changes, only
  after the quiesce barrier lifts; move-replace journaled with snapshot
  rollback on failure; rollback journal records snapshot metadata; move format
  v2 authenticates `plainSize`/`chunkSize` in chunk AAD and derives move keys
  off the UI isolate; backup AAD binds `appName` and `createdAt`.
- Upgrade dry-run now computes and logs a schema diff between snapshot and
  migrated copy.
- Library header version/offline line removed; shown in Settings > About as
  `CubbiFile 1.0.0 · works fully offline`.
- Legacy Monofile app exports now import (D115): old `Monofile-Builder`,
  `monofile-manifest`, `monofile:data` block and `monofile.db`/Python module
  references are normalized to CubbiFile on intake. Hinigaran Daily Weather
  v1.0.4 was exported with data from the untouched Monofile app, shared to
  CubbiFile, and installed with manifest, schema, saved snapshot data,
  network declaration and live refresh working.

## Device state (TECNO KL6, adb serial `13283374B9002890`)

- CubbiFile debug APK built from `9f52b2c` is installed as
  `com.jjjardev.cubbifile`, side by side with the old `com.jjjardev.monofile`
  install. **Never uninstall, clear data, or clean up the old app.**
- App currently has test data from the device pass: Py Counter (Python app,
  saved count 3), Upgrade Test v1.1 (HTML, saved count 2), plus custom prompt
  and settings changes from testing. Old Monofile data untouched.
- Device-verified in this session with numbered `uitap.py` screenshots and
  receipts in `/tmp/opencode/cubbifile-device-test/` (15-85):
  - Paste dialog opens, typing and Check this app reaches confirm sheet
    without crashing (note: `adb shell input text` through the harness
    truncated text at markup; full apps were delivered via share intents).
  - Share intake single and two queued sequential intents (Queue 1 then Queue 2
    confirm dialogs in order).
  - HTML app install, run, DB write/persist across reopen (Test Counter 0 -> 1).
  - Tags dialog, Rename dialog, Duplicate dialog, Improve dialog, Version
    history screen, encrypted backup password dialog and share sheet all work.
  - Encrypted backup restore: wrong password retry message, correct password
    unlock, identity dialog Install as copy, restored app runs with data 1.
  - Upgrade while runner is mounted: schema v1 -> v2 migration, plain-language
    summary, auto reload to v1.1 with data preserved (value 2) and no
    "App is updating" error. Rollback returns to v1.0 with data preserved.
  - Python app: host page loads manifest usage, Run --help exit 0, Run prints
    count=1, 2 and count=3 after reopen (bridge DB persistence works).
  - Settings: Design theme dialog, custom prompt create, Create move file
    password dialog -> move file share sheet (`cubbifile-move-...cubbifilelib`).
  - Library: tag chip filter, list/grid toggle, staged delete + Undo survives
    past the 16s purge window.
  - Trust scan: safe parameterized app confirm sheet has no built-SQL warning.
  - Library no longer shows the version/offline line; Settings > About shows
    `CubbiFile 1.0.0 · works fully offline`.
  - Monofile -> CubbiFile transfer: picked Hinigaran Daily Weather from old
    Monofile, exported with data, shared to CubbiFile; converted confirm sheet
    showed v1.0.4 + includes saved data + api.open-meteo.com; restored app ran
    from saved snapshot and Refresh report fetched live weather (shots 86-93).
- Evidence dir was wiped once by a server restart during the session, so
  receipts start at 15; host checks/tests are the receipts for earlier work.

## Open loops / not yet device-tested

- Move-file receive/apply on device (only create was device-tested; v2 format
  encrypt/decrypt/apply is covered by host tests; receive uses file picker).
- Hybrid (HTML + Python) app run on device.
- Share as file/content URI via system share sheet and `SEND_MULTIPLE`
  multi-file intake on device.
- Notifications permission path, pinned shortcut / open-app intent path, and
  move-replace failure rollback on device (host/code verified).
- Gallery/screenshot recapture for README still human-owned.

## Human gates (not done, do not do without the owner)

- GitHub repo creation and push (no remote exists).
- Signing: new app identity needs its own keystore ceremony; `RELEASE.md`
  still shows the old certificate fingerprint. Never touch signing material.
- CubbiFile trademark/domain clearance (OQ-3) before any public launch.
- New icon/splash art and screenshot recapture (current art and README
  screenshots inherited from old brand).
- External `monofile-apps` -> `cubbifile-apps` GitHub rename (code already
  points at the new name).

## How to resume

1. `cd /home/jjjarder/Desktop/PROJECTS/JJJARDEV/CubbiFile`
2. `flutter analyze && flutter test` (must stay green).
3. Load TAM target-bridge reference before device work; drive with
   `python3 $HOME/.agents/skills/the-artifact-method/scripts/uitap.py`.
4. Work remaining open loops above; commit locally, never push without being asked.

## Release v1.0.0 (2026-12-19)

- Public repository: https://github.com/jjjardev/CubbiFile (main + annotated tag v1.0.0).
- Release: https://github.com/jjjardev/CubbiFile/releases/tag/v1.0.0 with
  cubbifile-v1.0.0.apk (universal, 69.9 MB), cubbifile-v1.0.0-arm64.apk
  (29.3 MB), cubbifile-v1.0.0.aab (58.8 MB), SHA256SUMS.txt.
- Signing: new CubbiFile release identity generated 2026-12-19 at
  ~/.cubbifile-signing/cubbifile-release.jks + passwords.txt (mode 600),
  backup at ~/Desktop/CubbiFile-Signing-Backup/. Certificate SHA-256:
  3cd90a973e5e6a1bbecc2b0e2cb2bef5b9e8d22e298f6d40606d3eeda4ecc3cc.
  Old Monofile signing material was untouched. android/key.properties is
  gitignored.
- Spec: revision 28, FROZEN, verify-spec-outputs PASS; D116 records
  errata + Oracle freeze waivers for D96/OQ-3 on the v1.0.0 GitHub
  sideload release (Play production gates still stand).
- Icon/logo/splash: kept identical to Monofile per owner direction.
- External repo jjjardev/monofile-apps renamed to jjjardev/cubbifile-apps.
- Old jjjardev/Monofile repo: README archived/superseded notice added
  (commit a74be47), description updated, archived on GitHub.
- Android test phone was switched to the published signed release arm64
  APK on 2026-12-19: debug install uninstalled first (signature differs),
  then cubbifile-v1.0.0-arm64.apk installed (versionName 1.0.0,
  versionCode 2001 split offset) and launch smoke-tested through the
  onboarding welcome screen. The debug test library was reset by the
  install; the old Monofile install and its data remain untouched.
- Post-release docs/spec sync: D117, spec revision 29 FROZEN; privacy
  placeholders filled; store listing updated; README open loops synced.
