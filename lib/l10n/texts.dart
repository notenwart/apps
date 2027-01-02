import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'texts_de.dart';
import 'texts_en.dart';
import 'texts_pl.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of Texts
/// returned by `Texts.of(context)`.
///
/// Applications need to include `Texts.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/texts.dart';
///
/// return MaterialApp(
///   localizationsDelegates: Texts.localizationsDelegates,
///   supportedLocales: Texts.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the Texts.supportedLocales
/// property.
abstract class Texts {
  Texts(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static Texts of(BuildContext context) {
    return Localizations.of<Texts>(context, Texts)!;
  }

  static const LocalizationsDelegate<Texts> delegate = _TextsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('de'), Locale('pl')];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'notenwart'**
  String get appTitle;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signInAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get signInAgain;

  /// No description provided for @signInHint.
  ///
  /// In en, this message translates to:
  /// **'With the address and the password of your notenwart server.'**
  String get signInHint;

  /// No description provided for @server.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get server;

  /// No description provided for @serverHint.
  ///
  /// In en, this message translates to:
  /// **'noten.example.org'**
  String get serverHint;

  /// No description provided for @serverWrong.
  ///
  /// In en, this message translates to:
  /// **'This is not an address the app can use. It has to start with https; http only works for this device itself.'**
  String get serverWrong;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get address;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @codeTitle.
  ///
  /// In en, this message translates to:
  /// **'Second factor'**
  String get codeTitle;

  /// No description provided for @codeLabel.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get codeLabel;

  /// No description provided for @codeNote.
  ///
  /// In en, this message translates to:
  /// **'The code from the authenticator app, or a recovery code.'**
  String get codeNote;

  /// No description provided for @codeWrong.
  ///
  /// In en, this message translates to:
  /// **'That code was not right. Please try the current one.'**
  String get codeWrong;

  /// No description provided for @wrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Address or password is wrong. Accounts that only have a passkey, or that sign in through their organisation (SSO), cannot sign in to the app yet: they need a password as well.'**
  String get wrongPassword;

  /// No description provided for @onlyPasskey.
  ///
  /// In en, this message translates to:
  /// **'This account asks for a passkey as its second factor. The app cannot do that yet. Set up an authenticator app in the account as well, then sign in here.'**
  String get onlyPasskey;

  /// No description provided for @setUpFactor.
  ///
  /// In en, this message translates to:
  /// **'This account has to set up a second factor first. Please do so in the browser, then sign in here.'**
  String get setUpFactor;

  /// No description provided for @noKeyStore.
  ///
  /// In en, this message translates to:
  /// **'The key store of this device does not open. Without it the app does not keep a session.'**
  String get noKeyStore;

  /// No description provided for @sessionEnded.
  ///
  /// In en, this message translates to:
  /// **'The session has ended. The parts are gone from this device; after signing in, the app fetches them again.'**
  String get sessionEnded;

  /// No description provided for @notTold.
  ///
  /// In en, this message translates to:
  /// **'Signed out, and everything is gone from this device. The server could not be reached: it ends the session by itself when its time is over.'**
  String get notTold;

  /// No description provided for @locked.
  ///
  /// In en, this message translates to:
  /// **'The app cannot get at what it keeps on this device. Unlock the key store, then try again.'**
  String get locked;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @unreachable.
  ///
  /// In en, this message translates to:
  /// **'The server cannot be reached.'**
  String get unreachable;

  /// No description provided for @badCertificate.
  ///
  /// In en, this message translates to:
  /// **'The server cannot prove that it is the one named. Nothing was sent to it.'**
  String get badCertificate;

  /// No description provided for @moved.
  ///
  /// In en, this message translates to:
  /// **'This address sends on to another one. Please enter the address where the server really is.'**
  String get moved;

  /// No description provided for @stranger.
  ///
  /// In en, this message translates to:
  /// **'Somebody answers there, but not a notenwart server.'**
  String get stranger;

  /// No description provided for @broken.
  ///
  /// In en, this message translates to:
  /// **'The server has a problem. Please try again later.'**
  String get broken;

  /// No description provided for @tooMany.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a while.'**
  String get tooMany;

