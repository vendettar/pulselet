import SwiftUI

@MainActor func segments(in view: NSView, count: Int) -> NSSegmentedControl? {
  if let control = view as? NSSegmentedControl, control.segmentCount == count { return control }
  for child in view.subviews {
    if let control = segments(in: child, count: count) { return control }
  }
  return nil
}

@MainActor func choose(_ control: NSSegmentedControl, index: Int) {
  control.selectedSegment = index
  precondition(control.sendAction(control.action, to: control.target))
}

@MainActor func waitForSamples(_ meter: Meter) {
  let before = meter.samples.count
  let deadline = Date().addingTimeInterval(12)
  while meter.samples.count < before + 2 && Date() < deadline {
    RunLoop.main.run(until: Date().addingTimeInterval(0.1))
  }
  precondition(meter.samples.count >= before + 2, "Sampling stalled")
}

@MainActor func verifyPosition(_ status: StatusController) {
  guard let button = status.item.button, let anchor = button.window,
    let view = status.popover.contentViewController?.view, let panel = view.window,
    let screen = anchor.screen
  else { fatalError("Missing status or panel window") }
  let bar = anchor.convertToScreen(button.convert(button.bounds, to: nil))
  // Measure visible content, excluding the popover shadow and arrow.
  let content = panel.convertToScreen(view.convert(view.bounds, to: nil))
  let gap = bar.minY - content.maxY
  print("Anchor", bar, "content", content, "gap", gap)
  precondition(content.height > 0 && gap >= -1 && gap <= 32, "Panel detached from menu bar")
  precondition(content.minX <= bar.midX && content.maxX >= bar.midX)
  precondition(screen.frame.contains(content), "Panel outside the status item's screen")
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
app.finishLaunching()
let meter = Meter()
let suite = "PulseletTest-\(UUID())"
guard let storage = UserDefaults(suiteName: suite) else { fatalError("Missing test defaults") }
defer { storage.removePersistentDomain(forName: suite) }
storage.set(4, forKey: Preference.metric)
let status = StatusController(meter: meter, defaults: storage)
precondition(storage.integer(forKey: Preference.metric) == MonitorModule.network.rawValue)
let button = status.item.button
RunLoop.main.run(until: Date().addingTimeInterval(0.08))
var sample = PulseReading()
for value in [6.0, 10, 81, 100, 2] {
  sample.cpu = value
  status.apply(StatusContent(module: .cpu, compact: false, alerts: true, reading: sample))
  RunLoop.main.run(until: Date().addingTimeInterval(0.02))
  precondition(button?.bounds.width == 74)
  precondition(status.item.length == 74 && status.item.button === button)
  precondition(button?.title == sample.label(.cpu))
}
for value in [0.0, 1000, 1e6, 1e9] {
  sample.download = value
  status.apply(StatusContent(module: .network, compact: false, alerts: true, reading: sample))
  RunLoop.main.run(until: Date().addingTimeInterval(0.02))
  precondition(button?.image?.size.height == 20 && button?.title == "")
  precondition(status.item.length == 116 && button?.bounds.width == 116)
}
status.apply(StatusContent(module: .cpu, compact: true, alerts: true, reading: sample))
RunLoop.main.run(until: Date().addingTimeInterval(0.02))
precondition(button?.bounds.width == 32)
precondition(status.item.length == 32 && button?.title == "")
status.popover.animates = false
status.togglePanel()
RunLoop.main.run(until: Date().addingTimeInterval(0.15))
verifyPosition(status)
meter.start()
RunLoop.main.run(until: Date().addingTimeInterval(0.8))
verifyPosition(status)
status.togglePanel()
RunLoop.main.run(until: Date().addingTimeInterval(0.1))
status.togglePanel()
RunLoop.main.run(until: Date().addingTimeInterval(1))
guard let view = status.popover.contentViewController?.view,
  let interval = segments(in: view, count: Sampling.intervals.count),
  let metric = segments(in: view, count: MonitorModule.allCases.count)
else { fatalError("Missing live panel controls") }
verifyPosition(status)
for index in Sampling.intervals.indices.reversed() {
  let selection = [MonitorModule.cpu, .memory, .network][index]
  choose(interval, index: index)
  choose(metric, index: selection.rawValue)
  waitForSamples(meter)
  verifyPosition(status)
  precondition(status.popover.isShown && status.popover.contentViewController?.view === view)
  precondition(segments(in: view, count: Sampling.intervals.count) === interval)
  precondition(segments(in: view, count: MonitorModule.allCases.count) === metric)
  precondition(interval.selectedSegment == index)
  precondition(metric.selectedSegment == selection.rawValue)
  precondition(storage.integer(forKey: Preference.interval) == Sampling.intervals[index])
  precondition(storage.integer(forKey: Preference.metric) == selection.rawValue)
  let expected: CGFloat = selection != .network ? 74 : 116
  precondition(status.item.length == expected && button?.bounds.width == expected)
}
status.togglePanel()
precondition(!status.popover.isShown)
print("Status item and both pickers survived six live updates")
