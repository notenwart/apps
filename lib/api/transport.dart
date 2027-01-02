// SPDX-License-Identifier: MIT
// How the app reaches a server: HTTPS with the session of whoever is signed in, answers in JSON or as a file. On Dart's own
// client, so there is one thing less to bring along.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Why there is no answer to go by.
enum Trouble {
  /// No connection, or nobody answers there.
  unreachable,

  /// The server cannot prove that it is the one named; nothing was sent to it.
  certificate,

  /// It sends on to another address. The app does not follow with a password or a session.
  moved,

  /// Somebody answers, but not as notenwart does: another server, or a network that asks to log in to it first.
  stranger,

  /// The server itself is in trouble.
  broken,
}

/// There is no answer to go by; what is on the device stays as it is.
class NoAnswer implements Exception {
  const NoAnswer(this.trouble, [this.about]);

  final Trouble trouble;

  /// For whoever looks into it: the address it sends on to, or what the system said.
  final String? about;

  @override
  String toString() => 'NoAnswer: ${trouble.name}${about == null ? '' : ' ($about)'}';
}

/// The server answered, and said no.
class Refused implements Exception {
  const Refused(this.status, {this.code, this.wait});

  final int status;

  /// notenwart's `code`, or the last part of kernoid's `type`: `not_ready`, `mfa-required`.
  final String? code;

  /// How long to wait before trying again, if it says so.
  final Duration? wait;

  /// kernoid or notenwart said it in its own words, so that files may be deleted because of it.
  bool get certain => code != null;

  /// The session is over, or it needs what it has not (a second factor set up since).
  bool get signedOut => status == 401 && certain;

  @override
  String toString() => 'Refused: $status ${code ?? ''}';
}

/// Takes a file as it comes, piece by piece.
abstract interface class Receiver {
  Future<void> take(List<int> piece);

  /// All of it came. It is on the disk when this is done.
  Future<void> finish();

  /// It did not come as a whole: nothing of it is left.
  Future<void> giveUp();
}

class Transport {
  Transport(this.server, {this.token}) {
    _client
      ..connectionTimeout = const Duration(seconds: 10)
      ..userAgent = 'notenwart-app';
  }

  /// The server's origin: `https://noten.example.org`.
  final Uri server;

  /// The session of whoever is signed in.
  String? token;

  final _client = HttpClient();

  /// How long the server may be silent.
  static const patience = Duration(seconds: 30);

  /// The most an answer in JSON may have. Everyone's own music is far below it.
  static const _largestJson = 32 * 1024 * 1024;

  /// The most a file may have: what a notenwart takes at most.
  static const _largestFile = 256 * 1024 * 1024;

  /// Asks and reads the answer, JSON, with [read].
  Future<T> json<T>(
    String method,
    String path,
    T Function(Object? json) read, {
    Map<String, Object?> query = const {},
    Object? body,
  }) => _guarded(() async {
    final answer = await _send(method, path, query, body);
    if (!_isJson(answer)) throw await _drop(answer, const NoAnswer(Trouble.stranger));
    final json = jsonDecode(utf8.decode(await _read(answer, _largestJson)));
    try {
      return read(json);
    } on TypeError {
      // JSON, but not what notenwart says.
      throw const NoAnswer(Trouble.stranger);
    }
  });

  /// Asks for something that has no answer but that it is done.
  Future<void> done(String method, String path, {Object? body}) => _guarded(() async {
    final answer = await _send(method, path, const {}, body);
    await answer.drain<void>().timeout(patience);
  });

  /// Asks for a file and hands it to what [to] makes once it comes. If anything goes wrong, nothing is left there.
  Future<void> file(
    String method,
    String path, {
    Map<String, Object?> query = const {},
    required String media,
    required Future<Receiver> Function() to,
  }) => _guarded(() async {
    final answer = await _send(method, path, query, null);
    if (answer.headers.contentType?.mimeType != media) {
      throw await _drop(answer, const NoAnswer(Trouble.stranger));
    }
    final Receiver out;
    try {
      out = await to();
    } on Object {
      unawaited(answer.listen(null).cancel());
      rethrow;
    }
    var whole = false;
    try {
      var size = 0;
      await for (final piece in answer.timeout(patience)) {
        size += piece.length;
        if (size > _largestFile) throw const NoAnswer(Trouble.stranger, 'too large');
        await out.take(piece);
      }
      await out.finish();
      whole = true;
    } finally {
      if (!whole) await out.giveUp();
    }
  });