  /// No description provided for @offlineSince.
  ///
  /// In en, this message translates to:
  /// **'{trouble} Shown is what this device has, as of {date}.'**
  String offlineSince(String trouble, String date);

  /// No description provided for @offlineNothing.
  ///
  /// In en, this message translates to:
  /// **'{trouble} Nothing is kept on this device.'**
  String offlineNothing(String trouble);

  /// No description provided for @sessionEndsSoon.
  ///
  /// In en, this message translates to:
  /// **'This session ends on {date}. Without signing in again, the parts go from this device then.'**
  String sessionEndsSoon(String date);

  /// No description provided for @noRoom.
  ///
  /// In en, this message translates to:
  /// **'Not all parts could be kept: there is no room on this device, or the app may not write there.'**
  String get noRoom;

  /// No description provided for @outside.
  ///
  /// In en, this message translates to:
  /// **'This account is not a member of the library. Whoever runs it can add you.'**
  String get outside;

  /// No description provided for @noEnsembles.
  ///
  /// In en, this message translates to:
  /// **'Here will be the music of your ensembles, once you are in one.'**
  String get noEnsembles;

  /// No description provided for @noParts.
  ///
  /// In en, this message translates to:
  /// **'There is no part for you here yet.'**
  String get noParts;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search for a title, a composer, a part'**
  String get search;

  /// No description provided for @nothingFound.
  ///
  /// In en, this message translates to:
  /// **'Nothing found.'**
  String get nothingFound;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account and settings'**
  String get account;

  /// No description provided for @keepHere.
  ///
  /// In en, this message translates to:
  /// **'Keep on this device'**
  String get keepHere;

  /// No description provided for @keepHereHint.
  ///
  /// In en, this message translates to:
  /// **'Your parts of this ensemble, also without a connection'**
  String get keepHereHint;

  /// No description provided for @fetching.
  ///
  /// In en, this message translates to:
  /// **'Fetching part {done} of {all}'**
  String fetching(int done, int all);

  /// No description provided for @programmes.
  ///
  /// In en, this message translates to:
  /// **'Programmes'**
  String get programmes;

  /// No description provided for @earlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier programmes ({count})'**
  String earlier(int count);

  /// No description provided for @works.
  ///
  /// In en, this message translates to:
  /// **'Works'**
  String get works;

  /// No description provided for @onDevice.
  ///
  /// In en, this message translates to:
  /// **'On this device'**
  String get onDevice;

  /// No description provided for @needsConnection.
  ///
  /// In en, this message translates to:
  /// **'Only with a connection'**
  String get needsConnection;

  /// No description provided for @pageCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 page} other{{count} pages}}'**
  String pageCount(int count);

  /// No description provided for @noPartInWork.
  ///
  /// In en, this message translates to:
  /// **'No part for you'**
  String get noPartInWork;

  /// No description provided for @programmeGone.
  ///
  /// In en, this message translates to:
  /// **'This programme is no longer there.'**
  String get programmeGone;

  /// No description provided for @programmeEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing is on this programme yet.'**
  String get programmeEmpty;

  /// No description provided for @minutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String minutes(int count);

  /// No description provided for @previousPiece.
  ///
  /// In en, this message translates to:
  /// **'Previous piece'**
  String get previousPiece;

  /// No description provided for @nextPiece.
  ///
  /// In en, this message translates to:
  /// **'Next piece'**
  String get nextPiece;

  /// No description provided for @previousPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get previousPage;

  /// No description provided for @nextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get nextPage;

  /// No description provided for @pageOf.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {all}'**
  String pageOf(int page, int all);

  /// No description provided for @pagesOf.
  ///
  /// In en, this message translates to:
  /// **'Pages {first} and {last} of {all}'**
  String pagesOf(int first, int last, int all);

  /// No description provided for @onePage.
  ///
  /// In en, this message translates to:
  /// **'One page'**
  String get onePage;

  /// No description provided for @twoPages.
  ///
  /// In en, this message translates to:
  /// **'Two pages'**
  String get twoPages;

  /// No description provided for @fullScreen.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get fullScreen;

