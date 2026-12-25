use std::collections::HashMap;

pub(super) fn rates(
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
