//! Frees the object instances that only a reference cycle keeps alive once the code that made them has ended
//! (al-runner issue 7975).
//!
//! AL code can build a cycle of references: a codeunit variable is a reference, so a table's global codeunit can hold a
//! record of that table whose table instance is the table's own (Microsoft's Audit File Export does this), and a page
//! instance's `CurrPage` refers to the page that holds the instance. BC's .NET garbage collector frees such a cycle;
//! the `Rc` that holds an [`Instance`] does not, so a warm server that ran the same tests again grew with every
//! request. Nothing here is observable to AL: an instance this module frees is one no variable, frame or kept state
//! can reach.
//!
//! Every instance is made through [`shared`], which notes it on the thread that made it (`Rc` never leaves that
//! thread). [`collect`] runs after a test codeunit's session has ended. It counts, for each noted instance that is still
//! alive, the references other noted instances hold to it through values they own alone (a reference held through a
//! shared record, list or page counts as one from outside, so the instance stays). An instance with more references
//! than those is reachable from outside, and so is everything it reaches; the rest is garbage, and its globals are
//! cleared, which ends the cycle.
//!
//! Frees the object instances only a reference cycle of AL code keeps (al-runner issue 7975; a warm
//! server grew per request). Every `Instance` is made through `shared`, which notes it per thread and
//! drops the entries of dropped instances when the registry reaches twice the entries left by the
//! last pruning or `collect` (at least 1024; `noted` reads its length); `collect` (called by al-
//! testrun `run.rs` `run_codeunit_core` after each test codeunit's session) counts the references
//! noted instances hold to each other through values they own alone and clears the globals of those
//! nothing else reaches. `RunEnd` (held by the thread a run starts on for the run, al-testrun
//! `corpus.rs` `run_compiled_kept`, and by each worker thread for its life, `threads.rs` and
//! `single_lane.rs`) clears, when it drops, the globals of every instance its thread made that is
//! still alive, also those in a cycle `collect` cannot see, so the next variant of a stability run
//! starts with none (al-runner issue 6924), then sweeps the XML node-parent cycles (`xml/cycles.rs`). `live` counts live instances (tests read it);
//! `for_each_live` visits them, read-only. Page values are walked through al-vm
//! `pages/state/mod.rs` `page_instance`.

use crate::page_handle::PageHandle;
use crate::value::{Instance, Value};
use std::cell::RefCell;
use std::collections::HashMap;
use std::rc::{Rc, Weak};
use std::sync::OnceLock;
use std::sync::atomic::{AtomicUsize, Ordering};

type Shared = Rc<RefCell<Instance>>;

thread_local! {
    /// The instances made on this thread that were alive at the last [`collect`] or made since.
    static MADE: RefCell<Vec<Weak<RefCell<Instance>>>> = const { RefCell::new(Vec::new()) };
    /// The registry length at which [`shared`] next drops the entries of dropped instances: twice the entries left by
    /// the last pruning or [`collect`], at least [`PRUNE_FLOOR`]. A `Weak` keeps its instance's allocation, so a
    /// session that makes many instances before a `collect` (or never reaches one) would otherwise grow with each.
    static PRUNE_AT: std::cell::Cell<usize> = const { std::cell::Cell::new(PRUNE_FLOOR) };
    /// How many [`RunEnd`] guards are alive on this thread.
    static GUARDS: std::cell::Cell<usize> = const { std::cell::Cell::new(0) };
}

/// The instances of the process that are alive (made by [`shared`] and not yet dropped).
static LIVE: AtomicUsize = AtomicUsize::new(0);

/// The instances a page value owns alone: told by the crate that owns the page state (al-vm), as
/// [`crate::page_handle::set_closed_page`] is.
static PAGE_INSTANCES: OnceLock<PageInstances> = OnceLock::new();

/// Calls its second argument for the instance a page value owns alone.
pub type PageInstances = fn(&PageHandle, &mut dyn FnMut(&Shared));

/// Registers how the instance of a page value is found. The first registration stays.
pub fn set_page_instances(f: PageInstances) {
    let _ = PAGE_INSTANCES.set(f);
}

/// Counts one live instance while it exists (a field of [`Instance`]).
#[derive(Debug)]
pub struct LiveCount(());

impl Default for LiveCount {
    fn default() -> LiveCount {
        LIVE.fetch_add(1, Ordering::Relaxed);
        LiveCount(())
    }
}

impl Drop for LiveCount {
    fn drop(&mut self) {
        LIVE.fetch_sub(1, Ordering::Relaxed);
    }
}

