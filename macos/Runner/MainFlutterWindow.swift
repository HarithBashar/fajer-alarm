import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = NSRect(x: frame.minX, y: frame.minY, width: 1000, height: 720)
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    FajerNative.register(with: flutterViewController.registrar(forPlugin: "FajerNative"))

    titlebarAppearsTransparent = true
    titleVisibility = .hidden
    styleMask.insert(.fullSizeContentView)
    minSize = NSSize(width: 760, height: 560)

    super.awakeFromNib()
  }
}
