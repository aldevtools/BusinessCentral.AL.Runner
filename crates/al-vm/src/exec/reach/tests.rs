//! Rust tests of the reach state that no corpus case reaches: a panic the test run catches.

use super::{Entered, STATE};
use crate::exec::Chunk;
use al_builtins::assumptions::{self, HitBits};
use al_builtins::value::Instance;
use std::cell::RefCell;
use std::rc::Rc;

/// A panic unwinds past a routine that started: dropping its guard ends it, so no frame stays on the thread and a marked
/// use outside every routine flags the test instead of joining the stale frame.
#[test]
fn a_caught_panic_leaves_no_routine_behind() {
    let chunk = Chunk::empty(0, Vec::new());
    let instance = Rc::new(RefCell::new(Instance::default()));
    let unwound = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| {
        STATE.with(|s| s.borrow_mut().enter(&chunk, Rc::downgrade(&instance), 0, None));
        let _entered = Entered(());
        panic!("a panic the test run catches");
    }));
    assert!(unwound.is_err());
    assert!(STATE.with(|s| s.borrow().frames.is_empty()));
    assumptions::clear_hits();
    let a = assumptions::by_id("install-user-login-other-company").expect("a registered assumption");
    assumptions::marks_reach(HitBits::EMPTY.with(a));
    assert!(assumptions::hit(a));
}
