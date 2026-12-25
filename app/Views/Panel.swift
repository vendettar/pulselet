import SwiftUI

struct Panel: View {
  let meter: Meter
  @AppStorage(Preference.interval) var interval = 1
  var body: some View {
    VStack(spacing: 16) {
      HStack {
        Image(systemName: "waveform.path.ecg").foregroundStyle(.teal)
        Text("Pulselet").font(.system(size: 17, weight: .bold, design: .rounded))
        Spacer()
        Text(Copy.summary(interval)).font(.caption)
          .foregroundStyle(.secondary)
      }
      LiveReadings(meter: meter)
      HStack {
        Text(Copy.interval)
        Spacer()
        Picker(Copy.interval, selection: $interval) {
          ForEach(Sampling.intervals, id: \.self) { Text(Copy.seconds($0)).tag($0) }
        }.labelsHidden().pickerStyle(.segmented).frame(width: 168)
      }
      SettingsBar()
    }.padding(20).frame(width: 360)
  }
}
