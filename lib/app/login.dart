// SPDX-License-Identifier: MIT
import 'dart:convert';

import 'package:kernoid_shell/kernoid_shell.dart' show KeyStore;

import '../api/sessions.dart';

/// Who is signed in where. Kept in the system's key store and nowhere else, since it has the session in it.
class Login {
  const Login({
    required this.server,
    required this.account,
    required this.address,
    required this.name,
    required this.expiresAt,
    this.token,
    this.device,
    this.key,
    this.local = false,
  });

  Login.of(Uri server, NewSession session, {String? key, bool local = false})
    : this(
        server: server,
        account: session.account,
        address: session.address,
        name: session.name,
        expiresAt: session.expiresAt,
        token: session.token,
        device: session.device,
        key: key,
        local: local,
      );

  factory Login.fromJson(Map<String, Object?> json) => Login(
    server: Uri.parse(json['server']! as String),
    account: json['account']! as String,
    address: json['address']! as String,
    name: json['name']! as String,
    expiresAt: DateTime.parse(json['expires_at']! as String),
    token: json['token'] as String?,
    device: json['device'] as String?,
    key: json['key'] as String?,
    local: json['local'] == true,
  );

  final Uri server;

  /// The account's id at the server.
  final String account;

  /// What they sign in with.
  final String address;
  final String name;
  final DateTime expiresAt;

  /// The session. `null` once it has ended: the rest stays, so that the same person has less to type.
  final String? token;

  /// kernoid's token for this device ([NewSession.device]).
  final String? device;

  /// Opens what this login keeps on the device. It goes with the session: whatever of the files is still somewhere then, in a
  /// copy of the disk, say, nobody can read.
  final String? key;

  /// The server is a program on this computer that the app starts (`local.dart`).
  final bool local;

  Login ended() => Login(
    server: server,
    account: account,
    address: address,
    name: name,
    expiresAt: expiresAt,
    device: device,
    local: local,
  );

  Login withKey(String key) => Login(
    server: server,
    account: account,
    address: address,
    name: name,
    expiresAt: expiresAt,
    token: token,
    device: device,
    key: key,
    local: local,
  );

  Map<String, Object?> toJson() => {
    'server': '$server',
    'account': account,
    'address': address,
    'name': name,
    'expires_at': expiresAt.toUtc().toIso8601String(),
    'token': ?token,
    'device': ?device,
    'key': ?key,
    if (local) 'local': true,
  };

  /// The integration test keeps its login apart, so that it never touches the one of somebody who uses the app on the same
  /// machine.
  static const _key = bool.fromEnvironment('NOTENWART_TEST') ? 'notenwart.login.test' : 'notenwart.login';

  /// The login that was kept, `null` without one. Throws if the key store does not open.
  static Future<Login?> read() async {
    final kept = await KeyStore.instance.read(key: _key);
    if (kept == null) return null;
    try {
      return Login.fromJson(jsonDecode(kept) as Map<String, Object?>);
    } on Object {
      // Of another version: as if nobody were signed in.
      return null;
    }
  }

  Future<void> keep() => KeyStore.instance.write(key: _key, value: jsonEncode(toJson()));

  static Future<void> forget() => KeyStore.instance.delete(key: _key);
}
