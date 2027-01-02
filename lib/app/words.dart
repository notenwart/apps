// SPDX-License-Identifier: MIT
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../api/api.g.dart';
import '../api/transport.dart';
import '../l10n/texts.dart';
import '../local/install.dart';
import '../local/program.dart';
import 'local.dart';
import 'model.dart';

/// Why there is no answer, for people.
String troubleText(Texts t, Trouble trouble) => switch (trouble) {
  Trouble.unreachable => t.unreachable,
  Trouble.certificate => t.badCertificate,
  Trouble.moved => t.moved,
  Trouble.stranger => t.stranger,
  Trouble.broken => t.broken,
};

/// Why notenwart on this computer did not get as far as its music.
String localText(Texts t, Object? error) => switch (error) {
  NotInstalled(why: InstallTrouble.unreachable) => t.fetchUnreachable,
  NotInstalled(why: InstallTrouble.brokenOff) => t.fetchBrokenOff,
  NotInstalled(why: InstallTrouble.missing) => t.fetchMissing,
  NotInstalled(why: InstallTrouble.wrong) => t.fetchWrong,
  NotInstalled(why: InstallTrouble.disk) || FileSystemException() => t.fetchDisk,
  NotInstalled(why: InstallTrouble.unpack) => t.fetchUnpack,
  ProgramEnded(code: 'key_store') => t.localNoKeyStore,
  ProgramEnded(code: 'key') => t.localKeyGone,
  ProgramEnded(code: 'port') => t.localPort(LocalMusic.defaultPort),
  ProgramEnded(code: 'in_use') => t.localInUse,
  ProgramEnded(code: 'newer_data') => t.localNewerData,
  ProgramEnded(code: 'folder') => t.localFolder,
  SignInStopped(why: Unfit.keyStore) => t.noKeyStore,
  _ => t.localEnded,
};

/// What the system or the program said about it, for whoever looks into it.
String? localDetail(Object? error) => switch (error) {
  NotInstalled(:final about) || ProgramEnded(:final about) => about,
  FileSystemException(:final message) => message,
  SignInStopped() || null => null,
  _ => '$error',
};

/// Why signing in did not work.
String signInText(Texts t, Object error) => switch (error) {
  SignInStopped(why: Unfit.passkey) => t.onlyPasskey,
  SignInStopped(why: Unfit.setUp) => t.setUpFactor,
  SignInStopped(why: Unfit.keyStore) => t.noKeyStore,
  Refused(status: 429) => t.tooMany,
  Refused(status: 400 || 401 || 403 || 422) => t.wrongPassword,
  NoAnswer(:final trouble) => troubleText(t, trouble),
  FileSystemException() => t.noRoom,
  _ => t.broken,
};

/// Why a part does not open.
String partText(Texts t, Object error) => switch (error) {
  Refused(status: 409 || 425 || 503) => t.partNotReady,
  Refused(status: 401 || 403 || 404) => t.partGone,
  Refused() => t.broken,
  NoAnswer(:final trouble) => troubleText(t, trouble),
  FileSystemException() => t.partNoRoom,
  _ => t.partUnreadable,
};

String _locale(BuildContext context) => Localizations.localeOf(context).toLanguageTag();

String dayText(BuildContext context, DateTime day) => DateFormat.yMMMMd(_locale(context)).format(day.toLocal());

String momentText(BuildContext context, DateTime moment) =>
    DateFormat.yMMMd(_locale(context)).add_Hm().format(moment.toLocal());

/// When and where a programme is played: the day, the time, the place, as far as they are known.
String programmeText(BuildContext context, ProgrammeView programme) {
  final date = DateTime.tryParse(programme.date ?? '');
  final time = programme.startTime;
  return [
    if (date != null) DateFormat.yMMMMEEEEd(_locale(context)).format(date),
    // `19:30:00` as the server has it.
    if (time != null) time.length > 5 ? time.substring(0, 5) : time,
    ?programme.venue,
  ].join(' · ');
}
