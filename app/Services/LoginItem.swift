import Combine
import ServiceManagement

@MainActor
final class LoginItem: ObservableObject {
  @Published var login = SMAppService.mainApp.status == .enabled
  @Published var problem = ""
  func setLogin(_ on: Bool) {
    do {
      if on {
        try SMAppService.mainApp.register()
      } else {
        try SMAppService.mainApp.unregister()
      }
      login = SMAppService.mainApp.status == .enabled
      problem = on && !login ? Copy.loginHelp : ""
    } catch { problem = error.localizedDescription }
  }
}
