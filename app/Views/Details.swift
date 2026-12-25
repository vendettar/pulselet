import SwiftUI

struct Details: View {
  let reading: PulseReading

  var body: some View {
    VStack(spacing: 6) {
      LabeledContent(Copy.uptime, value: reading.uptimeLabel)
      LabeledContent(Copy.memory, value: reading.memoryLabel)
      LabeledContent(Copy.swap, value: reading.swapLabel)
      LabeledContent(Copy.traffic, value: reading.trafficLabel)
    }.font(.callout).monospacedDigit()
  }
}
