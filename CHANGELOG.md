# Changelog

All notable changes to CubbiFile are recorded here. Pre-rebrand history
lives in `archive/CHANGELOG.md`. Entries move out of Unreleased at tag time
(RELEASE.md).

## [Unreleased]

- Post-1.0.0 docs/spec sync (D117, spec revision 29 FROZEN): privacy
  placeholders filled, store listing status/screenshots updated, README
  open loops and handoff phone state synced; signed release arm64 APK
  installed and launch smoke-tested on the TECNO KL6.

## [1.0.0] - 2026-12-19

- First CubbiFile release in this repository: full identity rebrand
  (applicationId `com.jjjardev.cubbifile`, `cubbifile` storage and bridge
  namespaces, cubbifile manifest/export/backup/move markers) with no
  legacy compatibility from the previous app identity (D113).
- Version line restarts at 1.0.0 for the new app identity.
- Device-test fixes and hardening: dialog controller ownership until the
  route exit animation (fixes paste/backup/tags/rename prompts crashing),
  regex-safe trust scan, ref-counted quiesce with Python transaction drain,
  runner reload after upgrade only once quiesced, native intake queue with
  off-main-thread reads and no launch-intent replay, journaled move-replace
  rollback, rollback journal snapshot metadata, move format v2 header
  authentication and off-isolate KDF, backup AAD binding appName/createdAt,
  and upgrade dry-run schema diff logging.
- Previous-build exports: Monofile app exports are converted on import
  (manifest, schema, hosts, saved data and bridge namespace).
- Library version line moved to Settings > About; README screenshots
  refreshed from the CubbiFile build.
