import AppKit
import Combine
import SwiftUI

struct StatusContent: Equatable {
  let icon: String
  let title: String
  let description: String
  let width: CGFloat
  let network: NetworkLines?

  init(module: MonitorModule, compact: Bool, alerts: Bool, reading: PulseReading?) {
    if let metric = module.singleMetric {
      let warning = alerts && (reading?.value(metric) ?? 0) >= 81
      icon = warning ? "exclamationmark.triangle.fill" : metric.display.icon
      let value = reading?.label(metric) ?? "…"
      description = metric.display.name + " " + value
      title = compact ? "" : value
      width = compact ? 32 : 74
      network = nil
    } else {
      let lines = NetworkLines(reading)
      icon = "arrow.up.arrow.down"
      description = Copy.upload + " " + lines.top + "\n" + Copy.download + " " + lines.bottom
      title = ""
      width = compact ? 32 : 116
      network = compact ? nil : lines
    }
  }
}

@MainActor
final class StatusController: NSObject, NSPopoverDelegate {
  private(set) var items: [MonitorModule: NSStatusItem] = [:]
  let popover = NSPopover()
  private let meter: Meter
  private let defaults: UserDefaults
  private var updates: AnyCancellable?
  private var preferences: AnyCancellable?
  private var previous: [MonitorModule: StatusContent] = [:]

  init(meter: Meter, defaults: UserDefaults = .standard) {
    self.meter = meter
    self.defaults = defaults
    super.init()
    migrateSettingsIfNeeded()
    defaults.register(defaults: [Preference.alerts: true])
    popover.behavior = .transient
    popover.delegate = self
    reconcileItems()
    updates = meter.$samples.sink { [weak self] samples in
      self?.refresh(samples.last)
    }
    preferences = NotificationCenter.default.publisher(
      for: UserDefaults.didChangeNotification, object: defaults
    )
    .receive(on: DispatchQueue.main)
    .sink { [weak self] _ in
      guard let self else { return }
      self.reconcileItems()
      self.refresh(self.meter.samples.last)
    }
  }

  private func migrateSettingsIfNeeded() {
    guard defaults.object(forKey: Preference.modules) == nil else { return }
    let oldValue = defaults.object(forKey: Preference.metric) as? Int ?? MonitorModule.cpu.rawValue
    defaults.set(
      ModuleSelection.migrateSingleSelection(oldValue).rawValue, forKey: Preference.modules)
  }

  private var selection: ModuleSelection {
    let stored = ModuleSelection(rawValue: defaults.integer(forKey: Preference.modules))
    let valid = stored.intersection(.all)
    return valid.isEmpty ? .cpu : valid
  }

  private func reconcileItems() {
    let selected = Set(selection.modules)
    for module in MonitorModule.allCases where !selected.contains(module) {
      if let item = items.removeValue(forKey: module) {
        NSStatusBar.system.removeStatusItem(item)
      }
      previous.removeValue(forKey: module)
    }
    for module in MonitorModule.allCases where selected.contains(module) && items[module] == nil {
      let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
      item.button?.target = self
      item.button?.action = #selector(togglePanel(_:))
      item.button?.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
      item.button?.imagePosition = .imageLeading
      items[module] = item
    }
  }

  private func refresh(_ reading: PulseReading?) {
    let compact = defaults.bool(forKey: Preference.compact)
    let alerts = defaults.bool(forKey: Preference.alerts)
    for module in selection.modules {
      guard let item = items[module] else { continue }
      apply(
        StatusContent(module: module, compact: compact, alerts: alerts, reading: reading),
        to: item,
        module: module)
    }
  }

  private func apply(_ content: StatusContent, to item: NSStatusItem, module: MonitorModule) {
    guard content != previous[module], let button = item.button else { return }
    if let network = content.network {
      button.image = network.image()
    } else if content.icon != previous[module]?.icon || previous[module]?.network != nil {
      button.image = NSImage(systemSymbolName: content.icon, accessibilityDescription: nil)
    }
    if content.title != previous[module]?.title { button.title = content.title }
    if content.width != previous[module]?.width {
      item.length = content.width
      button.imagePosition = content.title.isEmpty ? .imageOnly : .imageLeading
    }
    button.toolTip = content.description
    button.setAccessibilityLabel(content.description)
    previous[module] = content
  }

  @objc func togglePanel(_ sender: Any?) {
    if popover.isShown {
      popover.performClose(nil)
      return
    }
    guard let button = sender as? NSStatusBarButton ?? items.values.first?.button else { return }
    let host = NSHostingController(rootView: Panel(meter: meter).defaultAppStorage(defaults))
    popover.contentViewController = host
    popover.contentSize = host.view.fittingSize
    popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
  }

  func popoverDidClose(_ notification: Notification) {
    popover.contentViewController = nil
  }
}
