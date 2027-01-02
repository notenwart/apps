// SPDX-License-Identifier: MIT
// A program the app brings along without having it inside: fetched once from its release, checked against the SHA-256 the app
// was built with, and unpacked. Nothing here knows which program it is, so that kernoid's kit can take it over.

import 'dart:async';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:crypto/crypto.dart';

/// A file of a release: its name, its SHA-256 and its size in bytes.
typedef Archive = ({String file, String sha256, int size});

/// The release of a program an app belongs to. Every archive has one folder, named as the archive, with the program in it.
class Release {
  const Release({required this.program, required this.version, required this.from, required this.archives});

  /// The program's name, without `.exe`.
  final String program;
  final String version;

  /// The address the files are below; ends with `/`.
  final String from;

  /// By platform: `macos-arm64`, `windows-x64`, `linux-x64`, `linux-arm64`.
  final Map<String, Archive> archives;

  /// What there is for this device; `null` if it gets none.
  Archive? get archive =>
      archives[switch (Abi.current()) {
        Abi.macosArm64 => 'macos-arm64',
        Abi.windowsX64 => 'windows-x64',
        Abi.linuxX64 => 'linux-x64',
        Abi.linuxArm64 => 'linux-arm64',
        _ => '',
      }];
}

/// Why a program is not there after all. Nothing of the attempt is left, and the next one begins anew.
enum InstallTrouble {
  /// Nobody answers, or there is no connection.
  unreachable,

  /// It broke off on the way.
  brokenOff,

  /// The release does not have the file, or its server is in trouble.
  missing,

  /// What came is not what the app was built for.
  wrong,

  /// No room, or the app may not write there.
  disk,

  /// It did not unpack.
  unpack,

  /// Somebody stopped it.
  stopped,
}

class NotInstalled implements Exception {
  const NotInstalled(this.why, [this.about]);

  final InstallTrouble why;

  /// For whoever looks into it.
  final String? about;

  @override
  String toString() => 'NotInstalled: ${why.name}${about == null ? '' : ' ($about)'}';
}

class Installer {
  Installer(this.release, this.folder, {this.patience = const Duration(seconds: 60)});

  final Release release;

  /// Where the versions lie, each in a folder with its number. Nothing else may be in it.
  final Directory folder;

  /// How long nothing may come before it counts as broken off.
  final Duration patience;

  HttpClient? _client;
  bool _stopped = false;

  File _program(String version) => File(
    [folder.path, version, '${release.program}${Platform.isWindows ? '.exe' : ''}'].join(Platform.pathSeparator),
  );

  /// The program of this release, if it is here. It gets its place only when it is whole.
  Future<File?> installed() async {
    final program = _program(release.version);
    return await program.exists() ? program : null;
  }

  /// The newest program here that is older but of the same line – the first two numbers –, so that the app can still talk to it.
  Future<File?> earlier() async {
    final own = _numbers(release.version);
    if (own == null || !await folder.exists()) return null;
    (int, File)? best;
    await for (final entry in folder.list(followLinks: false)) {
      final numbers = _numbers(_nameOf(entry));
      if (entry is! Directory || numbers == null) continue;
      if (numbers.$1 != own.$1 || numbers.$2 != own.$2 || numbers.$3 >= own.$3) continue;
      final program = _program(_nameOf(entry));
      if ((best == null || numbers.$3 > best.$1) && await program.exists()) best = (numbers.$3, program);
    }
    return best?.$2;
  }

  static (int, int, int)? _numbers(String version) {
    final found = RegExp(r'^(\d+)\.(\d+)\.(\d+)$').firstMatch(version);
    return found == null ? null : (int.parse(found[1]!), int.parse(found[2]!), int.parse(found[3]!));
  }

  static String _nameOf(FileSystemEntity entry) => entry.uri.pathSegments.lastWhere((part) => part.isNotEmpty);

