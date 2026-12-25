import Foundation

func speed(_ n: Double) -> String {
  if n >= 1e6 { return String(format: "%.1f MB/s", n / 1e6) }
  return String(format: "%.0f KB/s", n / 1000)
}

enum Metric: Int, CaseIterable {
  case cpu = 0
  case memory = 1
  case gpu = 2
  case download = 3
  case upload = 4

  var percentage: Bool { self != .download && self != .upload }
}

extension PulseReading {
  func value(_ metric: Metric) -> Double {
    switch metric {
    case .cpu: cpu
    case .memory: memoryTotal > 0 ? memoryUsed * 100 / memoryTotal : -1
    case .gpu: gpu
    case .download: download
    case .upload: upload
    }
  }

  func label(_ metric: Metric) -> String {
    let n = value(metric)
    guard n.isFinite, n >= 0 else { return "—" }
    return metric.percentage ? String(format: "%.0f%%", n) : speed(n)
  }
}
