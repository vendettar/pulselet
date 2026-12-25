import AppKit

@main
@MainActor
final class Pulselet: NSObject, NSApplicationDelegate {
  private var controller: StatusController?

  static func main() {
    let app = NSApplication.shared
    let delegate = Pulselet()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    withExtendedLifetime(delegate) { app.run() }
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    let meter = Meter()
    controller = StatusController(meter: meter)
    meter.start()
  }
}