  /// No description provided for @leaveFullScreen.
  ///
  /// In en, this message translates to:
  /// **'Leave full screen'**
  String get leaveFullScreen;

  /// No description provided for @oldVersion.
  ///
  /// In en, this message translates to:
  /// **'The server has a newer version of this part, but cannot be reached.'**
  String get oldVersion;

  /// No description provided for @incomplete.
  ///
  /// In en, this message translates to:
  /// **'Something on this page cannot be shown. Please compare it with the printed part.'**
  String get incomplete;

  /// No description provided for @noMarkings.
  ///
  /// In en, this message translates to:
  /// **'The markings on this part cannot be loaded right now.'**
  String get noMarkings;

  /// No description provided for @oldMarkings.
  ///
  /// In en, this message translates to:
  /// **'The server has newer markings, but cannot be reached.'**
  String get oldMarkings;

  /// No description provided for @showLeaders.
  ///
  /// In en, this message translates to:
  /// **'Show leaders’ markings'**
  String get showLeaders;

  /// No description provided for @hideLeaders.
  ///
  /// In en, this message translates to:
  /// **'Hide leaders’ markings'**
  String get hideLeaders;

  /// No description provided for @partGone.
  ///
  /// In en, this message translates to:
  /// **'This part is no longer yours to read.'**
  String get partGone;

  /// No description provided for @partNotReady.
  ///
  /// In en, this message translates to:
  /// **'The server is still preparing this part. Please try again in a moment.'**
  String get partNotReady;

  /// No description provided for @partUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This part cannot be shown.'**
  String get partUnreadable;

  /// No description provided for @partNoRoom.
  ///
  /// In en, this message translates to:
  /// **'The part cannot be put on this device: there is no room, or the app may not write there.'**
  String get partNoRoom;

  /// No description provided for @signedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as'**
  String get signedInAs;

  /// No description provided for @signedInUntil.
  ///
  /// In en, this message translates to:
  /// **'Signed in until {date}'**
  String signedInUntil(String date);

  /// No description provided for @signedInUntilHint.
  ///
  /// In en, this message translates to:
  /// **'After that the parts go from this device. Signing in again before keeps them.'**
  String get signedInUntilHint;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signOutSure.
  ///
  /// In en, this message translates to:
  /// **'Sign out? Everything of this account goes from this device, also the parts that are kept.'**
  String get signOutSure;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @asSystem.
  ///
  /// In en, this message translates to:
  /// **'As the system'**
  String get asSystem;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About this app'**
  String get about;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String version(String version);

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @privacyNetwork.
  ///
  /// In en, this message translates to:
  /// **'What the app connects to'**
  String get privacyNetwork;

  /// No description provided for @privacyNetworkText.
  ///
  /// In en, this message translates to:
  /// **'Only the notenwart server that was entered when signing in. Nobody else receives anything: no usage data, no crash reports, and there is no advertising.'**
  String get privacyNetworkText;

  /// No description provided for @privacyDevice.
  ///
  /// In en, this message translates to:
  /// **'What is on this device'**
  String get privacyDevice;

  /// No description provided for @privacyDeviceText.
  ///
  /// In en, this message translates to:
  /// **'The system’s key store holds the server, the name, the email address and the session, but never the password. The list of one’s own music is kept encrypted, and so are the parts and what is written on them, if they are to stay on this device. Which ensembles were chosen and how the app looks are kept, too.'**
  String get privacyDeviceText;

  /// No description provided for @privacyEnd.
  ///
  /// In en, this message translates to:
  /// **'When it goes'**
  String get privacyEnd;

  /// No description provided for @privacyEndText.
  ///
  /// In en, this message translates to:
  /// **'Signing out removes everything of the account from this device. When a session ends by itself, the music goes; the server, the name, the email address and the choice of ensembles stay for the next sign-in.'**
  String get privacyEndText;

  /// No description provided for @privacyServer.
  ///
  /// In en, this message translates to:
  /// **'What the server knows'**
  String get privacyServer;

  /// No description provided for @privacyServerText.
  ///
  /// In en, this message translates to:
  /// **'It knows the account and sees which parts the app fetches, and when. Whoever runs the server is responsible for that and can say what it stores.'**
  String get privacyServerText;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @whereMusic.
  ///
  /// In en, this message translates to:
  /// **'Where is your music to be?'**
  String get whereMusic;

