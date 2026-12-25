import SwiftUI

struct SettingsBar: View {
  @StateObject private var loginItem = LoginItem()
  @AppStorage(Preference.metric) var metric = MonitorModule.cpu
  @AppStorage(Preference.compact) var compact = false
  @AppStorage(Preference.alerts) var alerts = true

  var body: some View {
    VStack(spacing: 12) {
      Picker(Copy.metric, selection: $metric) {
        ForEach(MonitorModule.allCases, id: \.self) {
          Text($0.singleMetric?.display.name ?? Copy.network).tag($0)
        }
      }.pickerStyle(.segmented)
      HStack {
        Toggle(Copy.iconOnly, isOn: $compact)
        Spacer()
        Toggle(Copy.alerts, isOn: $alerts)
        Spacer()
        Toggle(
          Copy.login,
          isOn: Binding(get: { loginItem.login }, set: { enabled in loginItem.setLogin(enabled) }))
      }.toggleStyle(.checkbox)
      if !loginItem.problem.isEmpty { Text(loginItem.problem).foregroundStyle(.orange) }
      HStack {
        Button(Copy.activity) {
          NSWorkspace.shared.open(
            URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app"))
        }
        Spacer()
        Button(Copy.quit) { NSApp.terminate(nil) }
      }
    }.controlSize(.small)
  }
}
