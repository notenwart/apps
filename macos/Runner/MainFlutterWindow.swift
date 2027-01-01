// SPDX-License-Identifier: MIT
import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  /// Keeps the screen on while music is open (lib/app/screen.dart).
  private var playing: NSObjectProtocol?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)
    self.contentMinSize = NSSize(width: 360, height: 480)

    RegisterGeneratedPlugins(registry: flutterViewController)

    FlutterMethodChannel(name: "app.notenwart/screen", binaryMessenger: flutterViewController.engine.binaryMessenger)
      .setMethodCallHandler { [weak self] call, result in
        guard let self, let on = call.arguments as? Bool else { return result(FlutterMethodNotImplemented) }
        switch call.method {
        case "full":
          if self.styleMask.contains(.fullScreen) != on { self.toggleFullScreen(nil) }
        case "stayOn":
          if on, self.playing == nil {
            self.playing = ProcessInfo.processInfo.beginActivity(
              options: [.idleDisplaySleepDisabled, .userInitiated], reason: "Sheet music is open")
          } else if !on, let playing = self.playing {
            ProcessInfo.processInfo.endActivity(playing)
            self.playing = nil
          }
        default:
          return result(FlutterMethodNotImplemented)
        }
        result(nil)
      }

    super.awakeFromNib()
  }
}