  /// No description provided for @onThisComputer.
  ///
  /// In en, this message translates to:
  /// **'On this computer'**
  String get onThisComputer;

  /// No description provided for @onThisComputerHint.
  ///
  /// In en, this message translates to:
  /// **'A library of your own, for you alone. It needs no server and no account, and works without a connection.'**
  String get onThisComputerHint;

  /// No description provided for @onThisComputerAgain.
  ///
  /// In en, this message translates to:
  /// **'There is a library on this computer already.'**
  String get onThisComputerAgain;

  /// No description provided for @yourName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get yourName;

  /// No description provided for @willFetch.
  ///
  /// In en, this message translates to:
  /// **'This fetches notenwart {version} from its release on GitHub once, about {size} MB.'**
  String willFetch(String version, int size);

  /// No description provided for @setUpHere.
  ///
  /// In en, this message translates to:
  /// **'Set up here'**
  String get setUpHere;

  /// No description provided for @openLibrary.
  ///
  /// In en, this message translates to:
  /// **'Open the library'**
  String get openLibrary;

  /// No description provided for @atServer.
  ///
  /// In en, this message translates to:
  /// **'At a server'**
  String get atServer;

  /// No description provided for @atServerHint.
  ///
  /// In en, this message translates to:
  /// **'For ensembles and music schools: you have an account at their notenwart.'**
  String get atServerHint;

  /// No description provided for @connectServer.
  ///
  /// In en, this message translates to:
  /// **'Connect to a server'**
  String get connectServer;

  /// No description provided for @localFetching.
  ///
  /// In en, this message translates to:
  /// **'notenwart is being fetched.'**
  String get localFetching;

  /// No description provided for @localStarting.
  ///
  /// In en, this message translates to:
  /// **'notenwart is starting.'**
  String get localStarting;

  /// No description provided for @localMigrating.
  ///
  /// In en, this message translates to:
  /// **'The library is being brought to the new version. Please do not turn off the computer.'**
  String get localMigrating;

  /// No description provided for @localKeyStore.
  ///
  /// In en, this message translates to:
  /// **'notenwart is waiting for the key store of this computer. If the system asks whether it may have the key, please allow it; on a Mac choose “Always Allow”. The question may be behind this window.'**
  String get localKeyStore;

  /// No description provided for @localSlow.
  ///
  /// In en, this message translates to:
  /// **'This takes longer than usual.'**
  String get localSlow;

  /// No description provided for @localSlowMac.
  ///
  /// In en, this message translates to:
  /// **'This takes longer than usual. macOS may be asking something in a window behind this one.'**
  String get localSlowMac;

  /// No description provided for @localNoKeyStore.
  ///
  /// In en, this message translates to:
  /// **'notenwart did not get its key from the key store of this computer. Please try again and allow it when the system asks; the music is still there.'**
  String get localNoKeyStore;

  /// No description provided for @localPort.
  ///
  /// In en, this message translates to:
  /// **'Another program uses the port notenwart needs ({port}). Please quit it and try again.'**
  String localPort(int port);

  /// No description provided for @localInUse.
  ///
  /// In en, this message translates to:
  /// **'This library is open already, perhaps in a second window of the app.'**
  String get localInUse;

  /// No description provided for @localNewerData.
  ///
  /// In en, this message translates to:
  /// **'This library was last opened by a newer version. Please update the app.'**
  String get localNewerData;

  /// No description provided for @localFolder.
  ///
  /// In en, this message translates to:
  /// **'notenwart cannot read or write the folder of the library.'**
  String get localFolder;

  /// No description provided for @localEnded.
  ///
  /// In en, this message translates to:
  /// **'notenwart on this computer has stopped. The music is still there.'**
  String get localEnded;

  /// No description provided for @fetchUnreachable.
  ///
  /// In en, this message translates to:
  /// **'notenwart could not be fetched: there is no connection to GitHub. Nothing was changed.'**
  String get fetchUnreachable;

