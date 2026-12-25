import SwiftUI

struct SettingsBar: View {
  @StateObject private var loginItem = LoginItem()
  @AppStorage(Preference.modules) private var moduleMask = ModuleSelection.cpu.rawValue
  @AppStorage(Preference.compact) var compact = false
  @AppStorage(Preference.alerts) var alerts = true

  var body: some View {
    VStack(spacing: 12) {
      VStack(alignment: .leading, spacing: 8) {
        Text(Copy.metric).font(.caption).foregroundStyle(.secondary)
        ForEach(MonitorModule.allCases, id: \.self) { module in
          Toggle(moduleTitle(module), isOn: moduleBinding(module))
        }
      }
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

  private func moduleBinding(_ module: MonitorModule) -> Binding<Bool> {
    Binding(
      get: { ModuleSelection(rawValue: moduleMask).contains(module) },
      set: { enabled in
        var selection = ModuleSelection(rawValue: moduleMask).intersection(.all)
        selection.set(module, enabled: enabled)
        moduleMask = selection.isEmpty ? module.selection.rawValue : selection.rawValue
      })
  }

  private func moduleTitle(_ module: MonitorModule) -> String {
    module.singleMetric?.display.name ?? Copy.network
  }
}