/// How many instances the process holds now.
pub fn live() -> usize {
    LIVE.load(Ordering::Relaxed)
}

/// The fewest registry entries at which [`shared`] drops the entries of dropped instances.
const PRUNE_FLOOR: usize = 1024;

/// How many instances this thread's registry notes (alive or dropped since the last pruning).
pub fn noted() -> usize {
    MADE.with(|m| m.borrow().len())
}

/// The shared handle of a new instance, noted for [`collect`].
pub fn shared(instance: Instance) -> Shared {
    let r = Rc::new(RefCell::new(instance));
    MADE.with(|m| {
        let mut m = m.borrow_mut();
        m.push(Rc::downgrade(&r));
        if m.len() >= PRUNE_AT.get() {
            m.retain(|w| w.strong_count() > 0);
            set_prune_at(m.len());
        }
    });
    r
}

/// Calls `f` for each instance made on this thread that is alive now, one at a time. Read-only: the registry is not
/// changed, and only the instance `f` gets is held while it runs (al-vm `clear_shared_codeunit/self_tree.rs` counts
/// where the references to an instance sit).
pub fn for_each_live(mut f: impl FnMut(&Shared)) {
    let noted: Vec<Weak<RefCell<Instance>>> = MADE.with(|m| m.borrow().clone());
    for r in noted.iter().filter_map(Weak::upgrade) {
        f(&r);
    }
}

/// [`collect`]'s rule, read-only, over the instances made on this thread that are alive now: calls `reachable` for each one
/// that something other than these instances reaches (a variable, a frame, kept state or a borrow, directly or through
/// instances it reaches), and `cycle_held` for each instance reference that one only a reference cycle keeps holds. No AL
/// code can read an instance of a cycle, so nothing it holds is seen by AL code (al-vm `clear_shared_codeunit/walk.rs`
/// names the holders of an instance).
pub fn for_each_by_reach(mut reachable: impl FnMut(&Shared), mut cycle_held: impl FnMut(&Shared)) {
    let alive: Vec<Shared> = MADE.with(|m| m.borrow().iter().filter_map(Weak::upgrade).collect());
    let live = reached_from_outside(&alive);
    for (r, l) in alive.iter().zip(&live) {
        if *l {
            reachable(r);
        } else if let Ok(inst) = r.try_borrow() {
            owned_instances(&inst, &mut cycle_held);
        }
    }
}

fn set_prune_at(entries: usize) {
    PRUNE_AT.set((2 * entries).max(PRUNE_FLOOR));
}

/// Clears the globals of the instances made on this thread that only references among themselves keep alive. Called
/// when no AL code of this thread is between statements whose instances it could free (after a session has ended); an
/// instance that is borrowed counts as reachable.
pub fn collect() {
    let alive: Vec<Shared> = MADE
        .with(|m| std::mem::take(&mut *m.borrow_mut()))
        .iter()
        .filter_map(Weak::upgrade)
        .collect();
    let live = reached_from_outside(&alive);
    let mut freed = Vec::new();
    for (i, r) in alive.iter().enumerate() {
        if !live[i] {
            let mut inst = r.borrow_mut();
            freed.push((std::mem::take(&mut inst.globals), std::mem::take(&mut inst.exts)));
        }
    }
    // The cleared values drop here, after every borrow above has ended.
    drop(freed);
    let kept: Vec<Weak<RefCell<Instance>>> = alive
        .iter()
        .zip(&live)
        .filter(|(_, l)| **l)
        .map(|(r, _)| Rc::downgrade(r))
        .collect();
    drop(alive);
    MADE.with(|m| {
        let mut m = m.borrow_mut();
        m.extend(kept);
        set_prune_at(m.len());
    });
}