  /// Fetches, checks and unpacks the program, unless it is here. [progress] hears how much has come, from 0 to 1.
  /// Throws [NotInstalled].
  Future<File> install({void Function(double share)? progress}) async {
    if (await installed() case final program?) return program;
    final archive = release.archive ?? (throw const NotInstalled(InstallTrouble.missing));
    _stopped = false;
    final part = Directory('${folder.path}${Platform.pathSeparator}part');
    try {
      if (await part.exists()) await part.delete(recursive: true);
      await part.create(recursive: true);
      final file = File('${part.path}${Platform.pathSeparator}${archive.file}');
      await _fetch(archive, file, progress);
      await _unpack(file, part);
      if (_stopped) throw const NotInstalled(InstallTrouble.stopped);
      final name = archive.file.replaceFirst(RegExp(r'\.(tar\.gz|zip)$'), '');
      final place = _program(release.version).parent;
      // What is there has no program in it.
      if (await place.exists()) await place.delete(recursive: true);
      await Directory('${part.path}${Platform.pathSeparator}$name').rename(place.path);
      return await installed() ?? (throw NotInstalled(InstallTrouble.unpack, '${archive.file}: ${release.program}'));
    } on FileSystemException catch (error) {
      throw NotInstalled(InstallTrouble.disk, '$error');
    } finally {
      try {
        if (await part.exists()) await part.delete(recursive: true);
      } on FileSystemException {
        // The next attempt does it.
      }
    }
  }

  /// Stops what [install] is doing; it then throws [InstallTrouble.stopped].
  void stop() {
    _stopped = true;
    _client?.close(force: true);
  }

  Future<void> _fetch(Archive archive, File to, void Function(double share)? progress) async {
    final client = _client = HttpClient()..connectionTimeout = patience;
    final url = Uri.parse('${release.from}${archive.file}');
    var size = 0;
    var answered = false;
    RandomAccessFile? out;
    final sum = _Sum();
    final hash = sha256.startChunkedConversion(sum);
    try {
      final answer = await (await client.getUrl(url)).close().timeout(patience);
      answered = true;
      if (answer.statusCode != 200) throw NotInstalled(InstallTrouble.missing, '$url: ${answer.statusCode}');
      out = await to.open(mode: FileMode.write);
      await for (final piece in answer.timeout(patience)) {
        size += piece.length;
        if (size > archive.size) throw NotInstalled(InstallTrouble.wrong, '${archive.file}: too large');
        hash.add(piece);
        await out.writeFrom(piece);
        progress?.call(size / archive.size);
      }
    } on FileSystemException {
      rethrow;
    } on NotInstalled {
      rethrow;
    } on Exception catch (error) {
      // No address in it: GitHub sends on to one that is long and signed.
      final said = switch (error) {
        SocketException(:final message) || HttpException(:final message) || TlsException(:final message) => message,
        TimeoutException() => 'nothing for ${patience.inSeconds} s',
        _ => '${error.runtimeType}',
      };
      throw NotInstalled(
        _stopped
            ? InstallTrouble.stopped
            : answered
            ? InstallTrouble.brokenOff
            : InstallTrouble.unreachable,
        said,
      );
    } finally {
      _client = null;
      client.close(force: true);
      await out?.close();
    }
    if (_stopped) throw const NotInstalled(InstallTrouble.stopped);
    hash.close();
    if (size < archive.size) throw NotInstalled(InstallTrouble.brokenOff, '$size of ${archive.size} bytes');
    if ('${sum.value}' != archive.sha256) throw NotInstalled(InstallTrouble.wrong, '${archive.file}: SHA-256');
  }

  static Future<void> _unpack(File archive, Directory to) async {
    // Windows has one that reads .zip, too; another one may come first in the path there.
    final tar = Platform.isWindows
        ? '${Platform.environment['SystemRoot'] ?? r'C:\Windows'}\\System32\\tar.exe'
        : 'tar';
    try {
      final done = await Process.run(tar, ['-xf', archive.path, '-C', to.path]);
      if (done.exitCode != 0) throw NotInstalled(InstallTrouble.unpack, '${done.stderr}'.trim());
    } on ProcessException catch (error) {
      throw NotInstalled(InstallTrouble.unpack, error.message);
    }
  }

  /// Throws away every other version: once this one works, and has taken over what the others kept.
  Future<void> removeOthers() async {
    if (!await folder.exists()) return;
    for (final entry in await folder.list(followLinks: false).toList()) {
      if (_nameOf(entry) == release.version) continue;
      try {
        await entry.delete(recursive: true);
      } on FileSystemException {
        // Windows holds on to a program for a moment after its end. The next start does it.
      }
    }
  }
}

class _Sum implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}
