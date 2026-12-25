import Foundation

func speed(_ n: Double) -> String {
  if n >= 1e9 { return String(format: "%.2f GB/s", n / 1e9) }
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

extension PulseReading {
  var uptimeLabel: String {
    let minutes = Int(uptime / 60)
    return String(format: Copy.duration, minutes / 1440, minutes / 60 % 24, minutes % 60)
  }

  var memoryLabel: String {
    String(format: "%.1f / %.1f GiB", memoryUsed / 1_073_741_824, memoryTotal / 1_073_741_824)
  }

  var swapLabel: String {
    String(format: "%.0f MiB", swapUsed / 1_048_576)
  }

  var trafficLabel: String {
    "↑ " + Self.volume(sent) + "   ↓ " + Self.volume(received)
  }

  static func volume(_ bytes: Double) -> String {
    if bytes >= 1e9 { return String(format: "%.2f GB", bytes / 1e9) }
    if bytes >= 1e6 { return String(format: "%.1f MB", bytes / 1e6) }
    return String(format: "%.0f KB", bytes / 1000)
  }
}

// Persisted values 3 and 4 used to select individual network directions.
enum MonitorModule: Int, CaseIterable {
  case cpu = 0
  case memory = 1
  case gpu = 2
  case network = 3

  var selection: ModuleSelection { ModuleSelection(rawValue: 1 << rawValue) }

  var singleMetric: Metric? {
    switch self {
    case .cpu: .cpu
    case .memory: .memory
    case .gpu: .gpu
    case .network: nil
    }
  }
}

extension ModuleSelection {
  var modules: [MonitorModule] {
    MonitorModule.allCases.filter(contains)
  }

  static func migrateSingleSelection(_ value: Int) -> Self {
    switch value {
    case 0: .cpu
    case 1: .memory
    case 2: .gpu
    case 3, 4: .network
    default: .cpu
    }
  }
}

struct NetworkLines: Equatable {
  let upload: String
  let download: String

  var top: String { "↑ " + upload }
  var bottom: String { "↓ " + download }

  init(_ reading: PulseReading?) {
    upload = reading?.label(.upload) ?? "…"
    download = reading?.label(.download) ?? "…"
  }
}
