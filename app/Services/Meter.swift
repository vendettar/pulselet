import Combine
import Foundation
import ServiceManagement

@MainActor
final class Meter: ObservableObject {
  @Published var login = SMAppService.mainApp.status == .enabled
  @Published var problem = ""
  @Published var samples: [PulseReading] = []
  init() {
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
  func setLogin(_ on: Bool) {
    do {
      if on {
        try SMAppService.mainApp.register()
      } else {
        try SMAppService.mainApp.unregister()
      }
      login = SMAppService.mainApp.status == .enabled
      problem = on && !login ? "请在系统设置中允许登录项" : ""
    } catch { problem = error.localizedDescription }
  }
}
