//! The registry of behaviors the runtime implements on an unprobed assumption.
//!
//! Owner rule (CLAUDE.md hard rule 3, exception of 2026-10-15): behavior a Microsoft test needs may be
//! implemented before its corpus probe exists, but every test that passes through such behavior is a
//! FLAGGED pass: it relies on something no real-BC measurement has confirmed. Each such code path calls
//! [`assume`] with its entry of [`Assumption`] when it runs; the runner collects the entries a test hit and
//! reports the pass as flagged (console summary, JUnit property, JSON, `--explain`, `--top-assumptions`).
//!
//! One entry per assumption: its stable id, the behavior assumed, the Microsoft test(s) that need it and the
//! probe wanted. Each entry is a file of its own, `src/assumptions/<id>.rs` (`Variant => { id: ..., ... }`);
//! `build.rs` collects them in the order of their names into the `registry!` call below, so two pull requests
//! that each add an entry touch different files and merge without a conflict. `docs/probes-needed.md` holds a table generated from this registry (a test checks it; run
//! the test with `UPDATE_ASSUMPTIONS_DOC=1` to rewrite it). When a probe pins an assumption, delete its entry:
//! the compiler then names every place that still marks it.
//!
//! An entry for a user issue fixed before its corpus probe sets `awaiting`: the al-runner issue(s) and the corpus
//! case(s) that will pin it, by key (`Awaiting::cases`). A test requires it when the entry or its
//! `docs/probes-needed.md` lines name an al-runner issue; `al-test-cli --awaiting-assumptions` fails once every awaited
//! case is in the pinned corpus.
//!
//! A test (`every_entry_is_marked_somewhere`) checks that each entry is used by at least one code path; an
//! unregistered marker does not compile.

use std::cell::Cell;

