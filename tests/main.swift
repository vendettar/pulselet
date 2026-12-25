import Foundation

precondition(MemoryLayout<PulseReading>.size == 12 * MemoryLayout<Double>.size)
let sample = PulseReading(
  cpu: 32, memoryUsed: 1, memoryTotal: 4, gpu: -1, diskFree: 55, diskTotal: 100, download: 1500,
  upload: 2_500_000, received: 100, sent: 40, swapUsed: 0, uptime: 3600)
precondition(Metric.allCases.map { sample.value($0) } == [32, 25, -1, 1500, 2_500_000])
precondition(sample.label(.gpu) == "—")
precondition(PulseReading().label(.memory) == "—")
precondition(Metric(rawValue: 5) == nil)
let live = pulse_read()
precondition(live.memoryTotal > 0 && live.memoryUsed <= live.memoryTotal)
precondition(live.diskTotal > 0 && live.diskFree <= live.diskTotal)
precondition((0...100).contains(live.cpu))
precondition(live.gpu == -1 || (0...100).contains(live.gpu))
precondition(live.download == 0 && live.upload == 0)
precondition(Sampling.interval(0) == 1 && Sampling.interval(Int.max) == 1)
precondition(Sampling.intervals.map(Sampling.interval) == Sampling.intervals)
precondition(Sampling.capacity > 1)
precondition(live.received == 0 && live.sent == 0)
precondition(live.uptime > 0 && live.swapUsed >= 0)
precondition(PulseReading.volume(999_000) == "999 KB")
precondition(PulseReading.volume(1_500_000) == "1.5 MB")
precondition(speed(2_000_000_000) == "2.00 GB/s")
