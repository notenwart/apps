// SPDX-License-Identifier: MIT
import 'dart:io' show Platform;

import 'package:flutter/services.dart';

/// The screen while somebody plays: nothing but the music on it, and it does not go dark. The systems' own calls, in a few
/// lines beside each runner (`Screen` there); kernoid's app kit has none yet.
abstract final class PlayingScreen {
  static const _channel = MethodChannel('app.notenwart/screen');

  /// Whether the person chooses full screen. Phones and tablets always show music in it. OPEN: on Linux and Windows the
  /// window has to be made large by the desktop's own means.
  static bool get canChoose => Platform.isMacOS;

  /// Keeps the screen on, or lets it go dark again. OPEN: not on Linux and Windows.
  static Future<void> stayOn(bool on) => _ask('stayOn', on);

  static Future<void> full(bool on) async {
    if (Platform.isAndroid || Platform.isIOS) {
      await SystemChrome.setEnabledSystemUIMode(on ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
    } else {
      await _ask('full', on);
    }
  }

  static Future<void> _ask(String what, bool on) async {
    try {
      await _channel.invokeMethod<void>(what, on);
    } on MissingPluginException {
      // A test, or a system without it.
    } on PlatformException {
      // The music is there all the same.
    }
  }
}
