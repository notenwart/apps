// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'texts.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class TextsEn extends Texts {
  TextsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'notenwart';

  @override
  String get signIn => 'Sign in';

  @override
  String get signInAgain => 'Sign in again';

  @override
  String get signInHint => 'With the address and the password of your notenwart server.';

  @override
  String get server => 'Server';

  @override
  String get serverHint => 'noten.example.org';

  @override
  String get serverWrong =>
      'This is not an address the app can use. It has to start with https; http only works for this device itself.';

  @override
  String get address => 'Email address';

  @override
  String get password => 'Password';

  @override
  String get codeTitle => 'Second factor';

  @override
  String get codeLabel => 'Code';

  @override
  String get codeNote => 'The code from the authenticator app, or a recovery code.';

  @override
  String get codeWrong => 'That code was not right. Please try the current one.';

  @override
  String get wrongPassword =>
      'Address or password is wrong. Accounts that only have a passkey, or that sign in through their organisation (SSO), cannot sign in to the app yet: they need a password as well.';

  @override
  String get onlyPasskey =>
      'This account asks for a passkey as its second factor. The app cannot do that yet. Set up an authenticator app in the account as well, then sign in here.';

  @override
  String get setUpFactor =>
      'This account has to set up a second factor first. Please do so in the browser, then sign in here.';

  @override
  String get noKeyStore => 'The key store of this device does not open. Without it the app does not keep a session.';

  @override
  String get sessionEnded =>
      'The session has ended. The parts are gone from this device; after signing in, the app fetches them again.';

  @override
  String get notTold =>
      'Signed out, and everything is gone from this device. The server could not be reached: it ends the session by itself when its time is over.';

  @override
  String get locked => 'The app cannot get at what it keeps on this device. Unlock the key store, then try again.';

  @override
  String get tryAgain => 'Try again';

  @override
  String get unreachable => 'The server cannot be reached.';

  @override
  String get badCertificate => 'The server cannot prove that it is the one named. Nothing was sent to it.';

  @override
  String get moved => 'This address sends on to another one. Please enter the address where the server really is.';

  @override
  String get stranger => 'Somebody answers there, but not a notenwart server.';

  @override
  String get broken => 'The server has a problem. Please try again later.';

  @override
  String get tooMany => 'Too many attempts. Please wait a while.';

  @override
  String offlineSince(String trouble, String date) {
    return '$trouble Shown is what this device has, as of $date.';
  }

  @override
  String offlineNothing(String trouble) {
    return '$trouble Nothing is kept on this device.';
  }

  @override
  String sessionEndsSoon(String date) {
    return 'This session ends on $date. Without signing in again, the parts go from this device then.';
  }

  @override
  String get noRoom => 'Not all parts could be kept: there is no room on this device, or the app may not write there.';

  @override
  String get outside => 'This account is not a member of the library. Whoever runs it can add you.';

  @override
  String get noEnsembles => 'Here will be the music of your ensembles, once you are in one.';

  @override
  String get noParts => 'There is no part for you here yet.';

  @override
  String get search => 'Search for a title, a composer, a part';

  @override
  String get nothingFound => 'Nothing found.';

  @override
  String get refresh => 'Refresh';

  @override
  String get account => 'Account and settings';

  @override
  String get keepHere => 'Keep on this device';

  @override
  String get keepHereHint => 'Your parts of this ensemble, also without a connection';

  @override
  String fetching(int done, int all) {
    return 'Fetching part $done of $all';
  }

  @override
  String get programmes => 'Programmes';

  @override
  String earlier(int count) {
    return 'Earlier programmes ($count)';
  }

  @override
  String get works => 'Works';

  @override
  String get onDevice => 'On this device';

  @override
  String get needsConnection => 'Only with a connection';

  @override
  String pageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count pages', one: '1 page');
    return '$_temp0';
  }

  @override
  String get noPartInWork => 'No part for you';

  @override
  String get programmeGone => 'This programme is no longer there.';

  @override
  String get programmeEmpty => 'Nothing is on this programme yet.';

  @override
  String minutes(int count) {
    return '$count min';
  }

  @override
  String get previousPiece => 'Previous piece';

  @override
  String get nextPiece => 'Next piece';

  @override
  String get previousPage => 'Previous page';

  @override
  String get nextPage => 'Next page';

  @override
  String pageOf(int page, int all) {
    return 'Page $page of $all';
  }

  @override
  String pagesOf(int first, int last, int all) {
    return 'Pages $first and $last of $all';
  }

  @override
  String get onePage => 'One page';

  @override
  String get twoPages => 'Two pages';

  @override
  String get fullScreen => 'Full screen';

  @override
  String get leaveFullScreen => 'Leave full screen';

  @override
  String get oldVersion => 'The server has a newer version of this part, but cannot be reached.';

  @override
  String get incomplete => 'Something on this page cannot be shown. Please compare it with the printed part.';

  @override
  String get noMarkings => 'The markings on this part cannot be loaded right now.';

  @override
  String get oldMarkings => 'The server has newer markings, but cannot be reached.';

  @override
  String get showLeaders => 'Show leaders’ markings';

  @override
  String get hideLeaders => 'Hide leaders’ markings';

  @override
  String get partGone => 'This part is no longer yours to read.';

  @override
  String get partNotReady => 'The server is still preparing this part. Please try again in a moment.';

  @override
  String get partUnreadable => 'This part cannot be shown.';

  @override
  String get partNoRoom => 'The part cannot be put on this device: there is no room, or the app may not write there.';

  @override
  String get signedInAs => 'Signed in as';

  @override
  String signedInUntil(String date) {
    return 'Signed in until $date';
  }

  @override
  String get signedInUntilHint => 'After that the parts go from this device. Signing in again before keeps them.';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutSure => 'Sign out? Everything of this account goes from this device, also the parts that are kept.';

  @override
  String get appearance => 'Appearance';

  @override
  String get asSystem => 'As the system';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get about => 'About this app';

  @override
  String version(String version) {
    return 'Version $version';
  }

  @override
  String get privacy => 'Privacy';

  @override
  String get privacyNetwork => 'What the app connects to';

  @override
  String get privacyNetworkText =>
      'Only the notenwart server that was entered when signing in. Nobody else receives anything: no usage data, no crash reports, and there is no advertising.';

  @override
  String get privacyDevice => 'What is on this device';

  @override
  String get privacyDeviceText =>
      'The system’s key store holds the server, the name, the email address and the session, but never the password. The list of one’s own music is kept encrypted, and so are the parts and what is written on them, if they are to stay on this device. Which ensembles were chosen and how the app looks are kept, too.';

  @override
  String get privacyEnd => 'When it goes';

  @override
  String get privacyEndText =>
      'Signing out removes everything of the account from this device. When a session ends by itself, the music goes; the server, the name, the email address and the choice of ensembles stay for the next sign-in.';

  @override
  String get privacyServer => 'What the server knows';

  @override
  String get privacyServerText =>
      'It knows the account and sees which parts the app fetches, and when. Whoever runs the server is responsible for that and can say what it stores.';

  @override
  String get back => 'Back';

  @override
  String get cancel => 'Cancel';

  @override
  String get whereMusic => 'Where is your music to be?';

  @override
  String get onThisComputer => 'On this computer';

  @override
  String get onThisComputerHint =>
      'A library of your own, for you alone. It needs no server and no account, and works without a connection.';

  @override
  String get onThisComputerAgain => 'There is a library on this computer already.';

  @override
  String get yourName => 'Your name';

  @override
  String willFetch(String version, int size) {
    return 'This fetches notenwart $version from its release on GitHub once, about $size MB.';
  }

  @override
  String get setUpHere => 'Set up here';

  @override
  String get openLibrary => 'Open the library';

  @override
  String get atServer => 'At a server';

  @override
  String get atServerHint => 'For ensembles and music schools: you have an account at their notenwart.';

  @override
  String get connectServer => 'Connect to a server';

  @override
  String get localFetching => 'notenwart is being fetched.';

  @override
  String get localStarting => 'notenwart is starting.';

  @override
  String get localMigrating => 'The library is being brought to the new version. Please do not turn off the computer.';

  @override
  String get localKeyStore =>
      'notenwart is waiting for the key store of this computer. If the system asks whether it may have the key, please allow it; on a Mac choose “Always Allow”. The question may be behind this window.';

  @override
  String get localSlow => 'This takes longer than usual.';

  @override
  String get localSlowMac => 'This takes longer than usual. macOS may be asking something in a window behind this one.';

  @override
  String get localNoKeyStore =>
      'notenwart did not get its key from the key store of this computer. Please try again and allow it when the system asks; the music is still there.';

  @override
  String localPort(int port) {
    return 'Another program uses the port notenwart needs ($port). Please quit it and try again.';
  }

  @override
  String get localInUse => 'This library is open already, perhaps in a second window of the app.';

  @override
  String get localNewerData => 'This library was last opened by a newer version. Please update the app.';

  @override
  String get localFolder => 'notenwart cannot read or write the folder of the library.';

  @override
  String get localEnded => 'notenwart on this computer has stopped. The music is still there.';

  @override
  String get fetchUnreachable =>
      'notenwart could not be fetched: there is no connection to GitHub. Nothing was changed.';

  @override
  String get fetchBrokenOff => 'The download broke off. Nothing was changed; trying again begins anew.';

  @override
  String get fetchMissing => 'GitHub does not give out the file right now. Please try again later.';

  @override
  String get fetchWrong =>
      'What came is not the notenwart this app was made for, so it was thrown away. Please try again; if it happens again, please report it.';

  @override
  String get fetchDisk => 'There is no room on this computer, or the app may not write there.';

  @override
  String get fetchUnpack => 'notenwart could not be unpacked.';

  @override
  String get manage => 'Add and manage music';

  @override
  String get manageFailed => 'The browser could not be opened.';

  @override
  String get noMusicYet => 'There is no music here yet. Add some in the browser; it stays on this computer.';

  @override
  String get libraryFolder => 'The library is in this folder:';

  @override
  String get libraryFolderHint =>
      'It is encrypted, and its key is in the key store of this computer: a copy of the folder alone is of no use. As a backup, export the library in the browser. The exported file is not encrypted: keep it where nobody else gets at it.';

  @override
  String get leaveComputer => 'Use a server instead';

  @override
  String get leaveComputerSure =>
      'Stop notenwart on this computer and choose again? The library stays in its folder and can be opened again.';

  @override
  String get privacyLocalText =>
      'If the music is on this computer, the app fetches the program notenwart once per version from GitHub, which sees the address of your connection, as with every download. After that the app talks only to that program, and both stay on this computer. Nobody else gets to know the library.';

  @override
  String get localKeyGone =>
      'The key of this library is not in the key store of this computer, or is another one. Without it nobody can open the library, notenwart included. If you have exported it or have a backup of the key store, you can restore it.';

  @override
  String get waitingKeyStore =>
      'The app is waiting for the key store of this computer. If the system asks whether it may open it, please allow it. The question may be behind this window.';

  @override
  String get myMusic => 'My music';

  @override
  String get localAnew => 'Begin a new library';

  @override
  String get localAnewHint =>
      'A new library can take in what was exported from this one: in the browser, under Settings. This one is not deleted, but put beside this folder:';
}
