<p align="center">
  <img src="assets/icon.png" alt="CubbiFile app icon" width="128">
</p>

<h1 align="center">CubbiFile</h1>

<p align="center">
  <strong>Single-file apps, written with help from an AI tool, running on your Android phone.</strong>
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-Apache_2.0-blue.svg" alt="License: Apache-2.0"></a>
  <img src="https://img.shields.io/badge/Flutter-3.41%2B-02569B?logo=flutter&logoColor=white" alt="Flutter 3.41+">
  <img src="https://img.shields.io/badge/Android-API_26%2B-green?logo=android&logoColor=white" alt="Android API 26+">
  <img src="https://img.shields.io/badge/Pyodide-314.0.8-3776AB?logo=python&logoColor=white" alt="Pyodide 314.0.8">
</p>

CubbiFile is an Android app (Flutter) that runs single-file apps
(`.html`, `.py` (standard library only), or hybrid files mixing both)
on the phone, each with its own private SQLite database. Apps run
offline unless they use network hosts you approve. An AI writes the
app, you share or paste the file into CubbiFile, and it runs. A
built-in prompt kit (**CubbiFile Builder**) gives an external AI the
format and rules to follow. Upgrades are snapshot-safe: the database
is snapshotted, migrations are dry-run on a copy, and one-tap
rollback is available. No account, no telemetry, and no CubbiFile
servers. CubbiFile uploads nothing by itself: an app you install can
contact the network hosts you approve, and the optional AI agent sends
your file to the provider you choose, only when you tap send.

## Screenshots

<table>
  <tr>
    <td><img src="docs/screenshots/library.png" alt="CubbiFile library with installed apps" width="260"></td>
    <td><img src="docs/screenshots/running-weather.png" alt="An app running in CubbiFile with saved data and live weather" width="260"></td>
    <td><img src="docs/screenshots/builder.png" alt="CubbiFile Builder prompt kit" width="260"></td>
  </tr>
  <tr>
    <td align="center">Library</td>
    <td align="center">Running an app</td>
    <td align="center">CubbiFile Builder prompts</td>
  </tr>
</table>

## Features

- **One file, one app**: HTML in a per-app WebView sandbox,
  Python (Pyodide, stdlib only) in a worker, hybrid HTML+Python in one file.
- **Private SQLite per app** with a permissioned bridge (statement-allowlisted
  SQL with bound parameters; the confirm sheet warns about string-built SQL),
  migrations, snapshots, and rollback.
- **CubbiFile Builder prompt kit**: one copy-paste prompt per variant
  (New HTML, New Python, Hybrid, Improve this app, Convert a file) with
  a user-description slot at the end; AI output can be pasted whole.
  CubbiFile removes CHECK lines, the lines that mark where the file starts
  and ends, and surrounding prose automatically.
- **Convert a file**: paste an existing HTML/Python/hybrid app and the
  Convert prompt rewrites it in CubbiFile format: header + manifest,
  storage moved to the private bridge database, network hosts declared,
  remote assets inlined, Python kept stdlib-only.
- **Python host fetch**: `cubbifile.net.post/sleep` for Python tools,
  enforced host-side against the approved-host allowlist (no sockets
  inside Python).
- **Python CLI tools**: one-shot runs with argv + pre-supplied stdin,
  captured stdout/stderr, exit-code banner, output save-as-file.
- **Python UI helpers**: `cubbifile.ui.text_input/button/slider/table/chart`,
  `cubbifile.db`, `cubbifile.kv`, transactions and `executemany`.
- **Console with copy-for-AI**: selectable logs; copy file+prompt+log
  (fresh AI chat) or prompt+log (same AI chat) for debugging with any AI.
- **Full screen mode**, captured library thumbnails, notifications,
  system share-sheet/uri intake, export with or without embedded data.
- **Previous-build exports**: app files exported from the old Monofile
  build are converted on import (manifest, schema, network declarations,
  embedded saved data and bridge calls), so existing apps can be brought
  into CubbiFile; old libraries, keys and backups still do not migrate.

## First use

A new install opens on an empty library with two paths in:

