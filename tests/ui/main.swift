import SwiftUI

@MainActor func segments(in view: NSView, count: Int) -> NSSegmentedControl? {
  if let control = view as? NSSegmentedControl, control.segmentCount == count { return control }
  for child in view.subviews {
    if let control = segments(in: child, count: count) { return control }
  }
  return nil
}

@MainActor func waitForSamples(_ meter: Meter) {
  let before = meter.samples.count
  let deadline = Date().addingTimeInterval(12)
  while meter.samples.count < before + 2 && Date() < deadline {
    RunLoop.main.run(until: Date().addingTimeInterval(0.1))
  }
  precondition(meter.samples.count >= before + 2, "Sampling stalled")
}

@MainActor func verifyPosition(_ status: StatusController, module: MonitorModule) {
  guard let button = status.items[module]?.button, let anchor = button.window,
    let view = status.popover.contentViewController?.view, let panel = view.window,
    let screen = anchor.screen
  else { fatalError("Missing status or panel window") }
  let bar = anchor.convertToScreen(button.convert(button.bounds, to: nil))
  let content = panel.convertToScreen(view.convert(view.bounds, to: nil))
  let gap = bar.minY - content.maxY
  precondition(content.height > 0 && gap >= -1 && gap <= 32)
  precondition(content.minX <= bar.midX && content.maxX >= bar.midX)
  precondition(screen.frame.contains(content))
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
app.finishLaunching()
let meter = Meter()
let suite = "PulseletTest-\(UUID())"
guard let storage = UserDefaults(suiteName: suite) else { fatalError("Missing test defaults") }
defer { storage.removePersistentDomain(forName: suite) }
storage.set(ModuleSelection.all.rawValue, forKey: Preference.modules)
let status = StatusController(meter: meter, defaults: storage)
precondition(status.items.count == MonitorModule.allCases.count)
let expectedWidths: [MonitorModule: CGFloat] = [
  .cpu: 74, .memory: 74, .gpu: 74, .network: 116,
]
for (module, width) in expectedWidths {
  precondition(status.items[module]?.length == width)
}

meter.start()
RunLoop.main.run(until: Date().addingTimeInterval(0.8))
status.popover.animates = false
status.togglePanel(status.items[.network]?.button)
RunLoop.main.run(until: Date().addingTimeInterval(0.2))
verifyPosition(status, module: .network)
guard let view = status.popover.contentViewController?.view,
  let interval = segments(in: view, count: Sampling.intervals.count)
else { fatalError("Missing interval control") }

for index in Sampling.intervals.indices.reversed() {
  interval.selectedSegment = index
  precondition(interval.sendAction(interval.action, to: interval.target))
  waitForSamples(meter)
  verifyPosition(status, module: .network)
  precondition(status.popover.contentViewController?.view === view)
  precondition(interval.selectedSegment == index)
  precondition(status.items.count == MonitorModule.allCases.count)
  precondition(status.items[.network]?.length == 116)
}
status.togglePanel(status.items[.network]?.button)
precondition(!status.popover.isShown)
print("Four module items and interval selection survived live updates")
