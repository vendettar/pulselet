import Foundation

precondition(MemoryLayout<PulseReading>.size == 8 * MemoryLayout<Double>.size)
let sample = PulseReading(
  cpu: 32, memoryUsed: 1, memoryTotal: 4, gpu: -1, diskFree: 55, diskTotal: 100, download: 1500,
  upload: 2_500_000)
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
