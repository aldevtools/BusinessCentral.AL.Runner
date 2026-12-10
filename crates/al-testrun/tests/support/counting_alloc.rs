//! A global allocator that counts the bytes a test binary holds (`NOW`) and the most it held (`PEAK`). A binary that
//! includes this module counts every allocation of its process, so it holds one test only.

use std::alloc::{GlobalAlloc, Layout, System};
use std::sync::atomic::{AtomicUsize, Ordering::Relaxed};

pub struct Counting;
pub static NOW: AtomicUsize = AtomicUsize::new(0);
pub static PEAK: AtomicUsize = AtomicUsize::new(0);

unsafe impl GlobalAlloc for Counting {
    unsafe fn alloc(&self, l: Layout) -> *mut u8 {
        let n = NOW.fetch_add(l.size(), Relaxed) + l.size();
        PEAK.fetch_max(n, Relaxed);
        unsafe { System.alloc(l) }
    }
    unsafe fn dealloc(&self, p: *mut u8, l: Layout) {
        NOW.fetch_sub(l.size(), Relaxed);
        unsafe { System.dealloc(p, l) }
    }
}

#[global_allocator]
static A: Counting = Counting;

/// Runs `f` and returns its result with the most bytes it held beyond what was held before.
pub fn peak_during<T>(f: impl FnOnce() -> T) -> (T, usize) {
    let held = NOW.load(Relaxed);
    PEAK.store(held, Relaxed);
    let out = f();
    (out, PEAK.load(Relaxed) - held)
}
