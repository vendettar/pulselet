import Combine
import Foundation

@MainActor
final class Meter: ObservableObject {
  @Published private(set) var samples: [PulseReading] = []
  private var started = false

  func start() {
    guard !started else { return }
    started = true
    Thread.detachNewThread { [weak self] in
      _ = pulse_read()
      Thread.sleep(forTimeInterval: 0.5)
      while self != nil {
        let reading = pulse_read()
        DispatchQueue.main.async { [weak self] in
          guard let self else { return }
          self.samples = Array(self.samples.suffix(Sampling.capacity - 1)) + [reading]
        }
        Thread.sleep(
          forTimeInterval: Double(
            Sampling.interval(UserDefaults.standard.integer(forKey: Preference.interval))))
      }
    }
  }
}
