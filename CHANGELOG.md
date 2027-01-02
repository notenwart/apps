# Changelog

## [Unreleased]

- **On this computer:** on macOS, Windows and Linux the music can be on the computer itself, for one person, without a server and an
  account. The first start asks. The app fetches notenwart, checks it, starts and ends it; music is added and managed in the browser.
  If the library's key is gone, a new one can be begun and an export read into it; the old one is put beside, not deleted.
  **OPEN:** it is offered only once notenwart has a release with programs, which the app then names.
- If the system's key store asks something while the app starts, the app says that it waits for that.
- **macOS:** the app runs without Apple's App Sandbox, which would not let it start notenwart. Its folder is another one because of
  that: after the update the ensembles to keep on the device have to be chosen again.

## [0.2.2] – 2027-01-02

The first version with packages to download: for macOS, Windows, Linux and Android. It belongs to notenwart 0.2.x and was tried
against notenwart 0.2.2. What the app does is in the
[README](https://github.com/notenwart/apps#what-it-does).

- **For everybody:** a screen reader turns the pages of a part, and the buttons no longer go away under it; each button has one
  name, and headings are read on their own. Large text, up to three times its size, fits on every page. Small text stands out
  more from its ground, and the player's buttons are larger.
- **Privacy:** a page says what the app sends where and keeps on the device, also before signing in.
- **On Android** the pages of a part are drawn; before, each said that it cannot be shown.
- The system's clock and signs can be read on Android, and on every system when the app is told to be light or dark.
- On iOS a start screen with the mark, light and dark. iOS and macOS know the app's three languages, so that one can be chosen for
  this app alone, and are told why it may ask for the local network.

## [0.2.1] – 2026-12-31

The first version, for notenwart 0.2.1 and with its number: apps 0.2.x belong to notenwart 0.2.x.

- **One's own parts:** the ensembles, programmes and parts the server shows a person, with a search.
- **Playing from them:** whole pages, one or two at a time, in full screen. They turn by tapping at the side, by swiping, and
  with keys and foot pedals; after the last page comes the next piece of the programme.
- **Markings:** one's own, and beneath them those of whoever leads the ensemble, which can be hidden. The app shows them; the
  browser writes them.
- **Without a connection:** the parts of an ensemble, with what is written on them, are kept on the device if one wants
  that, and stay as current as the last connection. They lie there encrypted, with a key in the system's key store. They
  go when somebody signs out, when the session ends, and when the server no longer shows them.
- Signing in with a password and, if the account has one, a code. Accounts with only a passkey, or that sign in through their
  organisation, cannot use the app yet; it says so.
- In English, German and Polish, light and dark.