1. **Try an example app**: example apps live in the
   [CubbiFile Apps collection](https://github.com/jjjardev/cubbifile-apps):
   download a file there (Isekai Indexer, an offline anime catalogue,
   is there too), then open it here or share it into CubbiFile.
   Installation uses the same confirm sheet as any shared file.
   Nothing auto-installs, and CubbiFile ships no bundled apps.
2. **Build your own**: copy a CubbiFile Builder prompt, replace the
   idea slot at its end, paste the AI's file back (or Convert an
   existing file you already have).

## How it works

```text
AI-generated file (.html / .py / hybrid)
        │  share · paste · pick file
        ▼
Confirm sheet ── source, hash, permissions, network hosts
        │
        ├── HTML ──► per-app WebView sandbox (unique origin, strict CSP)
        ├── Python ─► Pyodide worker (stdlib only, no sockets/files)
        └── Hybrid ─► page ⇄ worker via cubbifile.py.call / js.call
                          │
                          ▼  bridge (token-checked, statement-allowlisted)
                private SQLite per app ── snapshots · migrations · rollback
```

- Network is **deny by default**: apps declare hosts in their manifest,
  you approve them on the confirm sheet, and the host enforces the list.
- Upgrades are designed to keep your data: plain-language summary, then
  snapshot → dry-run migrations on a copy → integrity checks → apply, with
  one-tap rollback.
- The design stays inside Google Play's interpreter exception: no
  downloaded native/dex code, bundled hash-verified runtime, indirect
  bridge-only API access. See
  [`archive/PLAY_POLICY_REVIEW.md`](archive/PLAY_POLICY_REVIEW.md).

## Build

