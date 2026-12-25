// ============================================================================
// macOS Implementation (Apple Silicon via IOAccelerator)
// ============================================================================

#[cfg(target_os = "macos")]
mod macos {
    use std::ffi::c_void;

    use core_foundation::base::{kCFAllocatorDefault, CFGetTypeID, CFRelease, CFTypeRef};
    use core_foundation::dictionary::{
        CFDictionaryGetTypeID, CFDictionaryGetValue, CFDictionaryRef, CFMutableDictionaryRef,
    };
    use core_foundation::string::{
        kCFStringEncodingUTF8, CFStringCreateWithBytesNoCopy, CFStringRef,
    };

    #[allow(non_camel_case_types)]
    type io_object_t = u32;
    #[allow(non_camel_case_types)]
    type io_iterator_t = u32;
    #[allow(non_camel_case_types)]
    type io_registry_entry_t = u32;
    #[allow(non_camel_case_types)]
    type kern_return_t = i32;

    const KERN_SUCCESS: kern_return_t = 0;
    const IO_OBJECT_NULL: io_object_t = 0;
    const CF_NUMBER_SINT64_TYPE: isize = 4;

    #[link(name = "IOKit", kind = "framework")]
    unsafe extern "C" {
        fn IOServiceMatching(name: *const i8) -> CFMutableDictionaryRef;
        fn IOServiceGetMatchingServices(
            main_port: u32,
            matching: CFDictionaryRef,
            existing: *mut io_iterator_t,
        ) -> kern_return_t;
        fn IOIteratorNext(iterator: io_iterator_t) -> io_object_t;
        fn IORegistryEntryCreateCFProperties(
            entry: io_registry_entry_t,
            properties: *mut CFMutableDictionaryRef,
            allocator: *const c_void,
            options: u32,
        ) -> kern_return_t;
        fn IOObjectRelease(object: io_object_t) -> kern_return_t;
    }

    #[link(name = "CoreFoundation", kind = "framework")]
    unsafe extern "C" {
        fn CFNumberGetValue(number: CFTypeRef, the_type: isize, value_ptr: *mut c_void) -> u8;
    }

    fn cfstr(val: &'static str) -> CFStringRef {
        // SAFETY: The static UTF-8 bytes outlive the no-copy CFString.
        unsafe {
            CFStringCreateWithBytesNoCopy(
                kCFAllocatorDefault,
                val.as_ptr(),
                val.len() as isize,
                kCFStringEncodingUTF8,
                0,
                core_foundation::base::kCFAllocatorNull,
            )
        }
    }

    fn cfdict_get_val(dict: CFDictionaryRef, key: &'static str) -> Option<CFTypeRef> {
        // SAFETY: Callers provide a live dictionary. The returned value is borrowed until its owner is released.
        unsafe {
            let key = cfstr(key);
            if key.is_null() {
                return None;
            }
            let val = CFDictionaryGetValue(dict, key as _);
            CFRelease(key as _);

            if val.is_null() {
                None
            } else {
                Some(val)
            }
        }
    }

    fn read_gpu_utilization(service: io_registry_entry_t) -> Option<f32> {
        // SAFETY: The service is retained by the caller. We check nested CF types before casting and release the properties after reading.
        unsafe {
            let mut props: CFMutableDictionaryRef = std::ptr::null_mut();
            let kr = IORegistryEntryCreateCFProperties(service, &mut props, kCFAllocatorDefault, 0);

            if kr != KERN_SUCCESS || props.is_null() {
                return None;
            }

            let result = cfdict_get_val(props as CFDictionaryRef, "PerformanceStatistics")
                .and_then(|stats_ptr| {
                    if CFGetTypeID(stats_ptr) != CFDictionaryGetTypeID() {
                        return None;
                    }
                    let util_ref =
                        cfdict_get_val(stats_ptr as CFDictionaryRef, "Device Utilization %")?;
                    if CFGetTypeID(util_ref) != core_foundation::number::CFNumberGetTypeID() {
                        return None;
                    }
                    let mut value: i64 = 0;
                    let ok = CFNumberGetValue(
                        util_ref,
                        CF_NUMBER_SINT64_TYPE,
                        &mut value as *mut i64 as *mut c_void,
                    );
                    if ok != 0 {
                        Some(value.clamp(0, 100) as f32)
                    } else {
                        None
                    }
                });

            CFRelease(props as CFTypeRef);
            result
        }
    }

    pub struct GpuSampler {
        service: io_registry_entry_t,
    }

    impl GpuSampler {
        pub fn new() -> Option<Self> {
            // SAFETY: Matching consumes the dictionary. Release the iterator and transfer only the selected service to Self.
            unsafe {
                let matching = IOServiceMatching(c"IOAccelerator".as_ptr());
                if matching.is_null() {
                    return None;
                }

                let mut iterator: io_iterator_t = IO_OBJECT_NULL;
                let kr =
                    IOServiceGetMatchingServices(0, matching as CFDictionaryRef, &mut iterator);
                if kr != KERN_SUCCESS || iterator == IO_OBJECT_NULL {
                    return None;
                }

                loop {
                    let service = IOIteratorNext(iterator);
                    if service == IO_OBJECT_NULL {
                        IOObjectRelease(iterator);
                        return None;
                    }

                    if read_gpu_utilization(service).is_some() {
                        IOObjectRelease(iterator);
                        return Some(Self { service });
                    }

                    IOObjectRelease(service);
                }
            }
        }

        pub fn sample(&mut self) -> Option<f32> {
            read_gpu_utilization(self.service)
        }
    }

    impl Drop for GpuSampler {
        fn drop(&mut self) {
            // SAFETY: Self owns one live service reference, released exactly once here.
            unsafe {
                IOObjectRelease(self.service);
            }
        }
    }
}
pub use macos::GpuSampler;
