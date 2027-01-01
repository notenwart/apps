// SPDX-License-Identifier: MIT

/// The origin of the server someone names: `https://` unless they say otherwise, whatever page of it they copied. `null` for
/// what is no address, and for one that would send a password unencrypted over a network: plain HTTP is for this device alone.
Uri? serverAddress(String typed) {
  final text = typed.trim();
  if (text.isEmpty || text.contains(RegExp(r'\s'))) return null;
  final url = Uri.tryParse(text.contains('://') ? text : 'https://$text');
  if (url == null || url.host.isEmpty || url.userInfo.isNotEmpty) return null;
  if (!url.isScheme('https') && !(url.isScheme('http') && isThisDevice(url.host))) return null;
  return Uri(scheme: url.scheme, host: url.host, port: url.hasPort ? url.port : null);
}

/// Whether a host is the device itself: `localhost` with what is below it, and the loopback addresses.
bool isThisDevice(String host) =>
    host == 'localhost' ||
    host.endsWith('.localhost') ||
    host == '::1' ||
    RegExp(r'^127(\.\d{1,3}){3}$').hasMatch(host);
