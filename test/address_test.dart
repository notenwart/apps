// SPDX-License-Identifier: MIT
import 'package:flutter_test/flutter_test.dart';
import 'package:notenwart/api/address.dart';

void main() {
  test('takes what people type for a server', () {
    for (final (typed, server) in [
      ('noten.example.org', 'https://noten.example.org'),
      (' https://noten.example.org/notenwart/#/music ', 'https://noten.example.org'),
      ('noten.example.org:8443', 'https://noten.example.org:8443'),
      ('http://localhost:8080', 'http://localhost:8080'),
      ('http://notenwart.localhost:18190', 'http://notenwart.localhost:18190'),
      ('http://127.0.0.1:8080/', 'http://127.0.0.1:8080'),
      ('http://[::1]:8080', 'http://[::1]:8080'),
    ]) {
      expect('${serverAddress(typed)}', server, reason: typed);
    }
  });

  test('plain HTTP goes nowhere but to this device', () {
    for (final typed in [
      'http://noten.example.org',
      'http://192.168.0.10',
      'http://localhost.example.org',
      'http://127.0.0.1.example.org',
      'http://somebody@localhost',
      'ftp://noten.example.org',
      'file:///etc/passwd',
      'https://',
      'two words',
      '',
    ]) {
      expect(serverAddress(typed), isNull, reason: typed);
    }
  });
}