Requires Flutter 3.41.7, JDK 17, and the Android SDK (platform
android-36, build-tools 36.1.0, NDK 28.2.13676358; licenses accepted).

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
flutter build appbundle        # signed release when android/key.properties exists
```

On small-memory hosts cap Gradle: set
`org.gradle.jvmargs=-Xmx1536m` in `android/gradle.properties`.

Release signing reads `android/key.properties` (gitignored, never commit
it): `storePassword`, `keyPassword`, `keyAlias`, `storeFile`.

## Layout

- `spec/spec.md`: normative specification (status line inside the file)
- `spec/decisions.md`: append-only decision log (D1…)
- `lib/`: Flutter app (library, sandboxed runner, bridge, prompt kit)
- `assets/pyodide/`: pinned Pyodide 314.0.8 minimal core (MPL-2.0,
  hashes in `SHA256SUMS.txt`)
- Example apps (incl. Isekai Indexer) live in the separate
  [cubbifile-apps](https://github.com/jjjardev/cubbifile-apps)
  collection; the empty library points there
- `docs/screenshots/`: README screenshots (fresh CubbiFile device
  captures; the earlier Monofile-brand captures are in `archive/screenshots/`)
- `examples/anime-organizer.html`: worked example app
- `archive/`: pre-rebrand documents (acceptance record, policy review,
  research, changelog, handoffs), kept as history and not part of the
  live product

## Status

Verified on a real device (TECNO KL6, Android 14) on the CubbiFile 1.0.0
identity: HTML, Python and hybrid apps run with private databases; upgrades
and rollback keep saved data; encrypted backup export/restore round-trips;
and twelve real apps (including Hinigaran Daily Weather, smoltome, Focus
Board and Isekai Index) were transferred from the previous Monofile build
and launched with their saved data. The pre-rebrand acceptance record is in
`archive/VERIFICATION.md`. This repository starts the CubbiFile 1.0.0 line;
tagged releases v1.0.0 and v1.0.1 are on GitHub (signed sideload APK,
arm64 APK, and AAB for each); v1.0.1 is a post-release hardening patch
verified by static analysis, 190 automated tests and signed release
artifacts, without a new device pass (Oracle release request,
2026-12-26),
and the published signed arm64 release APK has been installed and launch
smoke-tested on the TECNO KL6 (functional flows were tested on the debug
build before the release-key switch). Example apps live in the separate CubbiFile Apps collection
(jjjardev/cubbifile-apps). Nothing is bundled in the APK (D92). Not yet
on Google Play: name clearance (OQ-3), the Data safety form and public
privacy policy, Play policy review, closed testing, and the one-time Pro
billing (D88) are the remaining launch gates.

Agent note (D108 with D110/D111/D112/D114): the New dialogs (HTML, Python,
Hybrid), Improve (also Optimize and Restyle), Convert for HTML files,
and console Fix for HTML apps offer an optional AI route beside the
copy-prompt default; custom prompts stay copy-only. You
bring your own provider key (DeepSeek preset: deepseek-flash,
thinking configurable with defaults on/high; API docs checked
2026-12-15); saved keys persist only as Android Keystore encrypted
ciphertext in private storage in this build (prototype path pending
its production security review; Remember opt-out, Forget), sent only
to the provider you choose,
and shown to you in a payload preview before every send. The host
verifies and dry-runs each candidate, and agent installs and
updates start with no permissions or network granted. Live runs
on the TECNO KL6 created Bacolod Daily Weather v1.0.0 and Habits,
and an agent Improve updated Habits to v1.0.1 with data preserved
(same-day receipts in `archive/VERIFICATION.md`). Production Play use stays
gated on the Play policy re-run, the Data safety update,
CubbiFile trademark clearance, and a measured baseline, so no
measured advantage over the copy-paste flow is claimed yet.

## Open loops

- Device-pass open loops (2026-12-19): move-file receive/apply,
  multi-file `ACTION_SEND_MULTIPLE` intake, notification prompts and
  pinned-shortcut open intents were not device-tested.
- AC-2 (20-tester beta, ≥80% first-try): not yet run; no `n` to report.
  (PT-1 receipt recorded 2026-12-14: 5 cold runs, tap-to-interactive
  median 516 ms, max 702 ms. AC-8 device loop recorded: export with
  data, share back into CubbiFile, install-as-copy restores the
  embedded database. S8-12/S8-13 device probes executed: bridge
  handler reaches own-origin subframes but stays token-gated (remote
  frames CSP-blocked); worker fetch/XHR/WebSocket stubs verified,
  `js` module still importable (residual under D96).)
- PT-2 fresh-process Python cold start is ~9.5s first-load (WASM
  compile dominates; asset load+hash now off-isolate and stamped;
  steady-state reused-worker definition per D86).
- Sandbox equivalence restatement (D96): normative text still names
  plugin mechanisms the pinned plugin does not expose; waived for the
  v1.0.0 GitHub sideload release (D116), open for a future Play production
  freeze (see spec/open-questions.md).
- Trademark clearance (OQ-3/D52): blocks Google Play production launch
  under the CubbiFile name, not closed testing (D68) and waived for the
  v1.0.0 GitHub sideload release (D116).
- Performance metering for this swarm round: not metered (token/time
  spend of the audit itself is likewise unrecorded).
- Coherence/bug-free refactor (2026-12-26): four parallel read-only
  audits filed 49 findings; verified fixes cover SQL lexer `\v` bypass,
  relay-session host validation for `py.*`, Python transaction quiesce,
  DNS-pinned WebView loads, redirect credential stripping, console URL
  redaction, BYOK stalled-body timeout, Improve row-content verification,
  Convert prompt SQL/header consistency, journal approval/hash restore,
  denied-capability re-ask, snapshot prune-on-failure order, backup
  `tagBytes` AAD, and UI dialog/navigation coherence. A five-agent
  independent verification sweep then caught and fixed four follow-ups:
  hybrid runtime passed as raw JS to `UserScript.source`, `wss://` query
  tokens in console logs, v1.0.0 `.bak` legacy-AAD compatibility, and
  two under-asserting tests. Verification: `flutter analyze` 0 issues,
  `flutter test` 190/190 passed, `flutter build apk --debug` succeeded.
  No Android device was attached
  (`adb devices` empty), so no `uitap.py` receipts were captured this
  round.
- Deferred from the refactor (no scope growth without an Oracle
  amendment): host-rendered `cubbifile.ui.*` dialogs (D94/D96
  equivalence pending acceptance), Pyodide `js`-module reachability
  (D86/D96 residual S8-13), advisory community git-blob SHA when the
  listing omits `sha`, automatic `maxTokens` raise on >48k prompts
  (D111), unused prompt constants and `buildAgentImproveCandidate`
  helper, and design-token literal drift (D93).

## License

Apache-2.0 (see [`LICENSE`](LICENSE)). Third-party notices in
[`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).

---

Developed by Jessie James Jarder (jjjardev).
