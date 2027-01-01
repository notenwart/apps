// SPDX-License-Identifier: MIT
// Signing in. A notenwart has kernoid built in, whose API – not notenwart's – makes sessions: these are its five calls,
// after kernoid's documentation (https://kernoid.dev/login/#sessions) and its API description, which is MIT.
//
// A program with kernoid in it takes kernoid's sessions alone, not the tokens apps get by its sign-in through the browser. So
// there is a password and a code here, and accounts that have only a passkey or another provider cannot sign in yet.

import 'transport.dart';

/// A session that was just made.
class NewSession {
  const NewSession({
    required this.token,
    required this.expiresAt,
    required this.account,
    required this.address,
    required this.name,
    this.device,
  });

  static NewSession fromJson(Object? json) {
    final session = json! as Map<String, Object?>;
    final account = session['account']! as Map<String, Object?>;
    return NewSession(
      token: session['token']! as String,
      expiresAt: DateTime.parse(session['expires_at']! as String),
      account: account['id']! as String,
      address: account['address']! as String,
      name: account['display_name']! as String,
      device: session['device_token'] as String?,
    );
  }

  final String token;
  final DateTime expiresAt;

  /// The account's id.
  final String account;
  final String address;
  final String name;

  /// Says at the next sign-in that this device is known, so that others' wrong passwords do not lock it out.
  final String? device;
}

/// What a session still needs before it reaches anything.
enum Needs {
  nothing,

  /// A code of an authenticator app, or a recovery code.
  code,

  /// A passkey, which this app cannot ask for.
  passkey,

  /// A second factor, which the organisation asks for and the account does not have yet.
  setUp,
}

class Sessions {
  const Sessions(this.transport);

  final Transport transport;

  /// How long a session lasts: the longest kernoid gives. Whoever keeps parts on a device wants to find them there.
  static const lifetime = Duration(days: 30);

  Future<NewSession> make({required String address, required String password, String? device}) => transport.json(
    'POST',
    '/v1/sessions',
    NewSession.fromJson,
    body: {'address': address, 'password': password, 'lifetime_seconds': lifetime.inSeconds, 'device_token': ?device},
  );

  Future<Needs> needs() => transport.json('GET', '/v1/account/factors', (json) {
    final factors = json! as Map<String, Object?>;
    if (!(factors['needed']! as bool)) return Needs.nothing;
    if (factors['totp']! as bool || factors['recovery_codes_left']! as int > 0) return Needs.code;
    return factors['passkeys']! as int > 0 ? Needs.passkey : Needs.setUp;
  });

  /// Six digits are a code of the authenticator app, anything else is a recovery code.
  Future<void> code(String typed) {
    final code = typed.replaceAll(RegExp(r'\s'), '');
    final kind = RegExp(r'^\d{6}$').hasMatch(code) ? 'totp' : 'recovery';
    return transport.done('POST', '/v1/sessions/current/$kind', body: {'code': code});
  }

  Future<void> end() => transport.done('DELETE', '/v1/sessions/current');
}
