import SwiftUI

struct Panel: View {
  @ObservedObject var meter: Meter
  @AppStorage(Preference.interval) var interval = 1
  @AppStorage(Preference.alerts) var alerts = true
  var body: some View {
    VStack(spacing: 16) {
      HStack {
        Image(systemName: "waveform.path.ecg").foregroundStyle(.teal)
        Text("Pulselet").font(.system(size: 17, weight: .bold, design: .rounded))
        Spacer()
        Text("每 \(Sampling.interval(interval)) 秒 · 最近 \(Sampling.capacity) 次").font(.caption)
          .foregroundStyle(.secondary)
      }
      if let current = meter.samples.last {
        ForEach(Metric.allCases, id: \.self) { metric in
          MetricRow(metric: metric, current: current, samples: meter.samples)
        }
        Divider()
        let v = current
        if v.diskTotal > 0 {
          HStack {
            Label("启动磁盘", systemImage: "internaldrive")
            Spacer()
            Text(String(format: "可用 %.1f / %.1f GB", v.diskFree / 1e9, v.diskTotal / 1e9))
              .monospacedDigit()
          }
          ProgressView(value: min(1, max(0, 1 - v.diskFree / v.diskTotal))).tint(
            alerts && v.diskFree < 1e10 ? .orange : .teal)
        }
      } else {
        Text("正在采样…")
      }
      if !meter.problem.isEmpty { Text(meter.problem).foregroundStyle(.orange) }
      SettingsBar(meter: meter)
    }.padding(20).frame(width: 360)
  }
}
