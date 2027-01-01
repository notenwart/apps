// SPDX-License-Identifier: MIT
package app.notenwart.notenwart

import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Keeps the screen on while music is open (lib/app/screen.dart). Full screen is Flutter's own there.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.notenwart/screen")
            .setMethodCallHandler { call, result ->
                if (call.method != "stayOn") return@setMethodCallHandler result.notImplemented()
                if (call.arguments == true) {
                    window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                } else {
                    window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                }
                result.success(null)
            }
    }
}
