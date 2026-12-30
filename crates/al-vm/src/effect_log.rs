//! The effect log (ADR-087): what a session did between two points, in order. One owner records, at the dispatch
//! points, the effects later code or the test can see. A gate that asks "what ran since X" takes a [`Mark`] at X and reads
//! the [`Window`] since it. Step 1 of the ADR: the log records and nothing reads it yet, so it decides no result.
//!
//! What it holds:
//! - **Class counts**, always on ([`Counts`]): one add per effect.
//! - **Entries**, only while a mark is open: an append-only list of small `Copy` values ([`Entry`]). With no open mark a
//!   dispatch point pays one branch. The list is emptied when the last mark closes.
//!
//! Where the entries come from (one line per dispatch point; a new one is added here and nowhere else):
//! - `Run` begin and end: `Session::call_as` (lib.rs), the entry of every call the runtime or the runner starts, and the
//!   used TryFunction call of the executor (interp.rs). A plain procedure call writes no entry (the log holds no depth).
//! - `Write`: `Session::push_write` (records/stale.rs), the one place a Record write to the database store is noted.
//! - `TxEnd`: `Session::commit_transaction` (transactions.rs) and `Session::rollback_transaction` (lib.rs).
//! - `Caught`: `Session::catch_error` and `set_last_error_of_builtin` (caught_errors.rs).
//! - `Opaque`: [`EffectLog::opaque`], for code the runtime cannot name. No dispatch point calls it yet.
//!
//! A window is **unknown** ([`Window::unknown`]) when the log cannot say that it holds everything: a run without a role,
//! an `Opaque` entry, more entries than [`MAX_ENTRIES`], or a write to the store that did not pass `push_write` (the
//! `before` and `after` counters of the entries do not chain from the mark's to the store's change counter, as
//! `Session::writes_all_noted` checks for `OpenTx::writes`). A reader of an unknown window keeps main's answer.
//!
//! Not in step 1 (each comes with its first reader): what ended a transaction and what caught an error ("by what"), the
//! row key of a write, `Builtin` entries, and `Window::matches`.

use crate::state::TxWriteKind;

/// The entries one window may hold. Over it the log stops recording and every open window is unknown, so a reader keeps
/// main's answer. The number only bounds memory.
pub(crate) const MAX_ENTRIES: usize = 1 << 20;

/// What started a run. Never a call depth: a plain procedure call has no role and writes no entry.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Role {
    /// A table, page or report trigger (`records::run_trigger`, `pages::page_trigger`).
    Trigger,
    /// An event subscriber (`dispatch::raise`).
    Subscriber,
    /// A UI handler of a test (`ui.rs`).
    Handler,
    /// The OnRun trigger of `Codeunit.Run` (`transactions::codeunit_run`).
    OnRun,
    /// A TryFunction call whose result is used (interp.rs).
    TryFunction,
    /// A step of the test runner: a test method (al-testrun `runtime/run.rs`).
    RunnerStep,
    /// A caller of `Session::call` that names no role yet. A window that holds one is unknown.
    Unnamed,
}

/// How a run ended.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum RunEnded {
    Returned,
    /// An AL error left the routine.
    Error,
    /// A refusal or another signal left the routine.
    Stopped,
}

/// One effect.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Entry {
    RunBegin {
        role: Role,
        object: u32,
        routine: u32,
    },
    RunEnd {
        role: Role,
        ended: RunEnded,
    },
    /// A Record write to the database store: `table` is the table's object index (as `TxWrite::table`), `before` and
    /// `after` are the store's change counter around it.
    Write {
        table: u32,
        kind: TxWriteKind,
        before: u64,
        after: u64,
    },
    /// A commit (`commit`) or a rollback; `before` and `after` are the store's change counter around it.
    TxEnd {
        commit: bool,
        before: u64,
        after: u64,
    },
    /// AL code caught an error.
    Caught,
    /// The runtime ran something it cannot name.
    Opaque {
        reason: &'static str,
    },
}

/// How many effects of each class the session had so far. Always on.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Counts {
    pub commits: u64,
    pub rollbacks: u64,
    pub caught: u64,
    pub writes: u64,
}

/// A position in the log, open until [`EffectLog::close`] takes it. Not `Clone`: one open, one close.
#[derive(Debug)]
pub struct Mark {
    /// The number of entries recorded in the session before the mark.
    at: u64,
    /// The store's change counter at the mark.
    counter: u64,
}

/// See the module text.
#[derive(Debug, Default)]
pub(crate) struct EffectLog {
    counts: Counts,
    entries: Vec<Entry>,
    /// The number of entries recorded before `entries[0]`.
    base: u64,
    /// How many marks are open.
    open: u32,
    /// Entries were dropped since the list was last empty (`MAX_ENTRIES`).
    overflowed: bool,
    /// How many DeleteAll and Truncate calls the session made on stored tables.
    set_deletes: u64,
}

