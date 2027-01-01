# notenwart apps

The **desktop and mobile app** of [notenwart](https://github.com/notenwart/notenwart), the self-hosted sheet music library:
one's own parts, to play from, also without a connection. Built with Flutter, under the **MIT** licence.
A [falkOSS](https://falkoss.org) project.

> **Status:** 0.2.1, the first version, for notenwart 0.2. It was tried against a notenwart 0.2.1 on macOS, in the
> simulators of iPhone and iPad and in an emulator of Android 16. **OPEN:** Linux, Windows and real phones and tablets have not
> been tried.

## What it does

- **Your music:** the ensembles, programmes and parts your server shows you, with a search. Nobody sees more in the app
  than the server gives them.
- **Playing:** whole pages, one or two at a time. They turn by tapping at the side, by swiping, and with keys; foot pedals
  that act as a keyboard send the same keys (**OPEN:** not tried with a pedal). After the last page comes the next piece of
  the programme.
- **What is written on a part:** your own markings and those of whoever leads the ensemble, which can be hidden.
- **Without a connection:** choose an ensemble, and its parts stay on the device with what is written on them, as current as
  the last connection.
- English, German and Polish; light and dark.

It does not manage or upload music, and does not write on parts. For those there is notenwart's web app.

| Key | What it does |
|---|---|
| → ↓ Page Down, Space, Enter | the next page |
| ← ↑ Page Up, Backspace | the page before |
| Home, End | the first and the last page |
| `+` `-` `0` | larger, smaller, the whole page |
| `F` (macOS) | full screen |
| Esc | leaves full screen, then the part |

On Linux and Windows the app has no full screen of its own yet and does not keep the screen on (**OPEN**).

## Signing in

The app asks for the address of your server – HTTPS only; plain HTTP is accepted for this device alone (`localhost`) – and
for your address and password, then for a code of an authenticator app or a recovery code if your account needs one.

Accounts that have only a passkey, or that sign in through their organisation, **cannot use the app yet**. It says so
instead of failing.

## What is on your device

- **The login** is in the system's key store and nowhere else. The password is not kept.
- **The parts you keep**, what is written on them, and the list of what you play, are encrypted in the app's own folder
  (XChaCha20-Poly1305, by [kernoid](https://kernoid.dev)); the key is in the key store with the login. That holds for a
  part you only look at, too: it is never a readable file. Only which ensembles you chose is readable, as numbers. The
  device holds the parts of one account at a time.
- It protects copies of the files – a backup, a disk that is passed on –, not against somebody who uses your unlocked
  device.
- **They go** when you sign out, when another account signs in, when the session ends (after 30 days at most), and when the
  server says that a part is no longer yours. Without a connection the app cannot know the last; it happens at the next one.
- The app connects to your server and to nothing else. No telemetry.

## Building it

With [Flutter](https://docs.flutter.dev/get-started/install) 3.50 and [rustup](https://rustup.rs): the native library, with
kernoid's in it, is compiled with the app.

```sh
flutter pub get
scripts/rust-toolchain.sh     # the Rust that rust/rust-toolchain.toml names
flutter run -d macos          # or linux, windows, a phone
```

It needs macOS 27, iOS 27, Android 13, or a Linux with GTK 3.

| Path | What |
|---|---|
| [api/openapi.json](api/openapi.json) | the description of notenwart's API, as notenwart publishes it (MIT) |
| [tool/generate.dart](tool/generate.dart) | makes `lib/api/api.g.dart` from it |
| `lib/api/` | the API: addresses, sessions, HTTP |
| `lib/app/` | who is signed in, what is kept, how a PDF is drawn |
| [rust/](rust/), [rust_builder/](rust_builder/) | the native library: kernoid's bridge, and what seals and opens the files |
| `lib/pages/` | the pages, built from `kernoid_ui` |
| `lib/l10n/` | the texts (`notenwart_*.arb`) and what is generated from them |
| `integration_test/`, [tool/try.dart](tool/try.dart) | the whole app against a notenwart that runs |

The design system, the shared texts, the key store and the drawing of PDFs (hayro) come from
[kernoid](https://github.com/kernoid/kernoid)'s app kit, under MIT.

## Versions

The apps share notenwart's version numbers: apps 0.2.x belong to notenwart 0.2.x. What changed is in
[CHANGELOG.md](CHANGELOG.md). **OPEN:** the packages are not signed by a publisher, and there are none for phones and tablets.

## Contributing

`dart format`, `flutter analyze` and `flutter test` must pass; [CLAUDE.md](CLAUDE.md) has the rules and the checks. Every
commit is signed off under the [Developer Certificate of Origin](https://developercertificate.org) (`git commit -s`); there
is no CLA. The app is MIT and notenwart is AGPL: no code comes from there into here.

## Licence

[MIT](LICENSE), with an SPDX header in every source file ([REUSE](https://reuse.software)). The logo and the app icons are
made from [notenwart/brand](https://github.com/notenwart/brand) under [CC BY-ND 4.0](LICENSES/CC-BY-ND-4.0.txt); the brand
(name, logo, marks) itself is not covered by any licence.

© 2026 falkOSS – Falcon Lake Open Source Software gUG (haftungsbeschränkt) i. G. and the notenwart contributors