/// Per instance of `alive` (each held once by `alive` itself), whether a reference no instance of `alive` accounts for
/// reaches it, directly or through the instances such a reference reaches; a borrowed instance counts as reached.
fn reached_from_outside(alive: &[Shared]) -> Vec<bool> {
    let at: HashMap<*const RefCell<Instance>, usize> =
        alive.iter().enumerate().map(|(i, r)| (Rc::as_ptr(r), i)).collect();
    // The references each instance gets from the other noted ones.
    let mut inner = vec![0usize; alive.len()];
    let mut reach: Vec<Vec<usize>> = vec![Vec::new(); alive.len()];
    let mut borrowed = vec![false; alive.len()];
    for (i, r) in alive.iter().enumerate() {
        let Ok(inst) = r.try_borrow() else {
            borrowed[i] = true;
            continue;
        };
        owned_instances(&inst, &mut |t| {
            if let Some(&j) = at.get(&Rc::as_ptr(t)) {
                inner[j] += 1;
                reach[i].push(j);
            }
        });
    }
    // Reachable from outside: a reference no noted instance accounts for (the one `alive` holds aside), or a borrow.
    let mut live: Vec<bool> = alive
        .iter()
        .enumerate()
        .map(|(i, r)| borrowed[i] || Rc::strong_count(r) - 1 > inner[i])
        .collect();
    let mut todo: Vec<usize> = (0..alive.len()).filter(|&i| live[i]).collect();
    while let Some(i) = todo.pop() {
        for &j in &reach[i] {
            if !live[j] {
                live[j] = true;
                todo.push(j);
            }
        }
    }
    live
}

/// Held by a thread while the AL code of one run may use the instances the thread makes. When it drops, the run's
/// sessions on this thread have ended and an `Rc` never leaves its thread, so no AL code can reach an instance this
/// thread made that is still alive: their globals are cleared, which ends every reference cycle among them, also those
/// [`collect`] cannot see (a reference through a query, a shared record or another value it does not look into). A
/// worker thread holds one for its whole life; the thread a run starts on holds one for the run, so the next run on it
/// (the next variant of a stability run, al-runner issue 6924) starts with none of them. Not `Send`: it drops on the
/// thread that made it.
///
/// It clears only when, at [`RunEnd::new`], no other guard was alive on the thread and the thread held no live
/// instance: then every instance alive at the drop was made inside this run. Otherwise it does nothing (the instances
/// of the outer run or of the code that made them before keep their globals, as without the guard).
pub struct RunEnd {
    clears: bool,
    _not_send: std::marker::PhantomData<Rc<()>>,
}

impl RunEnd {
    /// Call before the thread makes the first instance of the run.
    pub fn new() -> RunEnd {
        let none_alive = MADE.with(|m| m.borrow().iter().all(|w| w.strong_count() == 0));
        let first = GUARDS.with(|g| {
            let n = g.get();
            g.set(n + 1);
            n == 0
        });
        RunEnd {
            clears: first && none_alive,
            _not_send: std::marker::PhantomData,
        }
    }
}

impl Default for RunEnd {
    fn default() -> RunEnd {
        RunEnd::new()
    }
}

impl Drop for RunEnd {
    fn drop(&mut self) {
        GUARDS.with(|g| g.set(g.get() - 1));
        if self.clears {
            clear_thread_globals();
        }
        // The XML node-parent cycles below the next threshold of `xml::cycles` (it frees only what nothing reaches).
        crate::xml::sweep_cycles();
    }
}

/// Clears the globals of every instance this thread made that is still alive (a [`RunEnd`] that clears).
fn clear_thread_globals() {
    let alive: Vec<Shared> = MADE
        .with(|m| std::mem::take(&mut *m.borrow_mut()))
        .iter()
        .filter_map(Weak::upgrade)
        .collect();
    let mut freed = Vec::new();
    for r in &alive {
        // An instance still borrowed is one a frame of this thread uses: the run has not ended for it.
        if let Ok(mut inst) = r.try_borrow_mut() {
            freed.push((std::mem::take(&mut inst.globals), std::mem::take(&mut inst.exts)));
        }
    }
    // The cleared values drop here, after every borrow above has ended.
    drop(freed);
    drop(alive);
    set_prune_at(0);
}

/// Calls `f` for every instance reference `inst` holds through values only it owns.
fn owned_instances(inst: &Instance, f: &mut dyn FnMut(&Shared)) {
    for (_, e) in &inst.exts {
        f(e);
    }
    for v in &inst.globals {
        owned_in_value(v, f);
    }
}