impl EffectLog {
    pub(crate) fn counts(&self) -> Counts {
        self.counts
    }

    /// The number of DeleteAll and Truncate calls on stored tables so far, also those that matched no row.
    pub(crate) fn set_deletes(&self) -> u64 {
        self.set_deletes
    }

    /// Whether a mark is open: the one branch a dispatch point pays when none is.
    #[inline(always)]
    pub(crate) fn recording(&self) -> bool {
        self.open != 0
    }

    #[inline]
    fn push(&mut self, e: Entry) {
        if !self.recording() {
            return;
        }
        if self.entries.len() >= MAX_ENTRIES {
            self.overflowed = true;
            return;
        }
        self.entries.push(e);
    }

    pub(crate) fn mark(&mut self, counter: u64) -> Mark {
        self.open += 1;
        Mark {
            at: self.base + self.entries.len() as u64,
            counter,
        }
    }

    pub(crate) fn close(&mut self, mark: Mark) {
        let Mark { .. } = mark;
        self.open -= 1;
        if self.open == 0 {
            self.base += self.entries.len() as u64;
            self.entries.clear();
            self.overflowed = false;
        }
    }

    /// The entries since `mark`; `counter` is the store's change counter now.
    pub(crate) fn window(&self, mark: &Mark, counter: u64) -> Window<'_> {
        let entries = &self.entries[(mark.at - self.base) as usize..];
        Window {
            entries,
            unknown: self.unknown(entries, mark.counter, counter),
        }
    }

    fn unknown(&self, entries: &[Entry], mut at: u64, now: u64) -> Option<&'static str> {
        if self.overflowed {
            return Some("more entries than the log holds");
        }
        for e in entries {
            match *e {
                Entry::RunBegin {
                    role: Role::Unnamed, ..
                }
                | Entry::RunEnd {
                    role: Role::Unnamed, ..
                } => {
                    return Some("a run whose caller names no role");
                }
                Entry::Opaque { reason } => return Some(reason),
                Entry::Write { before, after, .. } | Entry::TxEnd { before, after, .. } => {
                    if before != at {
                        return Some("a write to the store that is not in the log");
                    }
                    at = after;
                }
                Entry::RunBegin { .. } | Entry::RunEnd { .. } | Entry::Caught => {}
            }
        }
        (at != now).then_some("a write to the store that is not in the log")
    }

    #[inline]
    pub(crate) fn run_begin(&mut self, role: Role, object: usize, routine: usize) {
        if self.recording() {
            self.push(Entry::RunBegin {
                role,
                object: object as u32,
                routine: routine as u32,
            });
        }
    }

    #[inline]
    pub(crate) fn run_end(&mut self, role: Role, ended: impl FnOnce() -> RunEnded) {
        if self.recording() {
            self.push(Entry::RunEnd { role, ended: ended() });
        }
    }

    #[inline]
    pub(crate) fn write(&mut self, table: u32, kind: TxWriteKind, before: u64, after: u64) {
        self.counts.writes += 1;
        if matches!(kind, TxWriteKind::DeleteAll | TxWriteKind::Truncate) {
            self.set_deletes += 1;
        }
        self.push(Entry::Write {
            table,
            kind,
            before,
            after,
        });
    }

    /// A bulk write (ModifyAll, DeleteAll, Truncate, Rename) is noted before the store changes: at the end of the call
    /// its entry gets the counter then. Nothing changes when another write or a transaction end was logged after it: the
    /// chain of those entries decides whether the window is known.
    pub(crate) fn bulk_ended(&mut self, table: u32, kind: TxWriteKind, counter: u64) {
        let last = (self.entries.iter_mut().rev()).find(|e| matches!(e, Entry::Write { .. } | Entry::TxEnd { .. }));
        if let Some(Entry::Write {
            table: t,
            kind: k,
            after,
            ..
        }) = last
            && *t == table
            && *k == kind
        {
            *after = counter;
        }
    }

    pub(crate) fn tx_end(&mut self, commit: bool, before: u64, after: u64) {
        if commit {
            self.counts.commits += 1;
        } else {
            self.counts.rollbacks += 1;
        }
        self.push(Entry::TxEnd { commit, before, after });
    }

    pub(crate) fn caught(&mut self) {
        self.counts.caught += 1;
        self.push(Entry::Caught);
    }

    /// The runtime ran something it cannot name (a .NET call, a background session, a host call): every open window is
    /// unknown from here.
    #[allow(dead_code)] // No dispatch point of step 1 calls it; the tests do.
    pub(crate) fn opaque(&mut self, reason: &'static str) {
        self.push(Entry::Opaque { reason });
    }
}

