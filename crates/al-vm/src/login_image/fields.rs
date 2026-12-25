//! What the session image makes of the session field table (`session_fields.rs`, al-runner issue 8211): the image's
//! copy of the `plain` fields ([`PlainFields`]), and [`Session::field_lines`]. A `plain` field added to the table is
//! imaged here without a line of its own, and the type written next to it there is the type it has here.
//!
//! The rule for what the thaw writes: a field it writes from the image or keeps from its target is an input of the login
//! key by content and is compared by the check. [`Session::field_lines`] renders every `plain` and `runner` field into
//! [`Session::state_lines`], which the key digests before the login and the check compares after it; the `linked` fields
//! are outputs of the login the image carries by hand, and the state lines render those AL code can read
//! (state_stamp.rs, state_facts.rs).

use crate::Session;
use crate::state_render::content;
use std::collections::{BTreeSet, HashMap, HashSet};

/// Makes [`PlainFields`] with `take` and `give`, and [`Session::field_lines`], from the table.
macro_rules! plain_fields {
    (
        plain { $($p:ident: $pt:ty,)* }
        runner { $($n:ident $([$nk:ident])?,)* }
        counter { $($c:ident,)* }
        linked { $($l:ident,)* }
        fresh { $($f:ident,)* }
        refuse { $($r:ident $([$tag:ident $(=> $ip:expr)?])? => $rp:expr $(; stop => $rs:expr)?,)* }
        rest { $($s:ident => $sp:expr,)* }
        own { $($o:ident $(=> $op:expr $(; stop => $os:expr)?)?,)* }
    ) => {
        /// The `plain` fields of a session, by value.
        #[derive(Clone)]
        pub(crate) struct PlainFields {
            $(pub(crate) $p: $pt,)*
        }

        impl PlainFields {
            /// The plain fields of `s`.
            pub(crate) fn take(s: &Session) -> PlainFields {
                PlainFields { $($p: s.$p.clone(),)* }
            }

            /// Writes the plain fields into `s`.
            pub(crate) fn give(&self, s: &mut Session) {
                $(s.$p = self.$p.clone();)*
            }
        }

        impl Session {
            /// Every `plain` and `runner` field, one line each (`field.<name> <value>`, a map or set in sorted order):
            /// the fields the thaw writes from the image or keeps from its target. [`Session::state_lines`] holds them,
            /// so the login key holds each before the login and the check compares each after it (a field the thaw
            /// writes is an input of the key by content, or kept from the target).
            pub(crate) fn field_lines(&self) -> Vec<String> {
                let mut out = vec![$(format!("field.{} {}", stringify!($p), Canon::canon(&self.$p)),)*];
                $(runner_line!(out, self, $n $([$nk])?);)*
                out
            }
        }
    };
}

/// A field's value as one text that is the same for equal values: a map or a set in sorted order, everything else in its
/// debug form, through the one place the state lines use it (`state_render::content`) ([`Session::field_lines`]).
pub(crate) trait Canon {
    fn canon(&self) -> String;
}

impl<K: std::fmt::Debug, V: std::fmt::Debug, S> Canon for HashMap<K, V, S> {
    fn canon(&self) -> String {
        let mut v: Vec<String> = self.iter().map(|kv| content(&kv)).collect();
        v.sort();
        format!("{{{}}}", v.join(", "))
    }
}

impl<T: std::fmt::Debug, S> Canon for HashSet<T, S> {
    fn canon(&self) -> String {
        let mut v: Vec<String> = self.iter().map(|x| content(x)).collect();
        v.sort();
        format!("{{{}}}", v.join(", "))
    }
}

/// [`Canon`] in the debug form, for types whose debug form has one order.
macro_rules! canon_by_debug {
    ($($t:ty),* $(,)?) => { $(impl Canon for $t { fn canon(&self) -> String { content(self) } })* };
}

canon_by_debug!(
    bool,
    i32,
    i64,
    u64,
    String,
    al_builtins::native::AlError,
    al_host::random::NetRandom,
    crate::blob_transfer::Sources,
    crate::EncryptionKey,
    crate::HeldLogins,
    crate::records::blob_saves::BlobSaves,
    crate::records::demo_written::DemoWritten,
);

