import SwiftUI

struct SettingsBar: View {
  @StateObject private var loginItem = LoginItem()
  @AppStorage(Preference.metric) var metric = Metric.cpu
  @AppStorage(Preference.compact) var compact = false
  @AppStorage(Preference.alerts) var alerts = true
  var body: some View {
    if !loginItem.problem.isEmpty { Text(loginItem.problem).foregroundStyle(.orange) }
    HStack {
      Menu {
        Picker(Copy.metric, selection: $metric) {
          ForEach(Metric.allCases, id: \.self) { Text($0.display.name).tag($0) }
        }
        Toggle(Copy.iconOnly, isOn: $compact)
        Toggle(Copy.alerts, isOn: $alerts)
        Toggle(
          Copy.login,
          isOn: Binding(
            get: { loginItem.login },
            set: loginItem.setLogin))
      } label: {
        Label(Copy.settings, systemImage: "gearshape")
      }.fixedSize()
      Spacer()
      Button(Copy.activity) {
        NSWorkspace.shared.open(
          URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app"))
      }
      Button(Copy.quit) { NSApp.terminate(nil) }
    }.controlSize(.small)
  }
}
