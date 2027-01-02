# notenwart apps

The **desktop and mobile app** of [notenwart](https://github.com/notenwart/notenwart), the self-hosted sheet music library:
one's own parts, to play from, also without a connection. Built with Flutter, under the **MIT** licence.
A [falkOSS](https://falkoss.org) project.

> **Status: preview.** Every [release](https://github.com/notenwart/apps/releases) has packages for macOS, Windows, Linux and
> Android. They are **not signed by a developer account**: [Installing it](#installing-it) says what that means. For iPhone and
> iPad there is nothing to install yet, as they take signed apps only. Tried on macOS, in the simulators of iPhone and iPad and
> in an emulator of Android 16. **OPEN:** Linux, Windows and real phones and tablets have not been tried.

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

## On this computer

**Not in a release yet:** it comes with notenwart 0.3, the first with programs for the apps to bring along.

On macOS, Windows and Linux the first start asks where the music is to be: **at a server**, as before, or **on this computer**,
for one person alone, without a server, an account or a connection.

- **What the app does for it:** the program notenwart comes in the app's package. The app starts it, and ends it when the app ends,
  however that happens. Nothing runs without the app, and nothing is fetched.
- **Adding and managing music** happens in the browser: *Add and manage music* opens this computer's notenwart there, signed in. It
  works while the app is open.
- **Where it is:** in a folder that *Account and settings* names, encrypted. The key is in the system's key store: a copy of the
  folder alone is of no use, and without the key nobody can open it. The app never deletes the library, and makes no new key for one
  that is there.
- **Backup:** *Export library* in the browser, under *Settings*. The file is not encrypted. A new library on this or another computer,
  or one on a server, can read it in. If the key is gone, the app offers to begin a new library and puts the old one beside it.
- **Updates** come with the app: its package has the notenwart that belongs to it.
- Nobody else can reach it: it answers on the computer itself only, at port 8049, and only to whom the app gives a session.

| Key | What it does |
|---|---|
| → ↓ Page Down, Space, Enter | the next page |
| ← ↑ Page Up, Backspace | the page before |
| Home, End | the first and the last page |
| `+` `-` `0` | larger, smaller, the whole page |
| `F` (macOS) | full screen |
| Esc | leaves full screen, then the part |

On Linux and Windows the app has no full screen of its own yet and does not keep the screen on (**OPEN**).

## Installing it

The packages of a [release](https://github.com/notenwart/apps/releases), `<version>` being its number. `SHA256SUMS` beside them
has the sum of each: `shasum -a 256 <package>` on a Mac, `sha256sum` on Linux, `certutil -hashfile <package> SHA256` on Windows.

| For | Package | How to open it |
|---|---|---|
| macOS 27 or later, Apple silicon | `…-macos.zip` | Unpack the zip, move notenwart to *Applications* and open it. macOS refuses; then go to *System Settings → Privacy & Security* and choose *Open Anyway*. |
| Windows 11 or later, x64 | `…-windows.zip` | Unpack the whole zip and start `notenwart.exe` in it. Windows warns of an unknown publisher: choose *More info*, then *Run anyway*. |
| Debian 13, Ubuntu 24.04 or newer, x64 or ARM64 | `…-linux-x64.tar.gz`, `…-linux-arm64.tar.gz` | Unpack the archive and start `notenwart` in it. It needs GTK 3 and a key store such as GNOME Keyring or KWallet, where the login is kept. |
| Android 13 or later, ARM64 | `…-android.apk` | Open the APK and allow your browser to install apps when Android asks. |

For iPhone and iPad there is no download yet; they install only apps signed by a registered developer. Until then, open your
notenwart server in Safari, tap *Share* and *Add to Home Screen*.

On macOS, Windows and Linux a newer version replaces the older one; what is kept on the device lies elsewhere and is not touched.
**OPEN:** not tried yet. macOS may ask whether the new version may use the login in the key store.

**On Android an update means removing the app first.** Until there is a key for releases, each one is signed with a key that is
thrown away, and Android does not install one over the other. **With the app go the parts kept on the device**: afterwards you
sign in and choose again which ensembles to keep. On the server nothing changes.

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
- The app connects to your server and to nothing else; for a library on this computer, to the program that came with it, on this
  computer. No telemetry.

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
| `lib/local/` | a program beside the app: found, started and ended |
| [program.json](program.json), [scripts/program.sh](scripts/program.sh) | which notenwart comes with the app, and how it gets into the package |
| `lib/pages/` | the pages, built from `kernoid_ui` |
| `lib/l10n/` | the texts (`notenwart_*.arb`) and what is generated from them |
| `integration_test/`, [tool/try.dart](tool/try.dart) | the whole app against a notenwart that runs |

An app built like this has no notenwart in it, and does not offer *On this computer*: nor do the apps for phones, nor would one for
Apple's App Store. To work on that part, name a program on Linux and Windows, `--dart-define=NOTENWART_PROGRAM=<path>`, and put one
into the app that is built on a Mac, whose App Sandbox starts no other: `scripts/program.sh try <path> <app>`. That can be a
notenwart, or the stand-in the tests use, which says the same and has one piece
(`dart compile exe test/fake_notenwart.dart -o build/notenwart`).

The design system, the shared texts, the key store and the drawing of PDFs (hayro) come from
[kernoid](https://github.com/kernoid/kernoid)'s app kit, under MIT.

## Versions

The apps share notenwart's version numbers: apps 0.3.x belong to notenwart 0.3.x and also work with servers
that have 0.2.x. What changed is in [CHANGELOG.md](CHANGELOG.md). **OPEN:** a developer account for macOS and iOS, a key for
Android and a certificate for Windows.

## Contributing

`dart format`, `flutter analyze` and `flutter test` must pass; [CLAUDE.md](CLAUDE.md) has the rules and the checks. Every
commit is signed off under the [Developer Certificate of Origin](https://developercertificate.org) (`git commit -s`); there
is no CLA. The app is MIT and notenwart is AGPL: no code comes from there into here.

## Licence

[MIT](LICENSE), with an SPDX header in every source file ([REUSE](https://reuse.software)). In the packages for macOS, Windows and
Linux, notenwart lies beside the app as a program of its own, under the **AGPL-3.0-or-later**: with its licence, those of what is in
it, and the address of the source of that very version (`SOURCE.txt`); the app shows them under *Account and settings*. The two share
no code and talk over the open API. The logo and the app icons are
made from [notenwart/brand](https://github.com/notenwart/brand) under [CC BY-ND 4.0](LICENSES/CC-BY-ND-4.0.txt); the brand
(name, logo, marks) itself is not covered by any licence.

© 2026 falkOSS – Falcon Lake Open Source Software gUG (haftungsbeschränkt) i. G. and the notenwart contributors
