#![deny(unsafe_op_in_unsafe_fn)]
mod gpu;
use std::{cell::RefCell, collections::HashMap, time::Instant};
use sysinfo::{Networks, System};

#[derive(Default)]
struct Monitor {
    system: System,
    nets: Networks,
    last: Option<Instant>,
    previous: HashMap<String, (u64, u64)>,
    gpu: Option<gpu::GpuSampler>,
}

fn rates(
    old: &HashMap<String, (u64, u64)>,
    new: &HashMap<String, (u64, u64)>,
    secs: f64,
) -> (f64, f64) {
    if !secs.is_finite() || secs <= 0. || secs > 30. {
        return (0., 0.);
    }
    new.iter()
        .filter_map(|(name, (rx, tx))| {
            let (a, b) = old.get(name)?;
            Some((rx.saturating_sub(*a), tx.saturating_sub(*b)))
        })
        .fold((0., 0.), |(r, t), (x, y)| {
            (r + x as f64 / secs, t + y as f64 / secs)
        })
}

// C ABI shared with Pulse.h. Memory and disk are bytes, network is bytes/s.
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
        let next = self
            .nets
            .iter()
            .filter(|(n, _)| n.starts_with("en") && n[2..].parse::<u32>().is_ok())
            .map(|(n, d)| (n.clone(), (d.total_received(), d.total_transmitted())))
            .collect();
        let (rx, tx) = rates(&self.previous, &next, elapsed);
        self.previous = next;
        let mut fs: libc::statfs = unsafe { std::mem::zeroed() };
        let (free, size) =
            if unsafe { libc::statfs(c"/System/Volumes/Data".as_ptr(), &mut fs) } == 0 {
                (
                    fs.f_bavail as f64 * fs.f_bsize as f64,
                    fs.f_blocks as f64 * fs.f_bsize as f64,
                )
            } else {
                (-1., -1.)
            };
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
fn invalid_intervals() {
    let a = HashMap::from([("en0".into(), (0, 0))]);
    let b = HashMap::from([("en0".into(), (100, 50))]);
    for seconds in [0., -1., f64::NAN, f64::INFINITY, 31.] {
        assert_eq!(rates(&a, &b, seconds), (0., 0.));
    }
}

#[test]
fn network_changes() {
    let a = HashMap::from([("en0".into(), (500, 100))]);
    let b = HashMap::from([("en0".into(), (10, 300)), ("en1".into(), (800, 900))]);
    assert_eq!(rates(&a, &b, 2.), (0., 100.));
    assert_eq!(rates(&a, &b, 60.), (0., 0.));
}
#[test]
fn live() {
    let mut m = Monitor::default();
    m.read();
    std::thread::sleep(std::time::Duration::from_secs(1));
    let v = m.read();
    assert!(v.memory_total > 0. && v.disk_total > 0. && (0.0..=100.).contains(&v.cpu));
}