  Future<HttpClientResponse> _send(String method, String path, Map<String, Object?> query, Object? body) async {
    final given = {
      for (final MapEntry(:key, :value) in query.entries)
        if (value != null) key: '$value',
    };
    // Paths come encoded.
    final url = server.resolve(given.isEmpty ? path : '$path?${Uri(queryParameters: given).query}');
    // Closed while something asked one thing after the other: signed out, say. Dart's client takes that for a mistake.
    if (_closed) throw const NoAnswer(Trouble.unreachable, 'closed');
    final request = await _client.openUrl(method, url);
    request.followRedirects = false;
    request.headers.set(HttpHeaders.acceptHeader, '*/*');
    if (token case final token?) request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    if (body != null) {
      final bytes = utf8.encode(jsonEncode(body));
      request.headers.contentType = ContentType.json;
      request.contentLength = bytes.length;
      request.add(bytes);
    }
    final answer = await request.close().timeout(patience);
    final status = answer.statusCode;
    if (status >= 200 && status < 300) return answer;
    if (status >= 300 && status < 400) {
      throw await _drop(answer, NoAnswer(Trouble.moved, answer.headers.value(HttpHeaders.locationHeader)));
    }
    if (status >= 500) throw await _drop(answer, NoAnswer(Trouble.broken, '$status'));
    // Only what notenwart and kernoid say themselves counts as a no: files are deleted because of it. A proxy or a network
    // that wants a login of its own answers in HTML.
    if (!_isJson(answer)) throw await _drop(answer, NoAnswer(Trouble.stranger, '$status'));
    Object? said;
    try {
      said = jsonDecode(utf8.decode(await _read(answer, 1024 * 1024)));
    } on FormatException {
      throw NoAnswer(Trouble.stranger, '$status');
    }
    final code = switch (said) {
      {'code': final String code} => code,
      {'type': final String type} when type.startsWith(_problem) => type.substring(_problem.length),
      // kernoid's other problems (RFC 9457), and what its limits say.
      {'status': int()} || {'error': String()} => null,
      _ => throw NoAnswer(Trouble.stranger, '$status'),
    };
    final seconds = int.tryParse(answer.headers.value(HttpHeaders.retryAfterHeader) ?? '');
    throw Refused(
      status,
      code: code,
      wait: seconds == null ? null : Duration(seconds: seconds),
    );
  }

  static const _problem = 'urn:kernoid:problem:';

  static bool _isJson(HttpClientResponse answer) {
    final type = answer.headers.contentType;
    return type != null &&
        type.primaryType == 'application' &&
        (type.subType == 'json' || type.subType.endsWith('+json'));
  }

  /// Lets go of an answer nobody reads, and hands back why.
  static Future<Exception> _drop(HttpClientResponse answer, Exception why) async {
    unawaited(answer.listen(null).cancel());
    return why;
  }

  static Future<List<int>> _read(HttpClientResponse answer, int largest) async {
    final bytes = BytesBuilder(copy: false);
    await for (final piece in answer.timeout(patience)) {
      bytes.add(piece);
      if (bytes.length > largest) throw const NoAnswer(Trouble.stranger, 'too large');
    }
    return bytes.takeBytes();
  }

  /// What the system says about connections, in the app's words.
  static Future<T> _guarded<T>(Future<T> Function() work) async {
    try {
      return await work();
    } on TlsException catch (error) {
      throw NoAnswer(Trouble.certificate, error.message);
    } on SocketException catch (error) {
      throw NoAnswer(Trouble.unreachable, error.message);
    } on HttpException catch (error) {
      throw NoAnswer(Trouble.unreachable, error.message);
    } on OSError catch (error) {
      // Dart's client says it so when the other side goes at the very moment of connecting.
      throw NoAnswer(Trouble.unreachable, error.message);
    } on TimeoutException {
      throw const NoAnswer(Trouble.unreachable, 'timeout');
    } on FormatException {
      throw const NoAnswer(Trouble.stranger);
    }
  }

  bool _closed = false;

  void close() {
    _closed = true;
    _client.close(force: true);
  }
}
