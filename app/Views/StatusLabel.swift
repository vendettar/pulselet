import SwiftUI

struct StatusLabel: View {
  @ObservedObject var meter: Meter
  @AppStorage(Preference.metric) var metric = Metric.cpu
  @AppStorage(Preference.compact) var compact = false
  @AppStorage(Preference.alerts) var alerts = true
  var body: some View {
    let sample = meter.samples.last
    let warn = alerts && metric.percentage && (sample?.value(metric) ?? 0) >= 81
    Image(systemName: warn ? "exclamationmark.triangle.fill" : metric.display.icon)
    if !compact { Text(sample?.label(metric) ?? "…").monospacedDigit() }
  }
}
