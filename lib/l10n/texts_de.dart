// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'texts.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class TextsDe extends Texts {
  TextsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'notenwart';

  @override
  String get signIn => 'Anmelden';

  @override
  String get signInAgain => 'Neu anmelden';

  @override
  String get signInHint => 'Mit Adresse und Passwort des eigenen notenwart-Servers.';

  @override
  String get server => 'Server';

  @override
  String get serverHint => 'noten.example.org';

  @override
  String get serverWrong =>
      'Diese Adresse kann die App nicht nutzen. Sie muss mit https beginnen; http geht nur für dieses Gerät selbst.';

  @override
  String get address => 'E-Mail-Adresse';

  @override
  String get password => 'Passwort';

  @override
  String get codeTitle => 'Zweiter Faktor';

  @override
  String get codeLabel => 'Code';

  @override
  String get codeNote => 'Der Code aus der Authenticator-App oder ein Wiederherstellungscode.';

  @override
  String get codeWrong => 'Der Code stimmte nicht. Bitte den aktuellen eingeben.';

  @override
  String get wrongPassword =>
      'Adresse oder Passwort stimmt nicht. Konten, die nur einen Passkey haben oder sich über ihre Organisation anmelden (SSO), können sich in der App noch nicht anmelden: Sie brauchen zusätzlich ein Passwort.';

  @override
  String get onlyPasskey =>
      'Dieses Konto verlangt einen Passkey als zweiten Faktor. Das kann die App noch nicht. Bitte im Konto zusätzlich eine Authenticator-App einrichten und dann hier anmelden.';

  @override
  String get setUpFactor =>
      'Dieses Konto muss zuerst einen zweiten Faktor einrichten. Bitte im Browser erledigen und dann hier anmelden.';

  @override
  String get noKeyStore =>
      'Der Schlüsselbund dieses Geräts lässt sich nicht öffnen. Ohne ihn behält die App keine Anmeldung.';

  @override
  String get sessionEnded =>
      'Die Anmeldung ist abgelaufen oder wurde beendet. Die Stimmen sind von diesem Gerät entfernt; nach dem Anmelden holt die App sie wieder.';

  @override
  String get notTold =>
      'Abgemeldet, und alles ist von diesem Gerät entfernt. Der Server war nicht erreichbar: Er beendet die Anmeldung von selbst, wenn ihre Zeit um ist.';

  @override
  String get locked =>
      'Die App kommt nicht an das heran, was sie auf diesem Gerät aufbewahrt. Bitte den Schlüsselbund entsperren und es erneut versuchen.';

  @override
  String get tryAgain => 'Erneut versuchen';

  @override
  String get unreachable => 'Der Server ist nicht erreichbar.';

  @override
  String get badCertificate =>
      'Der Server kann nicht belegen, dass er der genannte ist. Es wurde nichts an ihn gesendet.';

  @override
  String get moved =>
      'Diese Adresse leitet auf eine andere weiter. Bitte die Adresse eingeben, unter der der Server wirklich liegt.';

  @override
  String get stranger => 'Dort antwortet jemand, aber kein notenwart-Server.';

  @override
  String get broken => 'Der Server hat gerade ein Problem. Bitte später erneut versuchen.';

  @override
  String get tooMany => 'Zu viele Versuche. Bitte eine Weile warten.';

  @override
  String offlineSince(String trouble, String date) {
    return '$trouble Zu sehen ist, was auf diesem Gerät liegt, Stand $date.';
  }

  @override
  String offlineNothing(String trouble) {
    return '$trouble Auf diesem Gerät liegt nichts.';
  }

  @override
  String sessionEndsSoon(String date) {
    return 'Diese Anmeldung endet am $date. Ohne neue Anmeldung verschwinden die Stimmen dann von diesem Gerät.';
  }

  @override
  String get noRoom =>
      'Nicht alle Stimmen konnten behalten werden: Auf diesem Gerät ist kein Platz, oder die App darf dort nicht schreiben.';

  @override
  String get outside => 'Dieses Konto gehört nicht zur Bibliothek. Wer sie verwaltet, kann es aufnehmen.';

  @override
  String get noEnsembles => 'Hier stehen die Noten der eigenen Ensembles, sobald es welche gibt.';

  @override
  String get noParts => 'Hier gibt es noch keine Stimme für dich.';

  @override
  String get search => 'Titel, Komponist oder Stimme suchen';

  @override
  String get nothingFound => 'Nichts gefunden.';

  @override
  String get refresh => 'Aktualisieren';

  @override
  String get account => 'Konto und Einstellungen';

  @override
  String get keepHere => 'Auf diesem Gerät behalten';

  @override
  String get keepHereHint => 'Die eigenen Stimmen dieses Ensembles, auch ohne Verbindung';

  @override
  String fetching(int done, int all) {
    return 'Stimme $done von $all wird geholt';
  }

  @override
  String get programmes => 'Programme';

  @override
  String earlier(int count) {
    return 'Frühere Programme ($count)';
  }

  @override
  String get works => 'Werke';

  @override
  String get onDevice => 'Auf diesem Gerät';

  @override
  String get needsConnection => 'Nur mit Verbindung';

  @override
  String pageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Seiten', one: '1 Seite');
    return '$_temp0';
  }

  @override
  String get noPartInWork => 'Keine eigene Stimme';

  @override
  String get programmeGone => 'Dieses Programm gibt es nicht mehr.';

  @override
  String get programmeEmpty => 'Auf diesem Programm steht noch nichts.';

  @override
  String minutes(int count) {
    return '$count min';
  }

  @override
  String get previousPiece => 'Vorheriges Stück';

  @override
  String get nextPiece => 'Nächstes Stück';

  @override
  String get previousPage => 'Vorherige Seite';

  @override
  String get nextPage => 'Nächste Seite';

  @override
  String pageOf(int page, int all) {
    return 'Seite $page von $all';
  }

  @override
  String pagesOf(int first, int last, int all) {
    return 'Seiten $first und $last von $all';
  }

  @override
  String get onePage => 'Eine Seite';

  @override
  String get twoPages => 'Zwei Seiten';

  @override
  String get fullScreen => 'Vollbild';

  @override
  String get leaveFullScreen => 'Vollbild beenden';

  @override
  String get oldVersion => 'Der Server hat eine neuere Fassung dieser Stimme, ist aber nicht erreichbar.';

  @override
  String get incomplete =>
      'Etwas auf dieser Seite lässt sich nicht darstellen. Bitte mit der gedruckten Stimme vergleichen.';

  @override
  String get noMarkings => 'Die Eintragungen in dieser Stimme lassen sich gerade nicht laden.';

  @override
  String get oldMarkings => 'Der Server hat neuere Eintragungen, ist aber nicht erreichbar.';

  @override
  String get showLeaders => 'Eintragungen der Leitung zeigen';

  @override
  String get hideLeaders => 'Eintragungen der Leitung ausblenden';

  @override
  String get partGone => 'Diese Stimme ist nicht mehr für dieses Konto freigegeben.';

  @override
  String get partNotReady => 'Der Server bereitet diese Stimme noch vor. Bitte gleich noch einmal versuchen.';

  @override
  String get partUnreadable => 'Diese Stimme lässt sich nicht anzeigen.';

  @override
  String get partNoRoom =>
      'Die Stimme lässt sich nicht auf dieses Gerät holen: Es ist kein Platz, oder die App darf dort nicht schreiben.';

  @override
  String get signedInAs => 'Angemeldet als';

  @override
  String signedInUntil(String date) {
    return 'Angemeldet bis $date';
  }

  @override
  String get signedInUntilHint =>
      'Danach verschwinden die Stimmen von diesem Gerät. Wer sich vorher neu anmeldet, behält sie.';

  @override
  String get signOut => 'Abmelden';

  @override
  String get signOutSure =>
      'Abmelden? Alles von diesem Konto verschwindet von diesem Gerät, auch die behaltenen Stimmen.';

  @override
  String get appearance => 'Darstellung';

  @override
  String get asSystem => 'Wie das System';

  @override
  String get light => 'Hell';

  @override
  String get dark => 'Dunkel';

  @override
  String get about => 'Über diese App';

  @override
  String version(String version) {
    return 'Version $version';
  }

  @override
  String get privacy => 'Datenschutz';

  @override
  String get privacyNetwork => 'Womit sich die App verbindet';

  @override
  String get privacyNetworkText =>
      'Nur mit dem notenwart-Server, der beim Anmelden eingegeben wurde. Sonst bekommt niemand etwas: keine Nutzungsdaten, keine Absturzberichte, und es gibt keine Werbung.';

  @override
  String get privacyDevice => 'Was auf diesem Gerät liegt';

  @override
  String get privacyDeviceText =>
      'Im Schlüsselbund des Systems stehen Server, Name, E-Mail-Adresse und die Sitzung, aber nie das Passwort. Die Liste der eigenen Noten liegt verschlüsselt auf dem Gerät, ebenso die Stimmen samt Eintragungen, wenn sie hier bleiben sollen. Auch die Auswahl der Ensembles und die Darstellung merkt sich die App.';

  @override
  String get privacyEnd => 'Wann es verschwindet';

  @override
  String get privacyEndText =>
      'Abmelden entfernt alles von diesem Konto vom Gerät. Endet eine Sitzung von selbst, verschwinden die Noten; Server, Name, E-Mail-Adresse und die Auswahl der Ensembles bleiben für die nächste Anmeldung.';

  @override
  String get privacyServer => 'Was der Server weiß';

  @override
  String get privacyServerText =>
      'Er kennt das Konto und sieht, welche Stimmen die App wann holt. Dafür ist verantwortlich, wer den Server betreibt. Dort gibt es auch Auskunft, was er speichert.';

  @override
  String get back => 'Zurück';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get whereMusic => 'Wo sollen die Noten liegen?';

  @override
  String get onThisComputer => 'Auf diesem Rechner';

  @override
  String get onThisComputerHint =>
      'Eine eigene Bibliothek, nur für dich. Sie braucht keinen Server und kein Konto und geht auch ohne Verbindung.';

  @override
  String get onThisComputerAgain => 'Auf diesem Rechner liegt schon eine Bibliothek.';

  @override
  String get yourName => 'Dein Name';

  @override
  String willFetch(String version, int size) {
    return 'Dafür wird einmal notenwart $version aus seinem Release auf GitHub geladen, etwa $size MB.';
  }

  @override
  String get setUpHere => 'Hier einrichten';

  @override
  String get openLibrary => 'Bibliothek öffnen';

  @override
  String get atServer => 'Auf einem Server';

  @override
  String get atServerHint => 'Für Ensembles und Musikschulen: Du hast ein Konto bei ihrem notenwart.';

  @override
  String get connectServer => 'Mit einem Server verbinden';

  @override
  String get localFetching => 'notenwart wird geladen.';

  @override
  String get localStarting => 'notenwart startet.';

  @override
  String get localMigrating =>
      'Die Bibliothek wird auf die neue Version gebracht. Bitte den Rechner nicht ausschalten.';

  @override
  String get localKeyStore =>
      'notenwart wartet auf den Schlüsselbund dieses Rechners. Fragt das System, ob es den Schlüssel bekommen darf, bitte erlauben, auf einem Mac mit „Immer erlauben“. Die Frage kann hinter diesem Fenster liegen.';

  @override
  String get localSlow => 'Das dauert länger als sonst.';

  @override
  String get localSlowMac =>
      'Das dauert länger als sonst. Vielleicht fragt macOS etwas in einem Fenster hinter diesem.';

  @override
  String get localNoKeyStore =>
      'notenwart hat seinen Schlüssel nicht aus dem Schlüsselbund dieses Rechners bekommen. Bitte erneut versuchen und es erlauben, wenn das System fragt. Die Noten sind noch da.';

  @override
  String localPort(int port) {
    return 'Ein anderes Programm belegt den Anschluss, den notenwart braucht (Port $port). Bitte beenden und erneut versuchen.';
  }

  @override
  String get localInUse => 'Diese Bibliothek ist schon geöffnet, vielleicht in einem zweiten Fenster der App.';

  @override
  String get localNewerData =>
      'Diese Bibliothek wurde zuletzt mit einer neueren Version geöffnet. Bitte die App aktualisieren.';

  @override
  String get localFolder => 'notenwart kann den Ordner der Bibliothek nicht lesen oder beschreiben.';

  @override
  String get localEnded => 'notenwart auf diesem Rechner hat angehalten. Die Noten sind noch da.';

  @override
  String get fetchUnreachable =>
      'notenwart ließ sich nicht laden: Es gibt keine Verbindung zu GitHub. Geändert wurde nichts.';

  @override
  String get fetchBrokenOff =>
      'Der Download ist abgebrochen. Geändert wurde nichts; ein neuer Versuch beginnt von vorn.';

  @override
  String get fetchMissing => 'GitHub gibt die Datei gerade nicht heraus. Bitte später erneut versuchen.';

  @override
  String get fetchWrong =>
      'Was ankam, ist nicht das notenwart, für das diese App gemacht ist, und wurde verworfen. Bitte erneut versuchen und melden, wenn es wieder geschieht.';

  @override
  String get fetchDisk => 'Auf diesem Rechner ist kein Platz, oder die App darf dort nicht schreiben.';

  @override
  String get fetchUnpack => 'notenwart ließ sich nicht entpacken.';

  @override
  String get manage => 'Noten hinzufügen und verwalten';

  @override
  String get manageFailed => 'Der Browser ließ sich nicht öffnen.';

  @override
  String get noMusicYet =>
      'Hier sind noch keine Noten. Im Browser lassen sie sich hinzufügen; sie bleiben auf diesem Rechner.';

  @override
  String get libraryFolder => 'Die Bibliothek liegt in diesem Ordner:';

  @override
  String get libraryFolderHint =>
      'Sie ist verschlüsselt, und der Schlüssel steht im Schlüsselbund dieses Rechners: Eine Kopie des Ordners allein nützt nichts. Zur Sicherung die Bibliothek im Browser exportieren. Die Datei ist nicht verschlüsselt: Bewahre sie dort auf, wo sonst niemand herankommt.';

  @override
  String get leaveComputer => 'Stattdessen einen Server nutzen';

  @override
  String get leaveComputerSure =>
      'notenwart auf diesem Rechner beenden und neu wählen? Die Bibliothek bleibt in ihrem Ordner und lässt sich wieder öffnen.';

  @override
  String get privacyLocalText =>
      'Liegen die Noten auf diesem Rechner, lädt die App das Programm notenwart einmal je Version von GitHub. GitHub sieht dabei wie bei jedem Download die Adresse des Anschlusses. Danach spricht die App nur mit diesem Programm, und beide bleiben auf dem Rechner. Sonst erfährt niemand etwas von der Bibliothek.';

  @override
  String get localKeyGone =>
      'Der Schlüssel dieser Bibliothek ist nicht im Schlüsselbund dieses Rechners, oder es ist ein anderer. Ohne ihn kann niemand die Bibliothek öffnen, auch notenwart nicht. Mit einem Export oder einer Sicherung des Schlüsselbunds lässt sie sich wiederherstellen.';

  @override
  String get waitingKeyStore =>
      'Die App wartet auf den Schlüsselbund dieses Geräts. Fragt das System, ob sie ihn öffnen darf, bitte erlauben. Die Frage kann hinter diesem Fenster liegen.';

  @override
  String get myMusic => 'Meine Noten';

  @override
  String get localAnew => 'Neue Bibliothek beginnen';

  @override
  String get localAnewHint =>
      'Eine neue Bibliothek kann einen Export von dieser importieren: im Browser unter Einstellungen. Diese hier wird nicht gelöscht, sondern neben diesen Ordner gelegt:';
}