macro_rules! registry {
    ($( $(#[$m:meta])* $variant:ident => {
        id: $id:expr,
        assumed: $assumed:expr,
        tests: $tests:expr,
        probe: $probe:expr,
        $(note: $note:expr,)?
        $(awaiting: $awaiting:expr,)?
        $(awaited_cover_gates: $cover:expr,)?
    } ),* $(,)?) => {
        /// A behavior implemented on an assumption no probe has confirmed.
        #[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord, serde::Serialize, serde::Deserialize)]
        #[repr(u16)]
        pub enum Assumption { $( $(#[$m])* $variant ),* }

        impl Assumption {
            /// Every entry, in registry order.
            pub const ALL: &'static [Assumption] = &[ $( Assumption::$variant ),* ];

            /// The entry's text.
            pub fn info(self) -> Info {
                match self {
                    $( Assumption::$variant => Info {
                        id: $id,
                        assumed: $assumed,
                        tests: $tests,
                        probe: $probe,
                        note: registry!(@note $($note)?),
                        awaiting: registry!(@awaiting $($awaiting)?),
                        awaited_cover_gates: registry!(@cover $($cover)?),
                    } ),*
                }
            }
        }
    };
    (@note) => { None };
    (@note $n:expr) => { Some($n) };
    (@awaiting) => { None };
    (@awaiting $w:expr) => { Some($w) };
    (@cover) => { false };
    (@cover $c:expr) => { $c };
}

/// What the registry says about one assumption.
#[derive(Debug, Clone, Copy)]
pub struct Info {
    /// The stable id: lower case words with hyphens.
    pub id: &'static str,
    /// The behavior assumed, in one line.
    pub assumed: &'static str,
    /// The Microsoft test(s) that need it.
    pub tests: &'static str,
    /// The probe wanted.
    pub probe: &'static str,
    /// An open point about the entry (a probe that contradicts it, say).
    pub note: Option<&'static str>,
    /// The corpus pin that will replace the assumption, when one is on its way. Required for an entry that
    /// names an al-runner issue (a runtime fix for a user issue that landed before its probe); `al-test-cli
    /// --awaiting-assumptions` fails once every awaited case is in the pinned corpus.
    pub awaiting: Option<Awaiting>,
    /// `awaited_cover_gates: true`: the awaited cases measure every shape the code paths that mark this entry run, so
    /// when they all pass the corpus bump deletes the entry and its marks by itself (ADR-081 decision 3,
    /// `al-test-cli/src/awaiting_remove.rs`). Set it only with `awaiting`, and only when the gates admit no shape the
    /// awaited cases leave unmeasured (recurring finding 24); a reviewer checks it with the entry.
    pub awaited_cover_gates: bool,
}

/// The corpus pin an assumption waits for.
#[derive(Debug, Clone, Copy)]
pub struct Awaiting {
    /// The al-runner issue number(s) the assumption serves; empty for a writer's probe that serves no issue.
    pub issues: &'static [u32],
    /// The corpus case(s) that will pin it, by key, not by path (`al-test-cli/src/awaiting.rs` reads them): a pending
    /// citation of the probe's test codeunit (`corpus-pr<N>:"<codeunit>"`, all its tests), of one test
    /// (`corpus-pr<N>:"<codeunit>"/<test>`) or of another object (`corpus-pr<N>:<kind>:"<object>"`, present or not),
    /// or a must-not-compile case by its stem (`must-not-compile:<stem>`). A probe with no open corpus pull request
    /// (never opened, or closed without landing) is `no-open-probe:<planned file stem>`: it never lands, and every
    /// run of the check warns about it.
    pub cases: &'static [&'static str],
    /// The day the entry started waiting, `YYYY-MM-DD` (`--awaiting-assumptions --summary` lists the oldest first).
    pub since: &'static str,
}

/// One sentence on what `w` waits for, for the generated table and `--list-assumptions`.
pub fn awaiting_text(w: &Awaiting) -> String {
    let issues: Vec<String> = w.issues.iter().map(u32::to_string).collect();
    let cases: Vec<String> = w.cases.iter().map(|f| format!("`{f}`")).collect();
    if issues.is_empty() {
        return format!("Awaiting since {}: {}.", w.since, cases.join(", "));
    }
    format!(
        "Awaiting since {}: al-runner issue{} {}, {}.",
        w.since,
        if w.issues.len() == 1 { "" } else { "s" },
        issues.join(", "),
        cases.join(", ")
    )
}

include!(concat!(env!("OUT_DIR"), "/assumption_registry.rs"));

/// The words of a [`HitBits`]: one bit per registry entry, so the set grows with the registry.
const HIT_WORDS: usize = Assumption::ALL.len().div_ceil(64);

/// The assumption marks as a bit set: bit `a as u32` for assumption `a`.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, Hash)]
pub struct HitBits(pub [u64; HIT_WORDS]);

impl HitBits {
    /// No marks.
    pub const EMPTY: HitBits = HitBits([0; HIT_WORDS]);

    /// The bit set with the mark of `a` added.
    #[inline]
    pub fn with(self, a: Assumption) -> HitBits {
        let mut w = self.0;
        let i = a as usize;
        w[i / 64] |= 1u64 << (i % 64);
        HitBits(w)
    }

    /// Whether the mark of `a` is set.
    #[inline]
    pub fn has(self, a: Assumption) -> bool {
        let i = a as usize;
        self.0[i / 64] & (1u64 << (i % 64)) != 0
    }

    /// The assumptions whose marks are set, in registry order.
    pub fn assumptions(self) -> impl Iterator<Item = Assumption> {
        Assumption::ALL.iter().copied().filter(move |a| self.has(*a))
    }

    /// The bit set with the marks of `o` taken out.
    #[inline]
    pub fn without(self, o: HitBits) -> HitBits {
        HitBits(std::array::from_fn(|i| self.0[i] & !o.0[i]))
    }
}

impl std::ops::BitOr for HitBits {
    type Output = HitBits;
    fn bitor(self, o: HitBits) -> HitBits {
        let mut w = self.0;
        for (a, b) in w.iter_mut().zip(o.0) {
            *a |= b;
        }
        HitBits(w)
    }
}

thread_local! {
    static HITS: Cell<HitBits> = const { Cell::new(HitBits::EMPTY) };
    /// While [`carrying`] runs: per open scope, the marks the enclosing scopes carry.
    static CARRYING: std::cell::RefCell<Vec<HitBits>> = const { std::cell::RefCell::new(Vec::new()) };
    /// While [`value_scope`] runs: per open scope, the marks of the marked values used in it (ADR-086 stage 1).
    static VALUE_SCOPES: std::cell::RefCell<Vec<HitBits>> = const { std::cell::RefCell::new(Vec::new()) };
    /// While an AL routine runs (al-vm `exec/reach.rs`): the uses of marked values are collected here for the running
    /// instruction, not set on the thread (ADR-086 step 3, the middle path).
    static COLLECT: Cell<bool> = const { Cell::new(false) };
    static REACHED: Cell<HitBits> = const { Cell::new(HitBits::EMPTY) };
    /// The marks of the running AL instruction's operands and its routine's context (al-vm `exec/reach.rs`): a row
    /// written now stores them ([`carried`]).
    static WRITE: Cell<HitSet> = const { Cell::new(HitSet::NONE) };
    /// The marks of the rows install code wrote ([`HitSet::installed`]) that were read since [`clear_install_rows_read`].
    static INSTALL_ROWS_READ: Cell<HitBits> = const { Cell::new(HitBits::EMPTY) };
    /// While [`every_use_flags`] runs: how many scopes are open.
    static EVERY_USE: Cell<u32> = const { Cell::new(0) };
}

/// Runs `run` with every use of a marked value flagging this thread, as in ADR-086 stage 1, also inside AL routines: the
/// test codeunit's OnRun, whose marks every test of the codeunit gets (al-testrun `run.rs`; OnRun scoping is a later
/// slice).
pub fn every_use_flags<T>(run: impl FnOnce() -> T) -> T {
    /// Closes the scope also when `run` unwinds.
    struct Close;
    impl Drop for Close {
        fn drop(&mut self) {
            EVERY_USE.with(|n| n.set(n.get() - 1));
        }
    }
    EVERY_USE.with(|n| n.set(n.get() + 1));
    let _close = Close;
    run()
}

/// al-vm `exec/reach.rs` starts (`true`) or ends collecting the uses of marked values for the AL instructions it follows.
pub fn reach_collect(on: bool) {
    COLLECT.with(|c| c.set(on));
}

/// The marks of the uses collected since the last call ([`marks_reach`] while al-vm collects); resets them.
#[inline]
pub fn take_reached() -> HitBits {
    REACHED.with(|r| r.replace(HitBits::EMPTY))
}

/// The marks a row written now stores besides those of [`carried`]'s scopes (al-vm `exec/reach.rs`).
#[inline]
pub fn set_write_marks(m: HitSet) {
    WRITE.with(|w| w.set(m));
}

/// A value that carries `bits` reached a sink (al-vm `exec/reach.rs`): inside a [`value_scope`] the innermost scope gets
/// them (its results carry them, as they carry the marked values it used); outside every scope this thread's marks (the
/// test's).
pub fn flag(bits: HitBits) {
    if !add_to_scope(bits) {
        set_hits(bits);
    }
}

/// Adds `bits` to the innermost open [`value_scope`]; false when none is open.
fn add_to_scope(bits: HitBits) -> bool {
    VALUE_SCOPES.with(|v| match v.borrow_mut().last_mut() {
        Some(top) => {
            *top = *top | bits;
            true
        }
        None => false,
    })
}

/// Runs `run` as a scope whose results are values that keep the marks of what it used (ADR-086 stage 1, the login
/// slice): a marked value used inside it ([`marks_reach`]: a marked row read, a marked WorkDate or global) adds its marks
/// to the scope, not to the thread. Gives the scope's marks; the caller puts them on the values the scope left.
pub fn value_scope<T>(run: impl FnOnce() -> T) -> (T, HitBits) {
    /// Closes the scope also when `run` unwinds.
    struct Close;
    impl Drop for Close {
        fn drop(&mut self) {
            VALUE_SCOPES.with(|v| v.borrow_mut().pop());
        }
    }
    VALUE_SCOPES.with(|v| v.borrow_mut().push(HitBits::EMPTY));
    let close = Close;
    let ran = run();
    let marks = VALUE_SCOPES.with(|v| v.borrow().last().copied().unwrap_or(HitBits::EMPTY));
    drop(close);
    (ran, marks)
}

/// A value that carries `bits` is used here (ADR-086): inside a [`value_scope`] its marks go to the innermost scope;
/// while al-vm follows an AL instruction outside install code ([`reach_collect`], [`carrying`]) and outside
/// [`every_use_flags`], to that instruction,
/// whose written values then carry them (step 3, the middle path); else to this thread's marks (the test's).
#[inline]
pub fn marks_reach(bits: HitBits) {
    if bits == HitBits::EMPTY || add_to_scope(bits) {
        return;
    }
    if COLLECT.with(Cell::get) && CARRYING.with(|c| c.borrow().is_empty()) && EVERY_USE.with(Cell::get) == 0 {
        REACHED.with(|r| r.set(r.get() | bits));
    } else {
        set_hits(bits);
    }
}

/// A stored row that rests on `set` is read (al-data `memory/row_writes.rs`): a use of its marks ([`marks_reach`]). A row
/// install code wrote ([`HitSet::installed`]) is also noted for [`install_rows_read`].
#[inline]
pub fn row_marks_reach(set: HitSet) {
    if set.is_none() {
        return;
    }
    let bits = set.bits();
    if set.is_installed() {
        INSTALL_ROWS_READ.with(|r| r.set(r.get() | bits));
    }
    marks_reach(bits);
}

/// The marks of the rows install code wrote that this thread read since [`clear_install_rows_read`]: the code that ran
/// since then read what the assumed install code left itself (al-vm `exec/reach.rs`, the refusal).
pub fn install_rows_read() -> HitBits {
    INSTALL_ROWS_READ.with(Cell::get)
}

/// A test starts (al-vm `exec/reach.rs` `start_test`): it has read no row yet.
pub fn clear_install_rows_read() {
    INSTALL_ROWS_READ.with(|r| r.set(HitBits::EMPTY));
}

/// The set a row written now rests on ([`carried`]); [`HitSet::installed`] when an install routine that hit an
/// assumption writes it ([`carrying`]).
pub fn carried_set() -> HitSet {
    let routine = CARRYING.with(|c| {
        c.borrow()
            .last()
            .map_or(HitBits::EMPTY, |&outer| outer | HITS.with(Cell::get))
    });
    let set = HitSet::of(carried());
    if routine == HitBits::EMPTY {
        set
    } else {
        set.installed()
    }
}

/// Sets the marks `bits` on this thread.
#[inline]
fn set_hits(bits: HitBits) {
    HITS.with(|h| h.set(h.get() | bits));
}

/// Runs `run` (one install routine) as a scope whose writes carry its hits ([`carried`]): it starts with none of its
/// own, and on exit the thread holds the marks it held before and the routine's. Gives the routine's hits.
pub fn carrying<T>(run: impl FnOnce() -> T) -> (T, HitBits) {
    /// Closes the scope also when `run` unwinds.
    struct Close(HitBits);
    impl Drop for Close {
        fn drop(&mut self) {
            CARRYING.with(|c| c.borrow_mut().pop());
            let hits = take_hit_bits();
            set_hits(self.0 | hits);
        }
    }
    let outer = carried();
    let close = Close(take_hit_bits());
    CARRYING.with(|c| c.borrow_mut().push(outer));
    let ran = run();
    let hits = HITS.with(Cell::get);
    drop(close);
    (ran, hits)
}

/// The marks a row written now carries: inside [`carrying`], the routine's hits so far and those of the routines it
/// runs in; inside [`value_scope`], the marks every open scope used so far (the written values may come from them); and
/// the marks of the running AL instruction's operands and routine context ([`set_write_marks`]).
#[inline]
pub fn carried() -> HitBits {
    let routine = CARRYING.with(|c| {
        c.borrow()
            .last()
            .map_or(HitBits::EMPTY, |&outer| outer | HITS.with(Cell::get))
    });
    let routine = routine | WRITE.with(Cell::get).bits();
    VALUE_SCOPES.with(|v| v.borrow().iter().fold(routine, |m, &s| m | s))
}

/// A set of marks as a small number (0 is none), so a stored row can hold one: [`HitSet::of`] interns the bits for the
/// process's lifetime, [`HitSet::bits`] reads them back. `Copy + Send + Sync`. A set also says whether install code wrote
/// the row that holds it ([`HitSet::installed`]): only a stored row's set does, and a join keeps it.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, Hash)]
pub struct HitSet(u32);

/// The interned sets: `HitSet(i)` is `sets[i - 1]`; append-only.
#[derive(Default)]
struct HitSets {
    sets: Vec<(HitBits, bool)>,
    index: std::collections::HashMap<(HitBits, bool), u32>,
}

static HIT_SETS: std::sync::LazyLock<std::sync::RwLock<HitSets>> = std::sync::LazyLock::new(Default::default);

impl HitSet {
    /// No marks.
    pub const NONE: HitSet = HitSet(0);

    /// The set of `bits`.
    pub fn of(bits: HitBits) -> HitSet {
        HitSet::intern((bits, false))
    }

    fn intern(key: (HitBits, bool)) -> HitSet {
        if key.0 == HitBits::EMPTY {
            return HitSet::NONE;
        }
        if let Some(&i) = HIT_SETS.read().expect("hit sets").index.get(&key) {
            return HitSet(i);
        }
        let mut w = HIT_SETS.write().expect("hit sets");
        if let Some(&i) = w.index.get(&key) {
            return HitSet(i);
        }
        w.sets.push(key);
        let i = u32::try_from(w.sets.len()).expect("fewer than 2^32 hit sets");
        w.index.insert(key, i);
        HitSet(i)
    }

    fn key(self) -> (HitBits, bool) {
        match self.0 {
            0 => (HitBits::EMPTY, false),
            i => HIT_SETS.read().expect("hit sets").sets[i as usize - 1],
        }
    }

    /// The same marks as the set of a row install code wrote ([`carried_set`]).
    pub fn installed(self) -> HitSet {
        HitSet::intern((self.bits(), true))
    }

    /// Whether install code wrote the row that holds the set ([`HitSet::installed`]).
    pub fn is_installed(self) -> bool {
        self.key().1
    }

    /// The marks of the set.
    pub fn bits(self) -> HitBits {
        self.key().0
    }

    /// Whether the set holds no mark.
    #[inline]
    pub fn is_none(self) -> bool {
        self.0 == 0
    }
}

impl std::ops::BitOr for HitSet {
    type Output = HitSet;
    fn bitor(self, o: HitSet) -> HitSet {
        match (self, o) {
            (a, b) if a == b || b.is_none() => a,
            (a, b) if a.is_none() => b,
            (a, b) => {
                let ((x, i), (y, j)) = (a.key(), b.key());
                HitSet::intern((x | y, i || j))
            }
        }
    }
}

/// Notes that the code path of `a` ran. Cheap: one thread-local read and write. The runner collects the
/// marks of each test with [`take_hits`].
#[inline]
pub fn assume(a: Assumption) {
    set_hits(HitBits::EMPTY.with(a));
}

/// [`assume`] that answers true, for a match guard that decides to take the assumed path.
#[inline]
pub fn hit(a: Assumption) -> bool {
    assume(a);
    true
}

/// Forgets the marks of this thread (a test is about to start).
pub fn clear_hits() {
    HITS.with(|h| h.set(HitBits::EMPTY));
}

/// The marks of this thread as a bit set (bit `a as u32` for assumption `a`); clears them. With [`add_hit_bits`], a
/// caller that replays a recorded run of code puts back the marks that run made.
pub fn take_hit_bits() -> HitBits {
    HITS.with(|h| h.replace(HitBits::EMPTY))
}

/// Adds the marks of the bit set `bits` (from [`take_hit_bits`]) to this thread's marks.
pub fn add_hit_bits(bits: HitBits) {
    set_hits(bits);
}

/// The marks of this thread since the last [`clear_hits`] or `take_hits`, in registry order; clears them.
pub fn take_hits() -> Vec<Assumption> {
    take_hit_bits().assumptions().collect()
}

pub use crate::inherited::{inherited_in, inherited_noted, inherited_summary, measured_in};

/// The entry with this id.
pub fn by_id(id: &str) -> Option<Assumption> {
    Assumption::ALL.iter().copied().find(|a| a.info().id == id)
}

/// The registry as the table `docs/probes-needed.md` holds between its markers.
pub fn markdown_table() -> String {
    let mut s = String::from("| Id | Assumed | Microsoft tests that need it | Probe wanted |\n|---|---|---|---|\n");
    for a in Assumption::ALL {
        let i = a.info();
        let cell = |t: &str| t.replace('|', "\\|");
        let note = i.note.map(|n| format!(" **{}**", cell(n))).unwrap_or_default();
        let awaiting = i
            .awaiting
            .map(|w| format!(" {}", cell(&awaiting_text(&w))))
            .unwrap_or_default();
        s.push_str(&format!(
            "| `{}` | {}{} | {} | {}{} |\n",
            i.id,
            cell(i.assumed),
            note,
            cell(i.tests),
            cell(i.probe),
            awaiting
        ));
    }
    s
}

/// The line before the generated table in `docs/probes-needed.md`.
pub const PROBES_TABLE_BEGIN: &str = "<!-- assumptions:begin (generated from crates/al-builtins/src/assumptions.rs; UPDATE_ASSUMPTIONS_DOC=1 cargo test -p al-builtins assumptions rewrites it) -->";
/// The line after it.
pub const PROBES_TABLE_END: &str = "<!-- assumptions:end -->";

/// `docs/probes-needed.md` (`text`) with the table between its two markers replaced by
/// [`markdown_table`]; the rest of the file is kept. `al-test-cli --assumptions-doc` writes it. The pull request that
/// changes the registry regenerates it (ADR-065 section 5); a test fails while it is stale.
pub fn probes_needed_doc(text: &str) -> Result<String, String> {
    let (Some(a), Some(b)) = (text.find("<!-- assumptions:begin"), text.find(PROBES_TABLE_END)) else {
        return Err("docs/probes-needed.md has no assumptions block: add the two marker lines".into());
    };
    if b < a {
        return Err("docs/probes-needed.md: the end marker comes before the begin marker".into());
    }
    Ok(format!(
        "{}{PROBES_TABLE_BEGIN}\n{}{PROBES_TABLE_END}{}",
        &text[..a],
        markdown_table(),
        &text[b + PROBES_TABLE_END.len()..]
    ))
}

/// The registry for `--list-assumptions`; `counts` gives, per id, (flagged passes, other tests that hit it)
/// of the last run.
pub fn listing(counts: &dyn Fn(&str) -> Option<(usize, usize)>) -> String {
    let mut s = String::new();
    for a in Assumption::ALL {
        let i = a.info();
        let hits = match counts(i.id) {
            Some((flagged, other)) => format!("{flagged} flagged passes, {other} other tests"),
            None => "not hit in the last run".to_string(),
        };
        s.push_str(&format!(
            "{}  ({hits})\n    assumed: {}\n    needed by: {}\n    probe wanted: {}\n",
            i.id, i.assumed, i.tests, i.probe
        ));
        if let Some(n) = i.note {
            s.push_str(&format!("    NOTE: {n}\n"));
        }
        if let Some(w) = &i.awaiting {
            s.push_str(&format!("    {}\n", awaiting_text(w)));
        }
    }
    s
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn probes_needed_doc_replaces_only_the_table_between_the_markers() {
        let text = format!("# Probes\n\nintro\n{PROBES_TABLE_BEGIN}\n| old |\n{PROBES_TABLE_END}\n\nrest\n");
        let new = probes_needed_doc(&text).unwrap();
        assert_eq!(
            new,
            format!(
                "# Probes\n\nintro\n{PROBES_TABLE_BEGIN}\n{}{PROBES_TABLE_END}\n\nrest\n",
                markdown_table()
            )
        );
        // Current text comes back unchanged.
        assert_eq!(probes_needed_doc(&new).unwrap(), new);
        assert!(probes_needed_doc("no markers here").is_err());
    }

    // ADR-086 stage 1: a marked value used inside a value scope marks the innermost scope, not the thread; rows written
    // inside carry every open scope's marks; outside every scope the use marks the thread. Path hits stay the thread's.
    #[test]
    fn a_marked_use_in_a_value_scope_marks_the_scope_and_what_it_writes() {
        let (a, b, c) = (
            Assumption::CodeCoverageSnapshotWhileLogging,
            Assumption::FeatureKeyEnabledModify,
            Assumption::ALL[2],
        );
        clear_hits();
        let ((), outer) = value_scope(|| {
            marks_reach(HitBits::EMPTY.with(a));
            assume(c);
            let ((), inner) = value_scope(|| {
                marks_reach(HitBits::EMPTY.with(b));
                assert_eq!(
                    carried(),
                    HitBits::EMPTY.with(a).with(b),
                    "a write carries every open scope's marks"
                );
            });
            assert_eq!(inner, HitBits::EMPTY.with(b));
            assert_eq!(
                carried(),
                HitBits::EMPTY.with(a),
                "the inner scope's marks stay with its caller"
            );
        });
        assert_eq!(outer, HitBits::EMPTY.with(a));
        assert_eq!(carried(), HitBits::EMPTY);
        assert_eq!(
            take_hit_bits(),
            HitBits::EMPTY.with(c),
            "only the path hit reached the thread"
        );
        marks_reach(HitBits::EMPTY.with(b));
        assert_eq!(
            take_hit_bits(),
            HitBits::EMPTY.with(b),
            "outside every scope a use marks the thread"
        );
    }

    // Outside a scope nothing is carried. Inside, the marks the routine hit so far; a nested scope also carries the outer
    // routine's; a scope after another carries none of the first one's. On exit the thread holds `before | hits`.
    #[test]
    fn carried_hits_are_the_routines_and_the_enclosing_routines() {
        let (a, b, c) = (
            Assumption::CodeCoverageSnapshotWhileLogging,
            Assumption::FeatureKeyEnabledModify,
            Assumption::ALL[2],
        );
        clear_hits();
        assume(c);
        assert_eq!(carried(), HitBits::EMPTY);
        let ((), hits) = carrying(|| {
            assert_eq!(carried(), HitBits::EMPTY, "the routine starts with none of its own");
            assume(a);
            assert_eq!(carried(), HitBits::EMPTY.with(a));
            let ((), inner) = carrying(|| {
                assert_eq!(
                    carried(),
                    HitBits::EMPTY.with(a),
                    "a nested routine carries the outer one's"
                );
                assume(b);
                assert_eq!(carried(), HitBits::EMPTY.with(a).with(b));
            });
            assert_eq!(inner, HitBits::EMPTY.with(b));
            assert_eq!(
                carried(),
                HitBits::EMPTY.with(a).with(b),
                "the outer routine holds the inner one's hits"
            );
        });
        assert_eq!(hits, HitBits::EMPTY.with(a).with(b));
        assert_eq!(carried(), HitBits::EMPTY);
        let (inside, second) = carrying(carried);
        assert_eq!(
            (inside, second),
            (HitBits::EMPTY, HitBits::EMPTY),
            "a routine after another carries none of its hits"
        );
        assert_eq!(take_hit_bits(), HitBits::EMPTY.with(a).with(b).with(c));
    }

    #[test]
    fn a_hit_set_reads_back_its_bits() {
        let b = HitBits::EMPTY.with(Assumption::FeatureKeyEnabledModify);
        assert_eq!(HitSet::of(b).bits(), b);
        assert_eq!(HitSet::of(b), HitSet::of(b));
        assert_eq!(HitSet::of(HitBits::EMPTY), HitSet::NONE);
        assert_eq!(HitSet::NONE.bits(), HitBits::EMPTY);
        let both = b.with(Assumption::CodeCoverageSnapshotWhileLogging);
        assert_eq!((HitSet::of(b) | HitSet::of(both)).bits(), both);
        // A row install code wrote: the same marks, a set of its own, kept by a join.
        let row = HitSet::of(b).installed();
        assert_eq!(row.bits(), b);
        assert!(row.is_installed() && !HitSet::of(b).is_installed() && !HitSet::NONE.installed().is_installed());
        assert!((row | HitSet::of(both)).is_installed() && (HitSet::of(both) | row).is_installed());
        assert!(!(HitSet::of(b) | HitSet::of(both)).is_installed());
    }

    #[test]
    fn marks_are_collected_per_thread_and_cleared() {
        clear_hits();
        assume(Assumption::FeatureKeyEnabledModify);
        assume(Assumption::FeatureKeyEnabledModify);
        assume(Assumption::CodeCoverageSnapshotWhileLogging);
        // In registry order, the order of the ids.
        assert_eq!(
            take_hits(),
            vec![
                Assumption::CodeCoverageSnapshotWhileLogging,
                Assumption::FeatureKeyEnabledModify
            ]
        );
        assert!(take_hits().is_empty());
        assume(Assumption::FeatureKeyEnabledModify);
        std::thread::spawn(|| assert!(take_hits().is_empty())).join().unwrap();
        clear_hits();
    }

    #[test]
    fn ids_are_unique_stable_words() {
        let mut ids: Vec<&str> = Assumption::ALL.iter().map(|a| a.info().id).collect();
        for id in &ids {
            assert!(
                !id.is_empty() && id.chars().all(|c| c.is_ascii_lowercase() || c == '-'),
                "{id}"
            );
        }
        ids.sort();
        ids.dedup();
        assert_eq!(ids.len(), Assumption::ALL.len());
        assert!(Assumption::ALL.len() <= 64 * HIT_WORDS, "the marks are a HitBits");
        for a in Assumption::ALL {
            assert_eq!(by_id(a.info().id), Some(*a));
        }
    }

    /// Each entry's file is named after its id, so two entries with one id are one file (a conflict git shows),
    /// and the registry order is the order of the ids.
    #[test]
    fn each_entry_is_the_file_named_after_its_id() {
        let dir = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("src/assumptions");
        let mut names: Vec<String> = std::fs::read_dir(&dir)
            .expect("src/assumptions")
            .map(|e| e.unwrap().file_name().to_string_lossy().into_owned())
            .collect();
        names.sort();
        let ids: Vec<String> = Assumption::ALL.iter().map(|a| format!("{}.rs", a.info().id)).collect();
        assert_eq!(names, ids, "src/assumptions holds exactly one file `<id>.rs` per entry");
    }

    /// Every `*.rs` file under `crates/*/src`.
    fn sources() -> Vec<(std::path::PathBuf, String)> {
        let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("..");
        let mut out = Vec::new();
        let mut stack = vec![root];
        while let Some(d) = stack.pop() {
            let Ok(rd) = std::fs::read_dir(&d) else { continue };
            for e in rd.flatten() {
                let p = e.path();
                let name = p.file_name().and_then(|n| n.to_str()).unwrap_or("");
                if p.is_dir() {
                    if matches!(name, "target" | "tests" | ".git" | "corpus") {
                        continue;
                    }
                    stack.push(p);
                } else if name.ends_with(".rs") && p.components().any(|c| c.as_os_str() == "src") {
                    if let Ok(t) = std::fs::read_to_string(&p) {
                        out.push((p, t));
                    }
                }
            }
        }
        out
    }

    #[test]
    fn every_entry_is_marked_somewhere() {
        let files = sources();
        let mut unused = Vec::new();
        for a in Assumption::ALL {
            let needle = format!("Assumption::{a:?}");
            let used = files
                .iter()
                .filter(|(p, _)| {
                    !p.ends_with("assumptions.rs") && !p.parent().is_some_and(|d| d.ends_with("assumptions"))
                })
                .any(|(_, t)| t.contains(&needle));
            if !used {
                unused.push(a.info().id);
            }
        }
        assert!(
            unused.is_empty(),
            "registered but never marked by a code path (delete the entry or add the marker): {unused:?}"
        );
    }

    /// The al-runner issue numbers a text names: `al-runner issue 5806`, `al-runner issues 5606, 5641`,
    /// `al-runner 5808`, `al-runner #5808`.
    fn al_runner_issues(text: &str) -> Vec<u32> {
        let mut out = Vec::new();
        for (at, _) in text.match_indices("al-runner") {
            let rest = text[at + "al-runner".len()..].trim_start();
            let rest = rest
                .strip_prefix("issues")
                .or_else(|| rest.strip_prefix("issue"))
                .unwrap_or(rest)
                .trim_start();
            // A list of numbers: `5606, 5641`, `#5606 and #5641`.
            let mut s = rest;
            loop {
                let t = s.trim_start_matches(['#', ' ']);
                let digits: String = t.chars().take_while(char::is_ascii_digit).collect();
                let Ok(n) = digits.parse() else { break };
                out.push(n);
                s = &t[digits.len()..];
                s = s
                    .strip_prefix(", ")
                    .or_else(|| s.strip_prefix(" and "))
                    .or_else(|| s.strip_prefix(" or "))
                    .unwrap_or("");
            }
        }
        out
    }

    #[test]
    fn al_runner_issue_references_are_read() {
        assert_eq!(al_runner_issues("as BC does (al-runner issue 5806)"), vec![5806]);
        assert_eq!(
            al_runner_issues("al-runner issues 5606, 5641 and 5700"),
            vec![5606, 5641, 5700]
        );
        assert_eq!(al_runner_issues("Repeater (al-runner 5808)"), vec![5808]);
        assert_eq!(al_runner_issues("al-runner #5808"), vec![5808]);
        assert!(al_runner_issues("AL Runner v2 does it, al-runner-rs too").is_empty());
    }

    /// The problem of an entry that sets `awaited_cover_gates` without `awaiting`.
    fn cover_problem(id: &str, awaiting: Option<&Awaiting>, cover: bool) -> Option<String> {
        (cover && awaiting.is_none()).then(|| {
            format!("{id}: `awaited_cover_gates: true` without `awaiting`: no awaited case measures the gates")
        })
    }

    /// The problems of one entry's `awaiting`, given the al-runner issues its texts and docs name.
    fn awaiting_problems(id: &str, awaiting: Option<&Awaiting>, named: &[u32]) -> Vec<String> {
        let mut out = Vec::new();
        let Some(w) = awaiting else {
            if !named.is_empty() {
                out.push(format!(
                    "{id}: names al-runner issue(s) {named:?} but has no `awaiting` (a runtime fix for a user issue must say which corpus pin replaces it)"
                ));
            }
            return out;
        };
        // An entry may await a corpus pin that serves no al-runner issue: a writer's probe of an unprobed assumption (corpus PR 737 for
        // the HTTP entries, 2026-10-25). Its issues list is then empty.
        for n in named {
            if !w.issues.contains(n) {
                out.push(format!(
                    "{id}: names al-runner issue {n}, which `awaiting` does not list"
                ));
            }
        }
        // The form of each case is checked where it is read (`al-test-cli/src/awaiting.rs`, `parse`).
        if w.cases.is_empty() {
            out.push(format!("{id}: `awaiting` names no corpus case"));
        }
        let b = w.since.as_bytes();
        let date = b.len() == 10
            && b[4] == b'-'
            && b[7] == b'-'
            && b.iter()
                .enumerate()
                .all(|(i, c)| i == 4 || i == 7 || c.is_ascii_digit());
        if !date {
            out.push(format!("{id}: `awaiting.since` `{}` is not a date YYYY-MM-DD", w.since));
        }
        out
    }

    const SAMPLE: Awaiting = Awaiting {
        issues: &[5806],
        cases: &[concat!("corpus", r#"-pr1:"Bg X""#)],
        since: "2026-10-24",
    };

    #[test]
    fn an_entry_that_names_an_al_runner_issue_must_await_its_pin() {
        assert_eq!(awaiting_problems("a", None, &[]), Vec::<String>::new());
        assert_eq!(awaiting_problems("a", None, &[5806]).len(), 1);
        assert!(awaiting_problems("a", Some(&SAMPLE), &[5806]).is_empty());
        assert_eq!(awaiting_problems("a", Some(&SAMPLE), &[5806, 5807]).len(), 1);
        let bad = Awaiting {
            issues: &[],
            cases: &[],
            since: "24.10.2026",
        };
        assert_eq!(awaiting_problems("a", Some(&bad), &[]).len(), 2);
    }

    #[test]
    fn awaited_cover_gates_needs_awaiting() {
        assert_eq!(cover_problem("a", None, false), None);
        assert_eq!(cover_problem("a", Some(&SAMPLE), true), None);
        assert_eq!(
            cover_problem("a", None, true).as_deref(),
            Some("a: `awaited_cover_gates: true` without `awaiting`: no awaited case measures the gates")
        );
    }

    /// The lines of `docs/probes-needed.md` outside the generated table that name the entry `id` (in backticks).
    fn doc_lines_naming<'a>(doc: &'a str, id: &str) -> Vec<&'a str> {
        let needle = format!("`{id}`");
        let (a, b) = (doc.find("<!-- assumptions:begin"), doc.find(PROBES_TABLE_END));
        doc.lines()
            .filter(|l| l.contains(&needle))
            .filter(|l| {
                let at = l.as_ptr() as usize - doc.as_ptr() as usize;
                !matches!((a, b), (Some(a), Some(b)) if at >= a && at <= b)
            })
            .collect()
    }

    #[test]
    fn every_entry_that_names_an_al_runner_issue_awaits_its_pin() {
        let path = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../../docs/probes-needed.md");
        let doc = std::fs::read_to_string(&path).expect("docs/probes-needed.md");
        let mut problems = Vec::new();
        for a in Assumption::ALL {
            let i = a.info();
            let mut named = Vec::new();
            for t in [i.assumed, i.tests, i.probe, i.note.unwrap_or("")] {
                named.extend(al_runner_issues(t));
            }
            for l in doc_lines_naming(&doc, i.id) {
                named.extend(al_runner_issues(l));
            }
            named.sort();
            named.dedup();
            problems.extend(awaiting_problems(i.id, i.awaiting.as_ref(), &named));
            problems.extend(cover_problem(i.id, i.awaiting.as_ref(), i.awaited_cover_gates));
        }
        assert!(problems.is_empty(), "{}", problems.join("\n"));
    }

    #[test]
    fn the_table_and_listing_name_what_an_entry_awaits() {
        let s = awaiting_text(&SAMPLE);
        assert_eq!(
            s,
            concat!(
                "Awaiting since 2026-10-24: al-runner issue 5806, `",
                "corpus",
                r#"-pr1:"Bg X"`."#
            )
        );
    }

    /// The table is generated from the registry. The pull request that changes the registry regenerates it (ADR-065
    /// section 5: no bot writes to main), so a stale table fails, as `builtin_ids_current` does for `builtin_ids.rs`.
    /// `UPDATE_ASSUMPTIONS_DOC=1` (or `al-test-cli --root . --assumptions-doc`) rewrites it.
    #[test]
    fn the_table_in_probes_needed_is_generated_from_the_registry() {
        let path = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../../docs/probes-needed.md");
        let text = std::fs::read_to_string(&path).expect("docs/probes-needed.md");
        let want = probes_needed_doc(&text).unwrap_or_else(|e| panic!("{e}"));
        if want != text {
            if std::env::var_os("UPDATE_ASSUMPTIONS_DOC").is_some() {
                std::fs::write(&path, want).expect("write docs/probes-needed.md");
            } else {
                panic!(
                    "the assumptions table of docs/probes-needed.md is out of date: regenerate it in this pull request with `al-test-cli --root . --assumptions-doc` (or UPDATE_ASSUMPTIONS_DOC=1 cargo test -p al-builtins assumptions)"
                );
            }
        }
    }
}