  /// No description provided for @fetchBrokenOff.
  ///
  /// In en, this message translates to:
  /// **'The download broke off. Nothing was changed; trying again begins anew.'**
  String get fetchBrokenOff;

  /// No description provided for @fetchMissing.
  ///
  /// In en, this message translates to:
  /// **'GitHub does not give out the file right now. Please try again later.'**
  String get fetchMissing;

  /// No description provided for @fetchWrong.
  ///
  /// In en, this message translates to:
  /// **'What came is not the notenwart this app was made for, so it was thrown away. Please try again; if it happens again, please report it.'**
  String get fetchWrong;

  /// No description provided for @fetchDisk.
  ///
  /// In en, this message translates to:
  /// **'There is no room on this computer, or the app may not write there.'**
  String get fetchDisk;

  /// No description provided for @fetchUnpack.
  ///
  /// In en, this message translates to:
  /// **'notenwart could not be unpacked.'**
  String get fetchUnpack;

  /// No description provided for @manage.
  ///
  /// In en, this message translates to:
  /// **'Add and manage music'**
  String get manage;

  /// No description provided for @manageFailed.
  ///
  /// In en, this message translates to:
  /// **'The browser could not be opened.'**
  String get manageFailed;

  /// No description provided for @noMusicYet.
  ///
  /// In en, this message translates to:
  /// **'There is no music here yet. Add some in the browser; it stays on this computer.'**
  String get noMusicYet;

  /// No description provided for @libraryFolder.
  ///
  /// In en, this message translates to:
  /// **'The library is in this folder:'**
  String get libraryFolder;

  /// No description provided for @libraryFolderHint.
  ///
  /// In en, this message translates to:
  /// **'It is encrypted, and its key is in the key store of this computer: a copy of the folder alone is of no use. As a backup, export the library in the browser. The exported file is not encrypted: keep it where nobody else gets at it.'**
  String get libraryFolderHint;

  /// No description provided for @leaveComputer.
  ///
  /// In en, this message translates to:
  /// **'Use a server instead'**
  String get leaveComputer;

  /// No description provided for @leaveComputerSure.
  ///
  /// In en, this message translates to:
  /// **'Stop notenwart on this computer and choose again? The library stays in its folder and can be opened again.'**
  String get leaveComputerSure;

  /// No description provided for @privacyLocalText.
  ///
  /// In en, this message translates to:
  /// **'If the music is on this computer, the app fetches the program notenwart once per version from GitHub, which sees the address of your connection, as with every download. After that the app talks only to that program, and both stay on this computer. Nobody else gets to know the library.'**
  String get privacyLocalText;

  /// No description provided for @localKeyGone.
  ///
  /// In en, this message translates to:
  /// **'The key of this library is not in the key store of this computer, or is another one. Without it nobody can open the library, notenwart included. If you have exported it or have a backup of the key store, you can restore it.'**
  String get localKeyGone;

  /// No description provided for @waitingKeyStore.
  ///
  /// In en, this message translates to:
  /// **'The app is waiting for the key store of this computer. If the system asks whether it may open it, please allow it. The question may be behind this window.'**
  String get waitingKeyStore;

  /// No description provided for @myMusic.
  ///
  /// In en, this message translates to:
  /// **'My music'**
  String get myMusic;

  /// No description provided for @localAnew.
  ///
  /// In en, this message translates to:
  /// **'Begin a new library'**
  String get localAnew;

  /// No description provided for @localAnewHint.
  ///
  /// In en, this message translates to:
  /// **'A new library can take in what was exported from this one: in the browser, under Settings. This one is not deleted, but put beside this folder:'**
  String get localAnewHint;
}

class _TextsDelegate extends LocalizationsDelegate<Texts> {
  const _TextsDelegate();

  @override
  Future<Texts> load(Locale locale) {
    return SynchronousFuture<Texts>(lookupTexts(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['de', 'en', 'pl'].contains(locale.languageCode);

  @override
  bool shouldReload(_TextsDelegate old) => false;
}

Texts lookupTexts(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return TextsDe();
    case 'en':
      return TextsEn();
    case 'pl':
      return TextsPl();
  }

  throw FlutterError(
    'Texts.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
