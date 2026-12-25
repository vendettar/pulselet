import SwiftUI

struct MetricRow: View {
  let metric: Metric
  let current: PulseReading
  let samples: [PulseReading]
  var body: some View {
    HStack(spacing: 10) {
      Image(systemName: metric.display.icon).foregroundColor(metric.display.color).frame(width: 18)
      Text(metric.display.name).frame(width: 36, alignment: .leading)
      let points = samples.map { $0.value(metric) }
      Trend(
        data: points, color: metric.display.color,
        scale: metric.percentage ? 100 : max(1000, points.max() ?? 0)
      ).frame(height: 30)
      Text(current.label(metric)).font(.system(size: 14, weight: .semibold, design: .rounded))
        .monospacedDigit().frame(width: 99, alignment: .trailing)
    }
  }
}