impl<T: std::fmt::Debug> Canon for Option<T> {
    fn canon(&self) -> String {
        content(self)
    }
}

impl<T: std::fmt::Debug> Canon for Vec<T> {
    fn canon(&self) -> String {
        content(self)
    }
}

impl<T: std::fmt::Debug> Canon for BTreeSet<T> {
    fn canon(&self) -> String {
        content(self)
    }
}

/// The line of one `runner` field in [`Session::field_lines`]: none for one marked `[own_key_field]`.
macro_rules! runner_line {
    ($out:expr, $s:expr, $n:ident [own_key_field]) => {};
    ($out:expr, $s:expr, $n:ident) => {
        $out.push(format!("field.{} {}", stringify!($n), Canon::canon(&$s.$n)));
    };
}

crate::session_fields::session_fields!(plain_fields);

/// The `plain` and `runner` fields of [`Session::field_lines`] that AL code does not read as a value, or that al-testrun
/// compares apart, each with its reason: [`Session::read_field_lines`] leaves them out, so every other field, a new one
/// too, is compared ([`Session::rest_against`], runner issue 10078).
const NOT_IN_READ_LINES: &[&str] = &[
    // Counters a login advances: a second login on the same data draws again, so they differ on every thaw. The clock
    // (offset, last system stamp, key, draws), the Guid and SystemId draws and their key, the row versions.
    "waited_ms",
    "last_stamp",
    "clock_key",
    "clock_draws",
    "next_guid",
    "guid_key",
    "next_row_version",
    "install_row_version",
    // How many commits the session made: a record's own read is current against it (state_render.rs `own_read`).
    "commits",
    // The rows a full `Get` read, keyed by the commit and rollback counts at the read (partial.rs `row_cache_get`): a
    // login commits when it ends, so what it read never meets a Get of a test, which needs no Commit between the two Gets.
    "full_get_rows",
    // The session's baseline bookkeeping (`restore_baseline`, `crate::state::RestampedRows`).
    "company_built",
    "baseline_rows",
    "restamped_rows",
    // Set by al-testrun and the baselines, not by AL code: the held logins of the run and whether the data is what a
    // codeunit left.
    "held_logins",
    "codeunit_left",
    // The AutoIncrement counters, per table: only an insert into that table reads its counter, so they are compared per
    // table (`Session::auto_increment_tables_differing`), and a test that inserts there touches the table.
    "autoinc",
];

/// The kinds of session state no corpus test reads across a held login (assumption `held-login-rest-state`), by the
/// start of each line of [`Session::left_lines_but_singles`] that holds one. A line of none of them, that of a new field
/// too, is of another kind.
const REST_KINDS: &[&str] = &[
    // The session language.
    "language ",
    // `ApplicationArea()`.
    "field.application_areas ",
    // The last error and the object that raised it.
    "last error ",
    "field.last_error ",
    "field.error_raised_in ",
    "field.raised_before ",
    // The `Random` sequence and the counts next to it.
    "random ",
    "field.unseeded_base ",
    "field.randomized_with_seed ",
    "field.rng ",
    "field.random_draws ",
    "field.reseeded_in_test ",
    "field.inherited_draws ",
    "field.run_seeded_in_test ",
    "field.carried_draws ",
    "field.unseeded_randomizes ",
    // The filters in filter group 1.
    "group1 ",
    // The table connections.
    "field.table_connections ",
    "field.default_table_connection ",
    // The encryption state.
    "field.encrypted ",
    "field.encryption_key ",
];

/// In which kinds the session state of two sessions differs, apart from rows and SingleInstance codeunits
/// ([`Session::rest_against`]).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct RestDiffers {
    /// In one of [`REST_KINDS`].
    pub rest_kinds: bool,
    /// In any other kind, or one of the sessions holds a value with no comparable form.
    pub other: bool,
}

