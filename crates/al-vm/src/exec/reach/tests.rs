//! Rust tests of the reach state that no corpus case reaches: a panic the test run catches, and the refuse-or-flag
//! plumbing of an unfollowed effect.

use super::{Entered, Root, STATE, implicit, set, tracked, unfollowed};
use crate::exec::Chunk;
use al_builtins::assumptions::{self, HitBits, HitSet};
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

/// A value of the refused source reached an unfollowed effect. The test that read a row the assumed install code wrote is
/// refused with the reason; a test that did not is flagged with the source's id, runs on, and the reason is kept once
/// for the tests after it.
#[test]
fn an_unfollowed_effect_refuses_the_reader_of_the_install_row_and_flags_every_other_test() {
    let source = tracked::REFUSED_SOURCE;
    let set = HitSet::of(HitBits::EMPTY.with(source)).installed();
    let why = || tracked::refusal(set, HitSet::NONE, "the builtin `System.Randomize#1`");
    assert!(why().is_some_and(|w| w.contains("reaches the builtin")));
    // The effect runs after the marked value decided the test's course (review round 2, W3): the same refusal.
    let after = tracked::refusal(HitSet::NONE, set, "the builtin `System.WorkDate#1`");
    assert!(after.is_some_and(|w| w.contains("before the builtin `System.WorkDate#1` ran")));
    assert_eq!(tracked::refusal(HitSet::NONE, HitSet::NONE, "a .NET call"), None);

    assumptions::clear_hits();
    assumptions::clear_install_rows_read();
    let mut leaked = None;
    assert_eq!(unfollowed(&mut leaked, None), None);
    assert!(leaked.is_none(), "no effect: nothing kept");
    assert_eq!(
        assumptions::take_hit_bits(),
        HitBits::EMPTY,
        "no effect: nothing flagged"
    );

    assert_eq!(unfollowed(&mut leaked, why()), None, "main runs this test: no refusal");
    assert!(assumptions::take_hit_bits().has(source), "the test gains the id");
    assert_eq!(leaked, why(), "the reason is kept for the tests after it");
    assert_eq!(unfollowed(&mut leaked, Some("second".into())), None);
    assert_eq!(leaked, why(), "the first reason stays");

    assumptions::clear_hits();
    assumptions::row_marks_reach(set);
    let mut leaked = None;
    assert_eq!(
        unfollowed(&mut leaked, why()),
        why(),
        "main does not run this test: refused"
    );
    assert!(leaked.is_none(), "a refused test keeps nothing for later tests");
    assumptions::clear_install_rows_read();
    assumptions::clear_hits();
}

/// ADR-086 step 4 for the refused source: after a value of that source decided the test's course, a write into a global
/// takes its mark, and a write into a place the marks do not follow refuses as for a marked value. The routine's own
/// variables take none, and the decisions of every other source mark no write.
#[test]
fn a_write_after_a_decision_of_the_refused_source_takes_its_mark() {
    let source = HitSet::of(HitBits::EMPTY.with(tracked::REFUSED_SOURCE));
    let other = assumptions::by_id("ran-after-refused-step").expect("a registered assumption");
    let other = HitSet::of(HitBits::EMPTY.with(other));
    assert_eq!(implicit(HitSet::NONE), HitSet::NONE);
    assert_eq!(
        implicit(other),
        HitSet::NONE,
        "another source decides without marking a write"
    );
    assert_eq!(implicit(other | source), source, "only the refused source's mark");

    let chunk = Chunk::empty(1, Vec::new());
    let instance = Rc::new(RefCell::new(Instance::default()));
    STATE.with(|s| {
        let mut s = s.borrow_mut();
        let s = &mut *s;
        s.enter(&chunk, Rc::downgrade(&instance), 0, None);
        let f = s.frames.last_mut().expect("the routine that started");
        let decided = implicit(source);
        assert_eq!(set(f, &mut s.globals, Root::Global(0), HitSet::NONE, decided), None);
        assert_eq!(s.globals.get(&f.instance, 0), source, "the global takes the mark");
        assert_eq!(set(f, &mut s.globals, Root::Reg(0), HitSet::NONE, decided), None);
        assert_eq!(f.reg(0), HitSet::NONE, "a variable of the routine takes none");
        assert_eq!(f.write_marks(decided), source, "a row written now stores the mark");
        let refused = set(f, &mut s.globals, Root::Untracked, HitSet::NONE, decided);
        assert!(refused.is_some_and(|w| w.contains("reaches a base or extension global")));
        assert_eq!(
            set(f, &mut s.globals, Root::Untracked, HitSet::NONE, HitSet::NONE),
            None
        );
        s.leave(false);
    });
    assert!(STATE.with(|s| s.borrow().frames.is_empty()));
    assumptions::clear_hits();
}
