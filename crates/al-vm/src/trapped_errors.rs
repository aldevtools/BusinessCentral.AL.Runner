//! What a test that failed on an unhandled UI call reports about the errors before it (al-runner issue 12632). Code
//! often catches an error, or collects it, and then shows it on a page: the failure names the page, not the error.
//!
//! What is kept is report text only: AL code never reads it, and no result depends on it. A write of the last error
//! moves the one it replaces into the kept ones, so a test that passes pays no copy; the lines are made at a failure.
//! The session's last error itself ([`LastError`], which AL code does read) is owned here, so that no write can skip
//! this. Entry points: `replace_last_error`, `park_last_error` and `unpark_last_error` (state put aside and back),
//! `keep_collected`, `reset_test_errors`, `restart_trapped_errors`, `errors_before_failure`.

use std::collections::VecDeque;

use al_builtins::native::AlError;
use al_builtins::value::Value;

use crate::Session;

/// How many caught errors, and how many discarded collected errors, a report shows.
const SHOWN: usize = 3;
/// How much of one error's text a report shows.
const SHOWN_CHARS: usize = 500;

/// The session's last error (`GetLastErrorText`). It reads as the `AlError` it holds; every write is a method of this
/// module. A clone is for the login image, which puts a session's state back as it was.
#[derive(Clone)]
pub struct LastError(AlError);

/// The state lines and the login key print the error itself.
impl std::fmt::Debug for LastError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        self.0.fmt(f)
    }
}

impl LastError {
    /// That of a new session: none.
    pub(crate) fn of_new_session() -> Self {
        LastError(AlError::default())
    }
}

impl std::ops::Deref for LastError {
    type Target = AlError;

    fn deref(&self) -> &AlError {
        &self.0
    }
}

#[derive(Debug, Default)]
pub(crate) struct TrappedErrors {
    /// The last error was there before the test's own code ran: not one the test caught.
    inherited: bool,
    /// Last errors that another one replaced, newest first.
    earlier: VecDeque<AlError>,
    /// Collected errors that left their scope, oldest first: the first `SHOWN` are kept.
    collected: VecDeque<Value>,
    collected_more: u64,
    /// `Session::caught_errors` when the test started.
    caught_at_start: u64,
}

impl Session {
    /// A test starts: no last error, and nothing kept from before it.
    pub fn reset_test_errors(&mut self) {
        self.last_error.0 = AlError::default();
        self.restart_trapped_errors();
    }

    /// The test's own code starts now: what the runner's steps before it caught is not the test's. The last error itself
    /// stays.
    pub(crate) fn restart_trapped_errors(&mut self) {
        self.trapped = TrappedErrors {
            inherited: !self.last_error.message.is_empty(),
            caught_at_start: self.caught_errors(),
            ..Default::default()
        };
    }

    /// `e` becomes the last error; the one it replaces is kept for the report.
    pub fn replace_last_error(&mut self, e: AlError) {
        let old = std::mem::replace(&mut self.last_error.0, e);
        if !std::mem::take(&mut self.trapped.inherited) && !old.message.is_empty() {
            self.trapped.earlier.push_front(old);
            self.trapped.earlier.truncate(SHOWN);
        }
    }

    /// Takes the last error away to put it aside with other session state: nothing replaces it, nothing is kept.
    pub(crate) fn park_last_error(&mut self) -> AlError {
        std::mem::take(&mut self.last_error.0)
    }

    /// Puts a parked last error back, or that of a kept state; answers the one it takes the place of.
    pub(crate) fn unpark_last_error(&mut self, parked: AlError) -> AlError {
        std::mem::replace(&mut self.last_error.0, parked)
    }

    /// Notes that a read of the last error carries the assumption `a`.
    pub(crate) fn mark_last_error_read(&mut self, a: al_builtins::assumptions::Assumption) {
        self.last_error.0.read_hits = self.last_error.0.read_hits.with(a);
    }

    /// Collected errors that their scope gives up: a failed or finished scope, or a clear.
    pub(crate) fn keep_collected(&mut self, errors: impl IntoIterator<Item = Value>) {
        for e in errors {
            if self.trapped.collected.len() < SHOWN {
                self.trapped.collected.push_back(e);
            } else {
                self.trapped.collected_more += 1;
            }
        }
    }

    /// The report lines of a test that failed with `failure`: empty unless it is a UI call that no handler took. The
    /// caught errors come newest first.
    pub fn errors_before_failure(&self, failure: Option<&AlError>) -> Vec<String> {
        let Some(failure) = failure.filter(|f| f.message.contains("Unhandled UI: ")) else {
            return Vec::new();
        };
        let mut lines = Vec::new();
        let current = (!self.trapped.inherited).then_some(&self.last_error.0);
        let kept = current.into_iter().chain(&self.trapped.earlier);
        // One that repeats the failure line adds nothing: neither listed nor counted as left out.
        let (repeats, others): (Vec<&AlError>, Vec<&AlError>) = kept
            .filter(|e| !e.message.is_empty())
            .partition(|e| e.message == failure.message);
        let caught: Vec<&AlError> = others.into_iter().take(SHOWN).collect();
        for e in &caught {
            let marked;
            let text = if al_builtins::native::text_unpinned(e) {
                marked = al_builtins::native::unpinned_failure_text(e);
                &marked
            } else {
                &e.message
            };
            lines.push(line("caught", text, &e.call_stack));
        }
        let total = self.caught_errors().saturating_sub(self.trapped.caught_at_start);
        let more = total.saturating_sub((caught.len() + repeats.len()) as u64);
        if !caught.is_empty() && more > 0 {
            lines.push(format!("{more} more caught errors not shown"));
        }
        // Every scope is closed by the time a test has failed, so all of them are here.
        for v in &self.trapped.collected {
            let Some(text) = al_builtins::errorinfo::message_of(v) else {
                continue;
            };
            let stack = match v {
                Value::Library(_, cell) => al_builtins::errorinfo::callstack_of(cell),
                _ => None,
            };
            lines.push(line("collected", &text, stack.as_deref().unwrap_or_default()));
        }
        let more = self.trapped.collected_more;
        if more > 0 {
            lines.push(format!("{more} more collected errors not shown"));
        }
        lines
    }
}

/// One error: its text on one line, and the routine that raised it (the innermost frame of its call stack).
fn line(how: &str, text: &str, call_stack: &str) -> String {
    let mut shown: String = text
        .chars()
        .take(SHOWN_CHARS)
        .collect::<String>()
        .replace(['\r', '\n'], " ");
    if text.chars().nth(SHOWN_CHARS).is_some() {
        shown.push_str("...");
    }
    match call_stack.lines().next().map(str::trim).filter(|f| !f.is_empty()) {
        Some(frame) => format!("{how} before the failure: {shown} ({frame})"),
        None => format!("{how} before the failure: {shown}"),
    }
}
