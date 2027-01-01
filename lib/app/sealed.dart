// SPDX-License-Identifier: MIT
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:kernoid_bridge/kernoid_bridge.dart';

import '../api/transport.dart';

/// A file nobody can read without its key: where it is, what it is, and the key. It opens as nothing else than what it was
/// sealed as.
class SealedFile {
  const SealedFile(this.file, {required this.about, required this.key});

  final File file;
  final String about;
  final String key;

  Map<String, Object?> get place => {'path': file.path, 'about': about, 'key': key};
}

/// A sealed file does not open: it was sealed with another key, or is damaged. It is of no use to anybody any more.
class Unsealable implements Exception {
  const Unsealable();
}

/// Seals files and opens them: notenwart's part of the native library (rust/), on kernoid's own sealing. Tests put their own
/// there.
abstract class Sealing {
  static Sealing instance = const _Native();

  /// A new key, as text for the key store.
  Future<String> newKey();

  /// Begins a file; what it takes is sealed before it reaches the disk.
  Future<Receiver> create(SealedFile to);

  /// The whole content. Throws [Unsealable], or a [FileSystemException].
  Future<Uint8List> read(SealedFile from);
}

/// Asks notenwart's part of the native library. Failures come as one word.
Future<Uint8List> askNative(String method, Object? arguments) => _ask(method, utf8.encode(jsonEncode(arguments)));

Future<Uint8List> _ask(String method, List<int> input) async {
  try {
    return await programCall(program: 'notenwart', method: method, input: input);
  } on KernoidError catch (error) {
    throw switch (error.message) {
      'unsealable' => const Unsealable(),
      'file' => const FileSystemException('sealed file'),
      final word => PdfError.values.asNameMap()[word] ?? StateError('$method: $word'),
    };
  }
}

class _Native implements Sealing {
  const _Native();

  @override
  Future<String> newKey() async => jsonDecode(utf8.decode(await askNative('key', null))) as String;

  @override
  Future<Receiver> create(SealedFile to) async =>
      _NativeFile(to.file, jsonDecode(utf8.decode(await askNative('create', to.place))) as int);

  @override
  Future<Uint8List> read(SealedFile from) => askNative('read', from.place);
}

class _NativeFile implements Receiver {
  const _NativeFile(this._file, this._id);

  final File _file;
  final int _id;

  @override
  Future<void> take(List<int> piece) {
    final input = Uint8List(8 + piece.length)..setAll(8, piece);
    ByteData.sublistView(input).setUint64(0, _id, Endian.little);
    return _ask('write', input);
  }

  @override
  Future<void> finish() => askNative('finish', {'id': _id});

  @override
  Future<void> giveUp() async {
    await askNative('give_up', {'id': _id});
    try {
      await _file.delete();
    } on PathNotFoundException {
      // Gone already, with its folder.
    }
  }
}
