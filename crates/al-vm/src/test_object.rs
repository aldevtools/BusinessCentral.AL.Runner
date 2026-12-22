//! The test codeunit a session runs for, and whether the code that ran since the session entered it looked at it
//! (ADR-073 amendment 2026-12-19). A login start (al-testrun `login_start.rs`) serves a session of another test codeunit
//! only when the login that made it never read the codeunit; every read of the session's test codeunit goes through
//! [`TestObject::get`], which notes it. The object index is a private field, so no reader can skip the note.
//!
//! The read sources the runtime has today (all call [`Session::test_object`]): the AutoFormat writer check
//! (`auto_format_writer.rs`), the check for a subscriber to an event the runtime does not raise (`dispatch.rs`
//! `unraised_subscriber_where`, asked by the page caption class, the UI caption translation and the report placeholder and
//! report save checks), the permission probe (`permissions/permission_probed/runner_sets_insert.rs`), the test method's
//! TestPermissions (`permission_bulk_no_match.rs` `test_method_state`, noted for it by al-testrun `runner_reset.rs` and
//! `al_runner.rs` before each method) and the partner login's "what a test can see" check (al-testrun
//! `partner_login.rs` `seen_by_test`). AL code names no test codeunit
//! itself. A read added later goes through the same accessor, so it is a read without a list to keep.
//!
//! The reads that are not noted, each because its caller holds the answer by content: [`TestObject::by_content`] (the
//! login key holds `login::decide`'s answer for the codeunit and the codeunit itself for the start's lookup; the state
//! check of a session at rest), and [`TestObject::park`] / [`TestObject::restore`] (a background session swaps the field
//! out and back; nothing reads it). The test `unnoted_reads_are_listed` keeps the list of files that call them.
//! Entry points: `Session::test_object`, `Session::test_object_by_content`, `Session::enter_test_object`,
//! `Session::test_object_was_read`.

use crate::Session;
use std::cell::Cell;

/// The object index of the test codeunit being run, and whether it was read since it was entered.
#[derive(Default)]
pub(crate) struct TestObject {
    object: Option<usize>,
    read: Cell<bool>,
}

impl TestObject {
    /// The codeunit, noted as read.
    pub(crate) fn get(&self) -> Option<usize> {
        self.read.set(true);
        self.object
    }

    /// The codeunit, not noted: for a caller that holds the answer by content (see the module).
    pub(crate) fn by_content(&self) -> Option<usize> {
        self.object
    }

    /// The session enters test codeunit `object`: the reads before it are not the test codeunit's.
    pub(crate) fn enter(&mut self, object: usize) {
        self.object = Some(object);
        self.read.set(false);
    }

    /// Takes the codeunit out, for a background session that runs in its place (see `bgsession.rs`).
    pub(crate) fn park(&mut self) -> Option<usize> {
        self.object.take()
    }

    /// Puts back what [`TestObject::park`] took.
    pub(crate) fn restore(&mut self, object: Option<usize>) {
        self.object = object;
    }

    pub(crate) fn was_read(&self) -> bool {
        self.read.get()
    }
}

impl Session {
    /// The test codeunit of this session, noted as read: the login start of a session that read it is served to that
    /// codeunit only.
    pub fn test_object(&self) -> Option<usize> {
        self.test_object.get()
    }

    /// The test codeunit, not noted. For a caller that holds the answer by content (the login key, the state check).
    pub fn test_object_by_content(&self) -> Option<usize> {
        self.test_object.by_content()
    }

    /// The session enters test codeunit `object` (clears the note of earlier reads).
    pub fn enter_test_object(&mut self, object: usize) {
        self.test_object.enter(object);
    }

    /// Whether code read the test codeunit since the session entered it.
    pub fn test_object_was_read(&self) -> bool {
        self.test_object.was_read()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_read_is_noted_and_entering_clears_it() {
        let mut t = TestObject::default();
        t.enter(7);
        assert!(!t.was_read());
        assert_eq!(t.by_content(), Some(7));
        assert!(!t.was_read());
        assert_eq!(t.get(), Some(7));
        assert!(t.was_read());
        t.enter(8);
        assert!(!t.was_read());
    }

    /// The files that call an accessor that does not note the read. A new file here needs the reason in the module
    /// comment and in ADR-073.
    #[test]
    fn unnoted_reads_are_listed() {
        let src = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("src");
        let mut found = Vec::new();
        let mut dirs = vec![src.clone()];
        while let Some(dir) = dirs.pop() {
            for e in std::fs::read_dir(dir).unwrap().flatten() {
                let p = e.path();
                if p.is_dir() {
                    dirs.push(p);
                } else if p.extension().is_some_and(|x| x == "rs") {
                    let text = std::fs::read_to_string(&p).unwrap();
                    let uses = ["by_content()", ".park()", ".restore("]
                        .iter()
                        .any(|n| text.contains(n))
                        && text.contains("test_object");
                    if uses {
                        found.push(p.strip_prefix(&src).unwrap().to_string_lossy().replace('\\', "/"));
                    }
                }
            }
        }
        found.sort();
        assert_eq!(found, ["bgsession.rs", "install_left/reads.rs", "test_object.rs"]);
    }
}