fn owned_in_value(v: &Value, f: &mut dyn FnMut(&Shared)) {
    match v {
        Value::Codeunit(c) => f(c),
        Value::Record(r) if Rc::strong_count(r) == 1 => {
            if let Ok(st) = r.try_borrow() {
                st.globals.owned_instances(f);
            }
        }
        Value::List(l) if Rc::strong_count(l) == 1 => {
            if let Ok(items) = l.try_borrow() {
                items.iter().for_each(|v| owned_in_value(v, f));
            }
        }
        Value::Array(a) if Rc::strong_count(a) == 1 => {
            if let Ok(items) = a.try_borrow() {
                items.iter().for_each(|v| owned_in_value(v, f));
            }
        }
        Value::Dictionary(d) if Rc::strong_count(d) == 1 => {
            if let Ok(items) = d.try_borrow() {
                for (k, v) in items.iter() {
                    owned_in_value(k, f);
                    owned_in_value(v, f);
                }
            }
        }
        Value::TestPage(p) => {
            if let Some(page) = PAGE_INSTANCES.get() {
                page(p, f);
            }
        }
        _ => {}
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn make() -> Shared {
        shared(Instance {
            object: 1,
            ..Default::default()
        })
    }

    fn with_global(inner: &Shared) -> Shared {
        shared(Instance {
            object: 2,
            globals: vec![Value::Codeunit(inner.clone())],
            ..Default::default()
        })
    }

    fn globals_len(i: &Shared) -> usize {
        i.borrow().globals.len()
    }

    /// `for_each_by_reach` reports a held instance as reachable, and the references a cycle nothing holds keeps as
    /// cycle-held, without clearing anything (al-vm `clear_shared_codeunit/walk.rs`).
    #[test]
    fn by_reach_splits_held_instances_from_a_cycle() {
        let leaf = make();
        let held = with_global(&leaf);
        let (a, b) = (with_global(&leaf), make());
        b.borrow_mut().globals.push(Value::Codeunit(a.clone()));
        a.borrow_mut().globals.push(Value::Codeunit(b.clone()));
        let (pa, pb) = (Rc::as_ptr(&a), Rc::as_ptr(&b));
        drop((a, b));
        let (mut reachable, mut cycle) = (Vec::new(), Vec::new());
        for_each_by_reach(|r| reachable.push(Rc::as_ptr(r)), |r| cycle.push(Rc::as_ptr(r)));
        assert!(reachable.contains(&Rc::as_ptr(&held)) && reachable.contains(&Rc::as_ptr(&leaf)));
        assert!(!reachable.contains(&pa) && !reachable.contains(&pb));
        assert_eq!(cycle.iter().filter(|p| **p == Rc::as_ptr(&leaf)).count(), 1);
        assert_eq!(cycle.len(), 3);
        assert_eq!(globals_len(&held), 1);
    }

    /// The normal case: the guard clears the globals of what its run made, which ends a cycle.
    #[test]
    fn run_end_clears_what_the_run_made() {
        let (a, b);
        {
            let _end = RunEnd::new();
            a = make();
            b = with_global(&a);
            a.borrow_mut().globals.push(Value::Codeunit(b.clone()));
        }
        assert_eq!((globals_len(&a), globals_len(&b)), (0, 0));
    }

    /// An instance the thread made before the guard keeps its globals (review of PR 8022, MED-1).
    #[test]
    fn run_end_keeps_an_instance_made_before_it() {
        let a = make();
        let b = with_global(&a);
        {
            let _end = RunEnd::new();
            let _c = make();
        }
        assert_eq!(globals_len(&b), 1);
        drop(b);
    }

    /// A nested guard does nothing to the instances of the outer run (review of PR 8022, MED-1).
    #[test]
    fn nested_run_end_keeps_the_outer_runs_instances() {
        let outer = RunEnd::new();
        let a = make();
        let b = with_global(&a);
        {
            let _inner = RunEnd::new();
        }
        assert_eq!(globals_len(&b), 1);
        drop(outer);
        assert_eq!(globals_len(&b), 0);
    }

    /// A session that makes and drops many instances before any `collect` keeps the registry bounded (review of
    /// PR 7986: 9 M instances per test grew the process by about 206 bytes each).
    #[test]
    fn dropped_instances_leave_the_registry_bounded() {
        for _ in 0..200_000 {
            drop(make());
        }
        assert!(noted() <= 2 * PRUNE_FLOOR, "registry holds {} entries", noted());
    }

    /// Instances that are still alive stay noted when the registry is pruned, so `collect` still frees their cycles.
    #[test]
    fn pruning_keeps_the_live_instances() {
        let kept: Vec<Shared> = (0..3 * PRUNE_FLOOR).map(|_| make()).collect();
        for _ in 0..10 * PRUNE_FLOOR {
            drop(make());
        }
        let noted_alive = MADE.with(|m| m.borrow().iter().filter(|w| w.strong_count() > 0).count());
        assert_eq!(noted_alive, kept.len());
        assert!(
            noted() <= 2 * kept.len() + PRUNE_FLOOR,
            "registry holds {} entries",
            noted()
        );
    }
}
