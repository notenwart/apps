// SPDX-License-Identifier: MIT
// Builds notenwart's native library into the app (kernoid's KPR 0008, 21).
import 'package:kernoid_bridge/build.dart';

void main(List<String> args) => buildRustLibrary(args, crate: '../rust', library: 'notenwart_bridge');
