// SPDX-License-Identifier: MIT
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:notenwart/api/api.g.dart';
import 'package:notenwart/api/transport.dart';
import 'package:notenwart/app/sealed.dart';

const tim = '01900000-0000-7000-8000-000000000001';
const hana = '01900000-0000-7000-8000-000000000002';
const band = '01900000-0000-7000-8000-00000000000a';
const choir = '01900000-0000-7000-8000-00000000000b';
const march = '01900000-0000-7000-8000-0000000000a1';
const lake = '01900000-0000-7000-8000-0000000000a2';
const hymn = '01900000-0000-7000-8000-0000000000a3';

Map<String, Object?> part(
  String id, {
  String label = 'Trompete 1',
  String at = '2026-12-01T10:00:00Z',
  String? marked,
}) => {'id': id, 'label': label, 'pages': 2, 'updated_at': at, 'marked_at': marked};

/// A stroke across a page, as JSON.
Map<String, Object?> stroke(String colour, {String tool = 'pen'}) => {
  'tool': tool,
  'colour': colour,
  'width': 0.1,
  'points': [
    [0.1, 0.5],
    [0.5, 0.5, 0.7],
    [0.9, 0.5],
  ],
};

/// What is written on a part, as the server says it: one's own in blue on the first page, the band's in red on both.
List<Map<String, Object?>> someMarkings() => [
  {
    'edits': true,
    'ensemble': null,
    'name': null,
    'pages': {
      '1': [stroke('#0000ff')],
    },
    'updated_at': '2026-12-02T10:00:00Z',
  },
  {
    'edits': false,
    'ensemble': band,
    'name': 'Blaskapelle',
    'pages': {
      '1': [stroke('#ff0000')],
      '2': [stroke('#ff0000')],
    },
    'updated_at': '2026-12-03T10:00:00Z',
  },
];

Map<String, Object?> ensemble(String id, String name, Map<String, Map<String, Object?>> parts) => {
  'ensemble': {
    'id': id,
    'name': name,
    'description': null,
    'symbol': null,
    'colour': null,
    'logo': null,
    'leads': false,
    'manages': false,
    'members': 3,
    'works': parts.length,
  },
  'programmes': <Object?>[],
  'works': [
    for (final MapEntry(key: title, value: part) in parts.entries)
      {
        'id': part['id'],
        'title': title,
        'composer': 'Volksweise',
        'arranger': null,
        'parts': [part],
      },
  ],
};

List<Map<String, Object?>> someMusic() => [
  ensemble(band, 'Blaskapelle', {'Marsch': part(march), 'Abendlied': part(lake)}),
  ensemble(choir, 'Chor', {'Choral': part(hymn, label: 'Tenor')}),
];

/// A server that answers as notenwart and kernoid do, and in other ways on demand.
class FakeServer {
  FakeServer._(this._server);

  static Future<FakeServer> start() async {
    final server = FakeServer._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));
    server._server.listen((request) => unawaited(server._answer(request).catchError((_) {})));
    return server;
  }

  final HttpServer _server;
  Uri get url => Uri.parse('http://127.0.0.1:${_server.port}');

  /// What was asked, as `GET /path`.
  final asked = <String>[];
  Map<String, Object?>? signedInWith;

  /// Sessions that are valid, with their account.
  final sessions = <String, String>{};
  Map<String, Object?> factors = {'needed': false, 'totp': false, 'passkeys': 0, 'recovery_codes_left': 0};
  String code = '123456';
  bool inLibrary = true;

  /// What the status says of being on one computer alone. Null is a notenwart before 0.3.0, which does not say it.
  bool? local = false;
  List<Map<String, Object?>> music = someMusic();

  List<Map<String, Object?>> markings = someMarkings();

  /// Parts that are not ready yet.
  final notReady = <String>{};

  /// Answers everything itself, if set.
  Future<void> Function(HttpRequest request)? instead;

  /// Waited for before a file is sent.
  Future<void>? beforeFile;

  Future<void> close() => _server.close(force: true);

  static Future<void> say(HttpRequest request, int status, Object? json) async {
    request.response.statusCode = status;
    if (json != null) {
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode(json));
    }
    await request.response.close();
  }

  static Future<void> refuse(HttpRequest request, int status, String code) =>
      say(request, status, {'type': 'urn:kernoid:problem:$code', 'status': status});

  Future<void> _answer(HttpRequest request) async {
    final path = request.uri.path;
    asked.add('${request.method} $path');
    if (instead case final instead?) return instead(request);
    final body = await utf8.decodeStream(request);
    if (request.method == 'POST' && path == '/v1/sessions') {
      final given = signedInWith = jsonDecode(body) as Map<String, Object?>;
      if (given['password'] != 'right') return refuse(request, 401, 'unauthenticated');
      final token = 'ks1.${asked.length}';
      final account = given['address'] == 'tim@band.example' ? tim : hana;
      sessions[token] = account;
      return say(request, 201, {
        'token': token,
        'expires_at': DateTime.now().add(const Duration(days: 30)).toUtc().toIso8601String(),
        'device_token': 'device',
        'account': {'id': account, 'address': given['address'], 'display_name': 'Somebody'},
      });
    }
    final token = request.headers.value('authorization')?.replaceFirst('Bearer ', '');
    final account = sessions[token];
    if (account == null) return refuse(request, 401, 'unauthenticated');
    if (path == '/v1/account/factors') return say(request, 200, factors);
    if (path == '/v1/sessions/current' && request.method == 'DELETE') {
      sessions.remove(token);
      return say(request, 204, null);
    }
    if (path.startsWith('/v1/sessions/current/')) {
      final right = (jsonDecode(body) as Map)['code'] == code;
      return right ? say(request, 204, null) : refuse(request, 401, 'invalid-code');
    }
    if (path == '/notenwart/api/v1/status') {
      return say(request, 200, {
        'account': {'id': account, 'address': 'x', 'name': 'Somebody'},
        'ai': false,
        'local': ?local,
        'largest_upload': 1,
        'may_set_up': false,
        'set_up': true,
        'library': inLibrary
            ? {'name': 'Notenschrank', 'language': 'de', 'logo': null, 'pictures': false, 'role': 'member'}
            : null,
      });
    }
    if (path == '/notenwart/api/v1/music') return say(request, 200, music);
    final file = RegExp(r'^/notenwart/api/v1/parts/([^/]+)/(file|markings)$').firstMatch(path);
    if (file != null) {
      final id = file[1]!;
      final there = music.any((one) => (one['works']! as List).any((work) => (work as Map)['parts'][0]['id'] == id));
      if (!there) return say(request, 404, {'code': 'unknown_part', 'message': ''});
      if (file[2] == 'markings') return say(request, 200, markings);
      if (notReady.contains(id)) return say(request, 409, {'code': 'not_ready', 'message': ''});
      await beforeFile;
      request.response.headers.contentType = ContentType('application', 'pdf');
      request.response.write('%PDF $id');
      return request.response.close();
    }
    return say(request, 404, {'code': 'unknown', 'message': ''});
  }
}

