// SPDX-License-Identifier: MIT
import 'package:kernoid_bridge/kernoid_bridge.dart';
import 'package:kernoid_shell/app/appearance.dart';
import 'package:kernoid_ui/ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app.dart';
import 'app/local.dart';
import 'app/model.dart';

/// notenwart's desktop and mobile app: one's own parts, from one's own server.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadKernoid(library: 'notenwart_bridge');
  await Appearance.load();
  final root = await getApplicationSupportDirectory();
  runApp(NotenwartApp(model: AppModel(root, local: LocalMusic.here(root))..start()));
}
