enum Preference {
  static let interval = "interval"
  static let alerts = "alerts"
  static let compact = "compact"
  static let metric = "metric"
}

enum Sampling {
  static let capacity = 60
  static let intervals = [1, 2, 5]
  static func interval(_ value: Int) -> Int {
    intervals.contains(value) ? value : 1
  }
}
