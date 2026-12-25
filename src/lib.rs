#![deny(unsafe_op_in_unsafe_fn)]
mod disk;
mod gpu;
mod network;
use std::{cell::RefCell, time::Instant};
use sysinfo::{Networks, System};

#[derive(Default)]
struct Monitor {
    system: System,
    nets: Networks,
    last: Option<Instant>,
    counters: network::Counters,
    gpu: Option<gpu::GpuSampler>,
}

// C ABI shared with Pulse.h. Memory and disk are bytes, rates are bytes/s, totals are bytes and uptime is seconds.
#[repr(C)]
pub struct PulseReading {
    cpu: f64,
    memory_used: f64,
    memory_total: f64,
    gpu: f64,
    disk_free: f64,
    disk_total: f64,
    download: f64,
    upload: f64,
    received: f64,
    sent: f64,
    swap_used: f64,
    uptime: f64,
}

impl Monitor {
    fn read(&mut self) -> PulseReading {
        self.system.refresh_cpu_usage();
        self.system.refresh_memory();
        self.nets.refresh(true);
        let now = Instant::now();
        let elapsed = self
            .last
            .replace(now)
            .map_or(0., |x| now.duration_since(x).as_secs_f64());
        let (rx, tx) = self.counters.update(
            self.nets
                .iter()
                .map(|(name, d)| (name.as_str(), d.total_received(), d.total_transmitted())),
            elapsed,
        );
        let (free, size) = disk::capacity();
        if self.gpu.is_none() {
            self.gpu = gpu::GpuSampler::new();
        }
        PulseReading {
            cpu: self.system.global_cpu_usage().into(),
            memory_used: self.system.used_memory() as f64,
            memory_total: self.system.total_memory() as f64,
            gpu: self
                .gpu
                .as_mut()
                .and_then(|g| g.sample())
                .unwrap_or(-1.)
                .into(),
            disk_free: free,
            disk_total: size,
            download: rx,
            upload: tx,
            received: self.counters.received,
            sent: self.counters.sent,
            swap_used: self.system.used_swap() as f64,
            uptime: System::uptime() as f64,
        }
    }
}

thread_local! {
    static STATE: RefCell<Monitor> = RefCell::new(Monitor::default());
}

#[no_mangle]
pub extern "C" fn pulse_read() -> PulseReading {
    STATE.with(|m| m.borrow_mut().read())
}

#[test]
fn live() {
    let mut m = Monitor::default();
    m.read();
    std::thread::sleep(std::time::Duration::from_secs(1));
    let v = m.read();
    assert!(v.memory_total > 0. && v.disk_total > 0. && (0.0..=100.).contains(&v.cpu));
}
