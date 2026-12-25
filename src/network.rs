use std::collections::HashMap;

#[derive(Default)]
pub(super) struct Counters {
    // Numeric en suffix avoids allocating interface names on every sample.
    previous: HashMap<u32, (u64, u64)>,
    next: HashMap<u32, (u64, u64)>,
    pub(super) received: f64,
    pub(super) sent: f64,
}

impl Counters {
    pub(super) fn update<'a>(
        &mut self,
        interfaces: impl Iterator<Item = (&'a str, u64, u64)>,
        seconds: f64,
    ) -> (f64, f64) {
        self.next.clear();
        let mut down = 0.;
        let mut up = 0.;
        for (name, rx, tx) in interfaces {
            let Some(unit) = name
                .strip_prefix("en")
                .filter(|s| s.bytes().all(|b| b.is_ascii_digit()))
                .and_then(|s| s.parse::<u32>().ok())
            else {
                continue;
            };
            self.next.insert(unit, (rx, tx));
            if let Some(&(last_rx, last_tx)) = self.previous.get(&unit) {
                down += rx.saturating_sub(last_rx) as f64;
                up += tx.saturating_sub(last_tx) as f64;
            }
        }
        std::mem::swap(&mut self.previous, &mut self.next);
        // Keep actual deltas across sleep even when the rate is suppressed.
        self.received += down;
        self.sent += up;
        if seconds > 0. && seconds <= 30. {
            (down / seconds, up / seconds)
        } else {
            (0., 0.)
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn invalid_intervals_reset_the_baseline() {
        for seconds in [0., -1., f64::NAN, f64::INFINITY, 31.] {
            let mut state = Counters::default();
            state.update([("en0", 0, 0)].into_iter(), 1.);
            assert_eq!(
                state.update([("en0", 100, 50)].into_iter(), seconds),
                (0., 0.)
            );
            assert_eq!(state.update([("en0", 120, 50)].into_iter(), 2.), (10., 0.));
        }
    }

    #[test]
    fn totals_exclude_baseline_and_counter_resets() {
        let mut state = Counters::default();
        for (rx, tx) in [(100, 80), (120, 110), (0, 10), (7, 20)] {
            state.update([("en1", rx, tx)].into_iter(), 60.);
        }
        assert_eq!((state.received, state.sent), (27., 40.));
    }

    #[test]
    fn reset_and_reconnect() {
        let mut state = Counters::default();
        let first = [("en0", 500, 100)];
        assert_eq!(state.update(first.into_iter(), 1.), (0., 0.));
        let next = [("en0", 10, 300), ("en1", 800, 900)];
        assert_eq!(state.update(next.into_iter(), 2.), (0., 100.));
        state.update(std::iter::empty(), 1.);
        assert_eq!(state.update(first.into_iter(), 1.), (0., 0.));
    }

    #[test]
    fn sums_physical_interfaces_only() {
        let mut state = Counters::default();
        let names = ["en0", "en12", "lo0", "utun1", "en+5", "en"];
        state.update(names.iter().map(|&n| (n, 0, 0)), 1.);
        assert_eq!(
            state.update(names.iter().map(|&n| (n, 30, 45)), 30.),
            (2., 3.)
        );
    }
}