/// How a routine's result ends its run.
pub(crate) fn ended<T>(r: &Result<T, al_builtins::native::Signal>) -> RunEnded {
    match r {
        Ok(_) => RunEnded::Returned,
        Err(al_builtins::native::Signal::Error(_)) => RunEnded::Error,
        Err(_) => RunEnded::Stopped,
    }
}

/// The effects since a mark.
#[derive(Debug)]
pub struct Window<'a> {
    entries: &'a [Entry],
    unknown: Option<&'static str>,
}

impl Window<'_> {
    /// Why the log cannot say that the window holds everything that ran; `None` when it can.
    pub fn unknown(&self) -> Option<&'static str> {
        self.unknown
    }

    /// Nothing ran since the mark, and the log knows it.
    pub fn is_empty(&self) -> bool {
        self.unknown.is_none() && self.entries.is_empty()
    }

    /// The entries, for the tests of the dispatch points. A gate does not walk them (ADR-087 section 2).
    #[cfg(test)]
    pub(crate) fn entries(&self) -> &[Entry] {
        self.entries
    }

    /// The differential mode of step 1: the window's entries per class, to compare with the counters the session keeps
    /// today, and its length.
    pub(crate) fn tally(&self) -> (Counts, usize) {
        let mut c = Counts::default();
        for e in self.entries {
            match e {
                Entry::Write { .. } => c.writes += 1,
                Entry::TxEnd { commit: true, .. } => c.commits += 1,
                Entry::TxEnd { commit: false, .. } => c.rollbacks += 1,
                Entry::Caught => c.caught += 1,
                Entry::RunBegin { .. } | Entry::RunEnd { .. } | Entry::Opaque { .. } => {}
            }
        }
        (c, self.entries.len())
    }
}

/// The differential mode of step 1 (ADR-087 section 6): the counters the session keeps today, taken where a mark opens.
#[derive(Debug)]
pub struct Check {
    mark: Mark,
    commits: u64,
    rollbacks: u64,
    caught: u64,
    counts: Counts,
}

/// What [`crate::Session::effect_check_end`] found.
#[derive(Debug, PartialEq, Eq)]
pub struct Checked {
    /// The entries of the window.
    pub entries: usize,
    /// Why the window is unknown (`Window::unknown`).
    pub unknown: Option<&'static str>,
    /// The classes whose entries, or whose always-on count, differ from the session's own counter: a dispatch point is
    /// missing. Empty when the log is complete for the window.
    pub differs: Vec<String>,
}

impl crate::Session {
    /// Opens a mark of the effect log (ADR-087).
    pub fn effect_mark(&mut self) -> Mark {
        let counter = self.store.change_counter();
        self.effect_log.mark(counter)
    }

    /// The effects since `mark`.
    pub fn effect_window(&self, mark: &Mark) -> Window<'_> {
        self.effect_log.window(mark, self.store.change_counter())
    }

    /// Closes `mark`. The log drops its entries when no mark is open.
    pub fn effect_close(&mut self, mark: Mark) {
        self.effect_log.close(mark);
    }

    /// Starts a differential check: a mark, and today's counters at it.
    pub fn effect_check_begin(&mut self) -> Check {
        Check {
            mark: self.effect_mark(),
            commits: self.commits,
            rollbacks: self.rollbacks,
            caught: self.caught_errors,
            counts: self.effect_log.counts(),
        }
    }

    /// Ends a differential check: compares the window's entries and the always-on counts with today's counters
    /// (`Session::commits`, `rollbacks`, `caught_errors`) and reads whether the window is known (the store's change counter).
    pub fn effect_check_end(&mut self, check: Check) -> Checked {
        let now = self.effect_log.counts();
        let window = self.effect_window(&check.mark);
        let (tally, entries) = window.tally();
        let unknown = window.unknown();
        let overflowed = self.effect_log.overflowed;
        let mut differs = Vec::new();
        for (class, old, counted, logged) in [
            (
                "commits",
                self.commits - check.commits,
                now.commits - check.counts.commits,
                tally.commits,
            ),
            (
                "rollbacks",
                self.rollbacks - check.rollbacks,
                now.rollbacks - check.counts.rollbacks,
                tally.rollbacks,
            ),
            (
                "caught",
                self.caught_errors - check.caught,
                now.caught - check.counts.caught,
                tally.caught,
            ),
            (
                "writes",
                now.writes - check.counts.writes,
                now.writes - check.counts.writes,
                tally.writes,
            ),
        ] {
            if old != counted || (!overflowed && old != logged) {
                differs.push(format!("{class}: session {old}, counts {counted}, entries {logged}"));
            }
        }
        self.effect_close(check.mark);
        Checked {
            entries,
            unknown,
            differs,
        }
    }
}

#[cfg(test)]
mod tests;
