pub(super) fn capacity() -> (f64, f64) {
    let mut fs: libc::statfs = unsafe { std::mem::zeroed() };

    if unsafe { libc::statfs(c"/System/Volumes/Data".as_ptr(), &mut fs) } == 0 {
        (
            fs.f_bavail as f64 * fs.f_bsize as f64,
            fs.f_blocks as f64 * fs.f_bsize as f64,
        )
    } else {
        (-1., -1.)
    }
}