impl Session {
    /// In which kinds the session state a test reads apart from rows and SingleInstance codeunits
    /// ([`Session::left_lines_but_singles`]) differs between this session and `other`.
    pub fn rest_against(&mut self, other: &mut Session) -> RestDiffers {
        let (here, there) = (self.left_lines_but_singles(), other.left_lines_but_singles());
        let split = |lines: Vec<String>| -> (Vec<String>, Vec<String>) {
            (lines.into_iter()).partition(|l| REST_KINDS.iter().any(|k| l.starts_with(k)))
        };
        let ((rest, others), (there_rest, there_others)) = (split(here.lines), split(there.lines));
        RestDiffers {
            rest_kinds: rest != there_rest,
            other: others != there_others || !(here.opaque.is_empty() && there.opaque.is_empty()),
        }
    }

    /// [`Session::field_lines`] without the fields of [`NOT_IN_READ_LINES`].
    pub(crate) fn read_field_lines(&self) -> Vec<String> {
        let skipped = |line: &String| {
            let name = line.strip_prefix("field.").and_then(|l| l.split(' ').next());
            name.is_some_and(|n| NOT_IN_READ_LINES.contains(&n))
        };
        self.field_lines().into_iter().filter(|l| !skipped(l)).collect()
    }
}

// `LoginImage` holds the plain fields and is `Send + Sync`: a field that holds an `Rc` cannot be put in this class.
const _: fn() = || {
    fn both<T: Send + Sync>() {}
    both::<PlainFields>();
};

#[cfg(test)]
mod tests {
    use crate::{Engine, Session};

    fn session() -> Session {
        let l = al_testkit::compile("codeunit 50100 C { }");
        Session::new(Engine::new(l.program.clone(), al_testkit::blocked(&l)))
    }

    // Every name the list leaves out is a field of the table: a renamed field is not left out by a stale name.
    #[test]
    fn every_field_left_out_has_a_line() {
        let lines = session().field_lines();
        for name in super::NOT_IN_READ_LINES {
            let prefix = format!("field.{name} ");
            assert!(lines.iter().any(|l| l.starts_with(&prefix)), "{name}");
        }
    }

    // The same for the kinds compared apart: each start is that of a line both sides hold.
    #[test]
    fn every_rest_kind_has_a_line() {
        let lines = session().left_lines_but_singles().lines;
        for kind in super::REST_KINDS {
            assert!(lines.iter().any(|l| l.starts_with(kind)), "{kind}");
        }
    }

    // What differs is told by kind (assumption `held-login-rest-state`): the encryption state is a kind no corpus test reads
    // across a held login, WorkDate is another.
    #[test]
    fn a_difference_is_told_by_its_kind() {
        let differs = |change: fn(&mut Session)| {
            let mut changed = session();
            change(&mut changed);
            let against = session().rest_against(&mut changed);
            (against.rest_kinds, against.other)
        };
        assert_eq!(differs(|_| ()), (false, false));
        assert_eq!(
            differs(|s| drop(s.encrypted.insert("a".into(), "b".into()))),
            (true, false)
        );
        assert_eq!(differs(|s| s.set_work_date(7)), (false, true));
    }

    // The session state al-testrun compares after a thaw of the held login (runner issue 10078): the application areas,
    // which `ApplicationArea()` reads, count; a counter a login advances does not.
    #[test]
    fn a_field_al_code_reads_counts_and_a_counter_does_not() {
        let (mut a, mut b) = (session(), session());
        assert_eq!(a.left_lines_but_singles(), b.left_lines_but_singles());
        b.next_guid += 1;
        b.waited_ms += 5;
        assert_eq!(a.left_lines_but_singles(), b.left_lines_but_singles());
        b.application_areas = "#Basic".into();
        assert_ne!(a.left_lines_but_singles(), b.left_lines_but_singles());
    }

    // The rows a login's full Get read are keyed by the commit count; a login commits when it ends, so a held login and a
    // fresh one never agree on them, and they are not compared: with them the whole hub would count as differing.
    #[test]
    fn the_rows_a_full_get_read_are_not_compared() {
        let (mut a, mut b) = (session(), session());
        b.full_get_rows.insert((1, 2, 3, 4));
        assert_eq!(a.left_lines_but_singles(), b.left_lines_but_singles());
    }
}
