import SwiftUI

struct NetworkModule: View {
  let current: PulseReading
  let samples: [PulseReading]

  var body: some View {
    VStack(spacing: 5) {
      HStack {
        Text(Copy.network).fontWeight(.semibold)
        Spacer()
        Text(Copy.traffic + "  " + current.trafficLabel).monospacedDigit().foregroundStyle(
          .secondary)
      }.font(.caption)
      MetricRow(metric: .upload, current: current, samples: samples)
      MetricRow(metric: .download, current: current, samples: samples)
    }.accessibilityElement(children: .contain)
  }
}