List<MyEnsemble> read(List<Map<String, Object?>> music) => [for (final one in music) MyEnsemble.fromJson(one)];

/// Seals as the native library does, only not safely: a file says with which key and as what it was sealed, and the rest is
/// turned around so that it cannot be found in it.
class FakeSealing implements Sealing {
  int _keys = 0;

  /// The disk is full.
  bool full = false;

  @override
  Future<String> newKey() async => 'key ${++_keys}';

  static String _head(SealedFile file) => 'SEALED ${file.key} ${file.about}\n';

  @override
  Future<Receiver> create(SealedFile to) async {
    if (full) throw FileSystemException('full', to.file.path);
    final out = await to.file.open(mode: FileMode.write);
    await out.writeString(_head(to));
    return _FakeReceiver(to.file, out);
  }

  @override
  Future<Uint8List> read(SealedFile from) async {
    // As the native library says it: with no reason.
    if (!await from.file.exists()) throw const FileSystemException('sealed file');
    final bytes = await from.file.readAsBytes();
    final head = utf8.encode(_head(from));
    if (bytes.length < head.length || utf8.decode(bytes.sublist(0, head.length), allowMalformed: true) != _head(from)) {
      throw const Unsealable();
    }
    return Uint8List.fromList([for (final byte in bytes.skip(head.length)) byte ^ 0xff]);
  }
}

class _FakeReceiver implements Receiver {
  _FakeReceiver(this._file, this._out);

  final File _file;
  final RandomAccessFile _out;

  @override
  Future<void> take(List<int> piece) => _out.writeFrom([for (final byte in piece) byte ^ 0xff]);

  @override
  Future<void> finish() => _out.close();

  @override
  Future<void> giveUp() async {
    await _out.close();
    if (await _file.exists()) await _file.delete();
  }
}

Future<void> put(Future<Receiver> Function() to, String content) async {
  final out = await to();
  await out.take(utf8.encode(content));
  await out.finish();
}

final _part = RegExp(r'/(parts|open)/[0-9a-f-]{36}_\d+\.');
final _markings = RegExp(r'/markings/[0-9a-f-]{36}_\d+\.');

/// The files of parts anywhere below a folder.
List<String> partsIn(Directory root) => _filesIn(root, _part);

/// The files of what is written on them.
List<String> markingsIn(Directory root) => _filesIn(root, _markings);

List<String> _filesIn(Directory root, RegExp path) => [
  if (root.existsSync())
    for (final entry in root.listSync(recursive: true))
      if (entry is File && path.hasMatch(entry.path)) entry.uri.pathSegments.last,
];

/// That nobody can read below a folder what is played there.
bool readable(Directory root) => root.listSync(recursive: true).whereType<File>().any((file) {
  final text = utf8.decode(file.readAsBytesSync(), allowMalformed: true);
  return text.contains('%PDF') || text.contains('Marsch') || text.contains('#ff0000');
});
