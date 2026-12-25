import AppKit
import Combine
import SwiftUI

struct StatusContent: Equatable {
  let icon: String
  let title: String
  let description: String
  let width: CGFloat

  init(metric: Metric, compact: Bool, alerts: Bool, reading: PulseReading?) {
    let warning = alerts && metric.percentage && (reading?.value(metric) ?? 0) >= 81
    icon = warning ? "exclamationmark.triangle.fill" : metric.display.icon
    let value = reading?.label(metric) ?? "…"
    description = metric.display.name + " " + value
    title = compact ? "" : value
    width = compact ? 32 : (metric.percentage ? 74 : 116)
  }
}

@MainActor
final class StatusController: NSObject, NSPopoverDelegate {
  let item = NSStatusBar.system.statusItem(withLength: 74)
  let popover = NSPopover()
  private let meter: Meter
  private let defaults: UserDefaults
  private var updates: AnyCancellable?
  private var preferences: AnyCancellable?
  private var previous: StatusContent?

  init(meter: Meter, defaults: UserDefaults = .standard) {
    self.meter = meter
    self.defaults = defaults
    super.init()
    defaults.register(defaults: [Preference.alerts: true])
    popover.behavior = .transient
    popover.delegate = self
    item.button?.target = self
    item.button?.action = #selector(togglePanel)
    item.button?.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
    item.button?.imagePosition = .imageLeading
    updates = meter.$samples.sink { [weak self] samples in
      self?.refresh(samples.last)
    }
    preferences = NotificationCenter.default.publisher(
      for: UserDefaults.didChangeNotification, object: defaults
    )
    .receive(on: DispatchQueue.main)
    .sink { [weak self] _ in
      guard let self else { return }
      self.refresh(self.meter.samples.last)
    }
  }

  private func refresh(_ reading: PulseReading?) {
    let metric = Metric(rawValue: defaults.integer(forKey: Preference.metric)) ?? .cpu
    apply(
      StatusContent(
        metric: metric, compact: defaults.bool(forKey: Preference.compact),
        alerts: defaults.bool(forKey: Preference.alerts), reading: reading))
  }

  // Keep the status item and the presentation hierarchy alive across samples.
  func apply(_ content: StatusContent) {
    guard content != previous, let button = item.button else { return }
    if content.icon != previous?.icon {
      button.image = NSImage(systemSymbolName: content.icon, accessibilityDescription: nil)
    }
    if content.title != previous?.title { button.title = content.title }
    if content.width != previous?.width {
      item.length = content.width
      button.imagePosition = content.title.isEmpty ? .imageOnly : .imageLeading
    }
    button.toolTip = content.description
    button.setAccessibilityLabel(content.description)
    previous = content
  }

  @objc func togglePanel() {
    if popover.isShown {
      popover.performClose(nil)
      return
    }
    guard let button = item.button else { return }
    let host = NSHostingController(rootView: Panel(meter: meter).defaultAppStorage(defaults))
    popover.contentViewController = host
    // AppKit anchors using the initial size. A zero-sized host can grow offscreen.
    popover.contentSize = host.view.fittingSize
    popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
  }

  func popoverDidClose(_ notification: Notification) {
    // No charts or view subscriptions while the popover is closed.
    popover.contentViewController = nil
  }
}
