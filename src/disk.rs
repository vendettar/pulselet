pub(super) fn capacity() -> (f64, f64) {
    // SAFETY: Darwin statfs contains integer fields and arrays valid when zeroed.
    let mut fs: libc::statfs = unsafe { std::mem::zeroed() };

    // SAFETY: The path is NUL-terminated and fs is writable for the duration of the call.
    if unsafe { libc::statfs(c"/System/Volumes/Data".as_ptr(), &mut fs) } == 0 {
        (
            fs.f_bavail as f64 * fs.f_bsize as f64,
            fs.f_blocks as f64 * fs.f_bsize as f64,
        )
    } else {
        (-1., -1.)
    }
}
