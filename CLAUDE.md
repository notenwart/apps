<!-- SPDX-License-Identifier: MIT -->
# CLAUDE.md – notenwart apps

Rules for working in this repository. This file is public: nothing personal goes here.

## What this is

The app of notenwart for macOS, iOS, Android, Linux and Windows: one's own parts, to play from, also without a connection.
A falkOSS project. The README has what it does and the layout.

## Practices

The rules every falkOSS project follows are in
[falkoss/starterpack, docs/practices.md](https://github.com/falkoss/starterpack/blob/main/docs/practices.md), checked by its
`bin/check-project`. What this repository does differently goes into a section "Deviations from falkOSS practices" here.

## Principles

- **Everything included**, **no telemetry**: the app connects to the server somebody named, and to nothing else.
  On desktops that can also be the notenwart that comes in the app's package, on the same computer.
- **On the open API only.** notenwart is AGPL, this is MIT: no code, types or helpers from notenwart/notenwart, not even small
  ones. `api/openapi.json` is MIT and the only thing copied; signing in follows kernoid's documentation.
- **The server decides** who sees what. The app shows what it gets and works out no rights of its own.
- **On kernoid's kit:** pages are built from `kernoid_ui` – no Material, no Cupertino. What the kit lacks is asked of kernoid,
  not copied. PDFs are drawn by hayro through `kernoid_bridge`; no PDFium.
- **Fit for app stores:** nothing under GPL, AGPL or LGPL among the dependencies, no code loaded at run time.
  notenwart itself (AGPL) lies beside the app in the packages for desktops: a program of its own, not a dependency. An app for a
  store is built without it.

## Rules

- English in code, docs and commits; commits signed off (`git commit -s`). An SPDX header in every own source file.
- No personal data in tracked files (names, paths like `/Users/…`, hostnames, keys, passwords).
- Claims need a source; unverified statements are marked **OPEN**.
- Every direct dependency from outside the falkOSS stack has its reason in `dependencies.toml`.
- Texts: `lib/l10n/notenwart_en.arb` is the source, `_de` and `_pl` have every key; then `flutter gen-l10n`.
- After copying a new `api/openapi.json`: `dart run tool/generate.dart`. Never edit `lib/api/api.g.dart`.
- The logo and icons are copies from notenwart/brand, changed in size alone (CC BY-ND 4.0).
- What users notice goes into `CHANGELOG.md` under `[Unreleased]`, in the commit that changes it.

## What is not obvious

- **Sessions, not tokens:** a program with kernoid in it takes kernoid's sessions alone, so there is a password and a code, and
  accounts with only a passkey or another provider are refused with a reason (`lib/api/sessions.dart`).
- **Files are deleted only on a certain no.** `Refused.certain` means that notenwart or kernoid said it in its own words. A 403
  or 404 of a proxy in between must not cost anybody their parts.
- **Two ways of ending:** signing out, or another account, removes everything. A session that ended removes the parts but keeps
  what was chosen, so that the same person has them back after signing in.
- **The key store before the folder:** signing out forgets the login first. If the app is stopped in between, the next start
  finds nobody signed in and throws the rest away.
- **The shelf works in turn** (`lib/app/shelf.dart`): what changes the folder waits for what changed it before, and work begun
  before a clearing writes nothing after it. Ids become names of files, so they are checked first.
- **One native library**, `rust/` (`notenwart_bridge`), on kernoid's `kernoid_bridge` as its program `notenwart`; hence
  `rust_builder/` instead of `kernoid_native`, whose Java key store it has a copy of. Its `Cargo.lock` has nothing but what
  kernoid's own has: keep it so, and the licences stay those that come with `kernoid_bridge`.
- **Nothing readable on the disk:** downloads go through a `Receiver` that seals them piece by piece (`lib/app/sealed.dart`),
  PDFs are opened in memory. Each file is bound to what it is. The format `NWS1` is pinned by `rust/tests/sealed.hex`.
- **Markings come after the parts** and have a version of their own (`marked_at`), so that a new stroke does not fetch a PDF.
  If they do not come, the music is shown all the same, and the page says so.
- **The key is part of the login**: new with each sign-in, kept if the same person signs in again before the end, gone with
  the session. If the list does not open with it, no part will: all of them go and are fetched again.
- **`_KitTexts`** (`lib/app/app.dart`): the kit has no Polish; its words are English there.
- **The kit's packages** name each other by path: `pubspec.yaml` names all of them again in `dependency_overrides`. Raise the
  tag everywhere at once, also in `rust/Cargo.toml` and `rust_builder/pubspec.yaml`.
- **`NOTENWART_TEST`** gives the integration test a login of its own in the key store. Never run the test without it: it signs
  out. `tool/try.dart` sets it.
- **Screen readers:** the gesture layer of the player is kept from them, since their tap has no place and would count as one on
  the left, which turns back. What they can do is on each sheet (`_sheet` in `lib/pages/player.dart`).
- **Large text:** what the kit keeps in one line gets more from `largeText` on (`lib/pages/bar.dart`).
- **`IconAction` and `PageBar`** (`lib/pages/bar.dart`) instead of the kit's `KIconButton` and `KTopBar`: a screen reader finds a
  button without a name beside each of the kit's. `apart` around every `KSection`, or its heading is read as part of a button.
- **Apple's privacy manifest** (`PrivacyInfo.xcprivacy`) and the page *Privacy* (`lib/pages/privacy.dart`) say what the app does:
  change them with it. **OPEN:** the link to a privacy policy, which app stores ask for in the app, too.
- **Addresses go to Dart as `i64`** (`for_dart` in `rust/src/program.rs`): Android's have their topmost bit set, and only a device or
  an emulator shows it if that goes wrong. CI starts the app on neither.
- **SQLite without `statfs`:** Apple has no reason for what SQLite asks it. `rust/.cargo/config.toml` builds SQLite without the one
  call and gives it `rust/src/apple.rs` for the other; CI looks for both in the library. Goes when kernoid does it itself.
- macOS slows down an app whose window is covered; the integration test holds `PlayingScreen.stayOn` against that.

## Checks

```sh
dart format --output=none --set-exit-if-changed lib integration_test test tool rust_builder/hook
flutter analyze && flutter test
(cd rust && cargo fmt --check && cargo clippy --all-targets && cargo test)
dart run tool/generate.dart && flutter gen-l10n && git diff --exit-code lib/api lib/l10n
reuse lint
```

Against a notenwart filled by its `scripts/rehearse.py`: `dart run tool/try.dart <address> <state.json> [device]`. It is not
part of CI; run it before a release.

## Releases

1. In one commit: the version in `pubspec.yaml`, `lib/app/version.dart`, `rust/` and `rust_builder/`, and the changelog's
   `[Unreleased]` renamed to `[X.Y.Z] – YYYY-MM-DD`. The first two places are notenwart's. `scripts/release-check.sh X.Y.Z` says what is missing.
2. Push it to main and let CI pass; then tag it `vX.Y.Z` and push the tag.
3. `.github/workflows/release.yml` builds for macOS, Windows, Linux and Android, waits once for a maintainer's approval, and makes
   the release on GitHub, with `apps.json` for the downloads on notenwart's website (`scripts/apps-json.sh`, kernoid's form).

Before the first tag the environment `release` needs a reviewer. **OPEN:** signing for macOS, Windows and Android (the APK has the
runner's throwaway debug key, so an update needs the app removed first), iOS; the release workflow has not run yet.
