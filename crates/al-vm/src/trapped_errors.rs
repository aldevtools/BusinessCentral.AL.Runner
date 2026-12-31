//! What a test that failed on an unhandled UI call reports about the errors before it (al-runner issue 12632). Code
//! often catches an error, or collects it, and then shows it on a page: the failure names the page, not the error.
//!
//! Report text only: AL code never reads what is kept here, and no result depends on it. A catch moves the error it
//! replaces into the kept ones, so a test that passes pays no copy; the lines are made at a failure. Entry points:
//! `replace_last_error`, `keep_collected`, `reset_test_errors`, `errors_before_failure`.

use std::collections::VecDeque;

use al_builtins::native::AlError;
use al_builtins::value::Value;

use crate::Session;

/// How many caught errors, and how many discarded collected errors, a report shows.
const SHOWN: usize = 3;
/// How much of one error's text a report shows.
const SHOWN_CHARS: usize = 500;

#[derive(Debug, Default)]
pub(crate) struct TrappedErrors {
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
        self.last_error = AlError::default();
        self.trapped = TrappedErrors {
            caught_at_start: self.caught_errors(),
            ..Default::default()
        };
    }

    /// `e` becomes the last error; the one it replaces is kept for the report.
    pub(crate) fn replace_last_error(&mut self, e: AlError) {
        let old = std::mem::replace(&mut self.last_error, e);
        if !old.message.is_empty() {
            self.trapped.earlier.push_front(old);
            self.trapped.earlier.truncate(SHOWN);
        }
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
    pub fn errors_before_failure(&self, failure: &AlError) -> Vec<String> {
        if !failure.message.contains("Unhandled UI: ") {
            return Vec::new();
        }
        let mut lines = Vec::new();
        let caught: Vec<&AlError> = std::iter::once(&self.last_error)
            .chain(&self.trapped.earlier)
            .filter(|e| !e.message.is_empty() && e.message != failure.message)
            .take(SHOWN)
            .collect();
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
        let more = total.saturating_sub(caught.len() as u64);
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
