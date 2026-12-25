import SwiftUI

@main struct Pulselet: App {
  // Only the live views subscribe. Rebuilding the scene interrupts menu tracking.
  private let meter = Meter()

  var body: some Scene {
    MenuBarExtra {
      Panel(meter: meter)
    } label: {
      StatusLabel(meter: meter)
    }.menuBarExtraStyle(.window)
  }
}
