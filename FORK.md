# KobeTools fork of MonitorControl

Upstream: https://github.com/MonitorControl/MonitorControl (branch `main`). Built from source with no auto-update. Re-check every row after each upstream sync.

Base: upstream `main` at `7cfe645` (release tag `v4.4.0` plus 4 later commits: Persian and Polish translations, a README update, and "Fix uneven fine scale brightness steps" #1898). Exception to the release-tag rule, taken when the fork was created; audited, no network, permission, dependency or build changes. Go back to release tags from the next sync.

## Fork changes

| Change | Where |
|---|---|
| Sparkle is never started (`startUpdater()` call removed); first launch writes `SUEnableAutomaticChecks = false` | MonitorControl/Support/AppDelegate.swift |
| "Check for updates…" menu item and menu-bar update icon removed | MonitorControl/Support/MenuHandler.swift |
| "Check for updates" button (About) and "Automatically check for updates" checkbox (General) hidden; the About action does nothing | MonitorControl/UI/Base.lproj/Main.storyboard, View Controllers/Preferences/AboutPrefsViewController.swift, MainPrefsViewController.swift |
| Upstream update feed (`SUFeedURL`) and signing key (`SUPublicEDKey`) removed | MonitorControl/Info.plist |
| Release source build script (local identity or ad-hoc, no hardened runtime) | scripts/build-install-local.sh |

## Audit notes (v4.4.0)

- Network: the only outbound code path was Sparkle's appcast feed. No analytics, crash reporting or telemetry SDKs. About-page buttons open the website, donation page and contributors page in the browser only when clicked.
- `MonitorControl/InternetAccessPolicy.plist` still names monitorcontrol.app; it's only a Little Snitch description file, not code.
- Swift packages: Sparkle (still linked, never started), SimplyCoreAudio, MediaKeyTap, sindresorhus/Settings.
- Build phases run `swiftformat` / `swiftlint` only if found in `/opt/homebrew/bin`; otherwise they just print a warning.

## Syncing

Sync to upstream **release tags**, not the tip of `main`. From mactools run `scripts/audit-upstream.sh monitorcontrol`, merge only after review, then check every row above.
