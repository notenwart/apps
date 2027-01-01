// SPDX-License-Identifier: MIT
// The app without the banner that Flutter puts on debug builds, which are the only ones for the simulator: for pictures.
//
//   flutter build ios --simulator --debug -t tool/pictures.dart
import 'package:flutter/widgets.dart';
import 'package:notenwart/main.dart' as app;

Future<void> main() {
  WidgetsApp.debugAllowBannerOverride = false;
  return app.main();
}
