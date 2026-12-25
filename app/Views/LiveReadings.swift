import SwiftUI

struct LiveReadings: View {
  @ObservedObject var meter: Meter
  @AppStorage(Preference.alerts) var alerts = true
  var body: some View {
    if let current = meter.samples.last {
      ForEach(MonitorModule.allCases.compactMap(\.singleMetric), id: \.self) { metric in
        MetricRow(metric: metric, current: current, samples: meter.samples)
      }
      NetworkModule(current: current, samples: meter.samples)
      Divider()
      Details(reading: current)
      let v = current
      if v.diskTotal > 0 {
        HStack {
          Label(Copy.disk, systemImage: "internaldrive")
          Spacer()
          Text(String(format: Copy.space, v.diskFree / 1e9, v.diskTotal / 1e9))
            .monospacedDigit()
        }
        ProgressView(value: min(1, max(0, 1 - v.diskFree / v.diskTotal))).tint(
          alerts && v.diskFree < 1e10 ? .orange : .teal)
      }
    } else {
      Text(Copy.loading)
    }
  }
}
