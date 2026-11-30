//! The build hash of the compile cache key reads the running executable without holding it in memory (al-runner issue
//! 9761: the whole executable was read into one growing `Vec`, and its freed pages stayed resident long enough that
//! the memory check after the compile counted them; a small run under `--max-memory 512M` stopped for memory). A binary
//! of its own: it counts every allocation of the process with its own global allocator.

use std::alloc::{GlobalAlloc, Layout, System};
use std::sync::atomic::{AtomicUsize, Ordering::Relaxed};

struct Counting;
static NOW: AtomicUsize = AtomicUsize::new(0);
static PEAK: AtomicUsize = AtomicUsize::new(0);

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

#[test]
fn the_build_hash_reads_the_executable_without_holding_it() {
    let exe = std::fs::metadata(std::env::current_exe().unwrap()).unwrap().len() as usize;
    // Two hashing threads: the bound below does not depend on the cores of the machine.
    let pool = rayon::ThreadPoolBuilder::new().num_threads(2).build().unwrap();
    let held = NOW.load(Relaxed);
    PEAK.store(held, Relaxed);
    let hash = pool.install(al_testrun::compile_cache::runtime_build);
    let extra = PEAK.load(Relaxed) - held;
    assert_ne!(hash, [0; 32]);
    // A debug test binary is tens of MB; hashing it may hold a buffer of one chunk per thread, not the file.
    assert!(
        extra < exe / 4,
        "hashing a {} MB executable held {} MB more",
        exe >> 20,
        extra >> 20
    );
}
