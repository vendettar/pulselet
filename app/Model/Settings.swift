enum Preference {
  static let interval = "interval"
  static let alerts = "alerts"
  static let compact = "compact"
  static let metric = "metric"
  static let modules = "modules"
}

struct ModuleSelection: OptionSet {
  let rawValue: Int

  static let cpu = Self(rawValue: 1 << MonitorModule.cpu.rawValue)
  static let memory = Self(rawValue: 1 << MonitorModule.memory.rawValue)
  static let gpu = Self(rawValue: 1 << MonitorModule.gpu.rawValue)
  static let network = Self(rawValue: 1 << MonitorModule.network.rawValue)
  static let all: Self = [.cpu, .memory, .gpu, .network]

  func contains(_ module: MonitorModule) -> Bool {
    contains(Self(rawValue: 1 << module.rawValue))
  }

  mutating func set(_ module: MonitorModule, enabled: Bool) {
    let value = Self(rawValue: 1 << module.rawValue)
    if enabled { insert(value) } else { remove(value) }
  }
}

enum Sampling {
  static let capacity = 60
  static let intervals = [1, 2, 5]
  static func interval(_ value: Int) -> Int {
    intervals.contains(value) ? value : 1
  }
}
