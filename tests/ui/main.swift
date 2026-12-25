import SwiftUI

// Exercise a real AppKit control without granting accessibility access or
// changing the user's application preferences.
@MainActor func segments(in view: NSView) -> NSSegmentedControl? {
  if let control = view as? NSSegmentedControl { return control }
  for child in view.subviews {
    if let control = segments(in: child) { return control }
  }
  return nil
}

let app = NSApplication.shared
let meter = Meter()
let suite = "PulseletTest-\(UUID())"
guard let storage = UserDefaults(suiteName: suite) else { fatalError("Missing test defaults") }
defer { storage.removePersistentDomain(forName: suite) }
let view = NSHostingView(rootView: Panel(meter: meter).defaultAppStorage(storage))
let window = NSWindow(
  contentRect: NSRect(x: 0, y: 0, width: 360, height: 460),
  styleMask: .borderless, backing: .buffered, defer: false)
window.contentView = view
window.alphaValue = 0
window.orderFrontRegardless()
RunLoop.main.run(until: Date().addingTimeInterval(1))
guard let control = segments(in: view) else { fatalError("Missing interval picker") }
precondition(control.segmentCount == Sampling.intervals.count)
for index in Sampling.intervals.indices.reversed() {
  control.selectedSegment = index
  precondition(control.sendAction(control.action, to: control.target))
  let before = meter.samples.count
  let deadline = Date().addingTimeInterval(12)
  while meter.samples.count < before + 2 && Date() < deadline {
    RunLoop.main.run(until: Date().addingTimeInterval(0.1))
  }
  precondition(meter.samples.count >= before + 2, "Sampling stalled")
  precondition(segments(in: view) === control, "Refresh replaced interval control")
  precondition(control.selectedSegment == index)
  precondition(storage.integer(forKey: Preference.interval) == Sampling.intervals[index])
}
print("Interval picker survived six live updates")
