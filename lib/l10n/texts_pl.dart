// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'texts.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class TextsPl extends Texts {
  TextsPl([String locale = 'pl']) : super(locale);

  @override
  String get appTitle => 'notenwart';

  @override
  String get signIn => 'Zaloguj się';

  @override
  String get signInAgain => 'Zaloguj się ponownie';

  @override
  String get signInHint => 'Adresem i hasłem na swoim serwerze notenwart.';

  @override
  String get server => 'Serwer';

  @override
  String get serverHint => 'noten.example.org';

  @override
  String get serverWrong =>
      'Aplikacja nie może użyć tego adresu. Musi zaczynać się od https; http działa tylko dla tego urządzenia.';

  @override
  String get address => 'Adres e-mail';

  @override
  String get password => 'Hasło';

  @override
  String get codeTitle => 'Drugi składnik';

  @override
  String get codeLabel => 'Kod';

  @override
  String get codeNote => 'Kod z aplikacji uwierzytelniającej lub kod odzyskiwania.';

  @override
  String get codeWrong => 'Kod był nieprawidłowy. Wpisz aktualny kod.';

  @override
  String get wrongPassword =>
      'Adres lub hasło jest nieprawidłowe. Konta, które mają tylko klucz dostępu (passkey) lub logują się przez organizację (SSO), nie mogą się jeszcze zalogować w aplikacji: potrzebują także hasła.';

  @override
  String get onlyPasskey =>
      'To konto wymaga klucza dostępu (passkey) jako drugiego składnika. Aplikacja jeszcze tego nie potrafi. Skonfiguruj na koncie także aplikację uwierzytelniającą, a potem zaloguj się tutaj.';

  @override
  String get setUpFactor =>
      'To konto musi najpierw skonfigurować drugi składnik. Zrób to w przeglądarce, a potem zaloguj się tutaj.';

  @override
  String get noKeyStore =>
      'Nie można otworzyć magazynu kluczy tego urządzenia. Bez niego aplikacja nie zachowuje logowania.';

  @override
  String get sessionEnded =>
      'Sesja się zakończyła. Głosy zostały usunięte z tego urządzenia; po zalogowaniu aplikacja pobierze je ponownie.';

  @override
  String get notTold =>
      'Wylogowano, a wszystko zostało usunięte z tego urządzenia. Serwer był nieosiągalny: sam zakończy sesję, gdy minie jej czas.';

  @override
  String get locked =>
      'Aplikacja nie ma dostępu do tego, co przechowuje na tym urządzeniu. Odblokuj magazyn kluczy i spróbuj ponownie.';

  @override
  String get tryAgain => 'Spróbuj ponownie';

  @override
  String get unreachable => 'Serwer jest nieosiągalny.';

  @override
  String get badCertificate => 'Serwer nie może potwierdzić swojej tożsamości. Nic do niego nie wysłano.';

  @override
  String get moved => 'Ten adres przekierowuje na inny. Wpisz adres, pod którym serwer faktycznie działa.';

  @override
  String get stranger => 'Ktoś tam odpowiada, ale nie jest to serwer notenwart.';

  @override
  String get broken => 'Serwer ma problem. Spróbuj ponownie później.';

  @override
  String get tooMany => 'Zbyt wiele prób. Odczekaj chwilę.';

  @override
  String offlineSince(String trouble, String date) {
    return '$trouble Widoczne jest to, co jest na tym urządzeniu, stan z $date.';
  }

  @override
  String offlineNothing(String trouble) {
    return '$trouble Na tym urządzeniu nic nie zapisano.';
  }

  @override
  String sessionEndsSoon(String date) {
    return 'Ta sesja kończy się $date. Bez ponownego zalogowania głosy znikną wtedy z tego urządzenia.';
  }

  @override
  String get noRoom =>
      'Nie udało się zachować wszystkich głosów: na urządzeniu brakuje miejsca lub aplikacja nie może tam zapisywać.';

  @override
  String get outside => 'To konto nie należy do biblioteki. Osoba, która nią zarządza, może je dodać.';

  @override
  String get noEnsembles => 'Tu pojawią się nuty Twoich zespołów, gdy do jakiegoś dołączysz.';

  @override
  String get noParts => 'Nie ma tu jeszcze głosu dla Ciebie.';

  @override
  String get search => 'Szukaj tytułu, kompozytora, głosu';

  @override
  String get nothingFound => 'Nic nie znaleziono.';

  @override
  String get refresh => 'Odśwież';

  @override
  String get account => 'Konto i ustawienia';

  @override
  String get keepHere => 'Zachowaj na tym urządzeniu';

  @override
  String get keepHereHint => 'Twoje głosy z tego zespołu, także bez połączenia';

  @override
  String fetching(int done, int all) {
    return 'Pobieranie głosu $done z $all';
  }

  @override
  String get programmes => 'Programy';

  @override
  String earlier(int count) {
    return 'Wcześniejsze programy ($count)';
  }

  @override
  String get works => 'Utwory';

  @override
  String get onDevice => 'Na tym urządzeniu';

  @override
  String get needsConnection => 'Tylko z połączeniem';

  @override
  String pageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count strony',
      many: '$count stron',
      few: '$count strony',
      one: '1 strona',
    );
    return '$_temp0';
  }

  @override
  String get noPartInWork => 'Brak głosu dla Ciebie';

  @override
  String get programmeGone => 'Tego programu już nie ma.';

  @override
  String get programmeEmpty => 'W tym programie nic jeszcze nie ma.';

  @override
  String minutes(int count) {
    return '$count min';
  }

  @override
  String get previousPiece => 'Poprzedni utwór';

  @override
  String get nextPiece => 'Następny utwór';

  @override
  String get previousPage => 'Poprzednia strona';

  @override
  String get nextPage => 'Następna strona';

  @override
  String pageOf(int page, int all) {
    return 'Strona $page z $all';
  }

  @override
  String pagesOf(int first, int last, int all) {
    return 'Strony $first i $last z $all';
  }

  @override
  String get onePage => 'Jedna strona';

  @override
  String get twoPages => 'Dwie strony';

  @override
  String get fullScreen => 'Pełny ekran';

  @override
  String get leaveFullScreen => 'Zamknij pełny ekran';

  @override
  String get oldVersion => 'Serwer ma nowszą wersję tego głosu, ale jest nieosiągalny.';

  @override
  String get incomplete => 'Czegoś na tej stronie nie można wyświetlić. Porównaj ją z wydrukowanym głosem.';

  @override
  String get noMarkings => 'Adnotacji do tego głosu nie można teraz wczytać.';

  @override
  String get oldMarkings => 'Serwer ma nowsze adnotacje, ale jest nieosiągalny.';

  @override
  String get showLeaders => 'Pokaż adnotacje prowadzących';

  @override
  String get hideLeaders => 'Ukryj adnotacje prowadzących';

  @override
  String get partGone => 'Ten głos nie jest już dostępny dla tego konta.';

  @override
  String get partNotReady => 'Serwer jeszcze przygotowuje ten głos. Spróbuj ponownie za chwilę.';

  @override
  String get partUnreadable => 'Nie można wyświetlić tego głosu.';

  @override
  String get partNoRoom =>
      'Nie można zapisać głosu na urządzeniu: brakuje miejsca lub aplikacja nie może tam zapisywać.';

  @override
  String get signedInAs => 'Zalogowano jako';

  @override
  String signedInUntil(String date) {
    return 'Zalogowano do $date';
  }

  @override
  String get signedInUntilHint =>
      'Potem głosy znikają z tego urządzenia. Ponowne zalogowanie przed tym terminem je zachowuje.';

  @override
  String get signOut => 'Wyloguj się';

  @override
  String get signOutSure => 'Wylogować się? Wszystko z tego konta zniknie z tego urządzenia, także zachowane głosy.';

  @override
  String get appearance => 'Wygląd';

  @override
  String get asSystem => 'Jak system';

  @override
  String get light => 'Jasny';

  @override
  String get dark => 'Ciemny';

  @override
  String get about => 'O aplikacji';

  @override
  String version(String version) {
    return 'Wersja $version';
  }

  @override
  String get privacy => 'Prywatność';

  @override
  String get privacyNetwork => 'Z czym łączy się aplikacja';

  @override
  String get privacyNetworkText =>
      'Tylko z serwerem notenwart podanym przy logowaniu. Nikt inny niczego nie otrzymuje: ani danych o użytkowaniu, ani raportów o awariach. Nie ma też reklam.';

  @override
  String get privacyDevice => 'Co jest na tym urządzeniu';

  @override
  String get privacyDeviceText =>
      'W systemowym magazynie kluczy są: serwer, imię i nazwisko, adres e-mail i sesja, ale nigdy hasło. Lista własnych nut jest przechowywana w postaci zaszyfrowanej, podobnie jak głosy wraz z naniesionymi uwagami, jeśli mają pozostać na urządzeniu. Aplikacja pamięta też wybór zespołów i wygląd.';

  @override
  String get privacyEnd => 'Kiedy to znika';

  @override
  String get privacyEndText =>
      'Wylogowanie usuwa z urządzenia wszystko, co należy do konta. Gdy sesja skończy się sama, znikają nuty; serwer, imię i nazwisko, adres e-mail i wybór zespołów pozostają do następnego logowania.';

  @override
  String get privacyServer => 'Co wie serwer';

  @override
  String get privacyServerText =>
      'Zna konto i widzi, które głosy aplikacja pobiera i kiedy. Odpowiada za to osoba lub instytucja prowadząca serwer; ona też może powiedzieć, co serwer przechowuje.';
}
