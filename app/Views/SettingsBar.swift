import SwiftUI

struct SettingsBar: View {
  @ObservedObject var meter: Meter
  @AppStorage(Preference.interval) var interval = 1
  @AppStorage(Preference.metric) var metric = Metric.cpu
  @AppStorage(Preference.compact) var compact = false
  @AppStorage(Preference.alerts) var alerts = true
  var body: some View {
    HStack {
      Menu {
        Picker("菜单栏指标", selection: $metric) {
          ForEach(Metric.allCases, id: \.self) { Text($0.display.name).tag($0) }
        }
        Toggle("只显示图标", isOn: $compact)
        Toggle("高负载提醒", isOn: $alerts)
        Picker("刷新间隔", selection: $interval) {
          ForEach(Sampling.intervals, id: \.self) { Text("\($0) 秒").tag($0) }
        }
        Toggle(
          "登录时启动",
          isOn: Binding(
            get: { meter.login },
            set: meter.setLogin))
      } label: {
        Label("设置", systemImage: "gearshape")
      }.fixedSize()
      Spacer()
      Button("活动监视器") {
        NSWorkspace.shared.open(
          URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app"))
      }
      Button("退出") { NSApp.terminate(nil) }
    }.controlSize(.small)
  }
}
