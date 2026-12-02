//! The placement of corpus PR 1812 XRecSameDepTests.al (assumption `table-ext-same-dependency-app`, not yet pinned): a table
//! of a dependency app with one table extension in that same app, alone or with one more in another dependency app and one in
//! the app under test (tables "XA XSD SameA", "SameAM", "SameAB", "SameABM" of XApp A; their extensions in XApp A, XApp B and
//! the test app, XRecSameDepObjects.al). [`Session::same_dep_cell`] is the one predicate; three rules read it:
//! - the xRec of an `Insert(true)`, `Delete(true)` or `DeleteAll(true)` (`insert_delete_xrec.rs` `placement_measured`): as
//!   in the other placements of that file (cells `Same*_Insert_True`, `Same*_Delete_True`, `Same*_DeleteAll_True`);
//! - the order of the extensions' insert, modify and delete triggers (`ext_validate_order.rs` `cross_app_order`): XApp A
//!   (the table's app), then XApp B, then the test app, although the extensions of B and the test app have lower object ids
//!   (header "Order", cells `SameAB*` and `SameABM*`);
//! - the record of each row of a `ModifyAll` or `DeleteAll` ([`Session::same_dep_bulk_row`]): the primary key as its current
//!   key, not the caller's `SetCurrentKey` (header "ModifyAll(true)", cells `Same*_ModifyAll_True` `xk=Entry No.`,
//!   `Sub*_ModifyAll_*` `rk=Entry No.`), and the caller's filters on the rows of a `DeleteAll` (`Sub*_DeleteAll_*`).
//!
//! Entry points: `Session::same_dep_cell`, `Session::same_dep_bulk_row`, `Session::same_dep_subscriber_error`.

use super::insert_delete_xrec::record_as_measured;
use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::RecordState;

/// The most extensions a table of the cell has: three, one per app ("XA XSD SameABM": XApp A, XApp B and the test app).
const MOST_EXTENSIONS: usize = 3;

/// Whether table object `table` is placed as in the cell, worked out by [`same_dep_cell`] once per table.
pub(crate) type SameDepCell = std::sync::OnceLock<bool>;

impl Session {
    /// Whether table object `table` is placed as in the cell: the table in a known dependency app outside Microsoft's apps
    /// (XApp A); exactly one extension in that app; one to [`MOST_EXTENSIONS`] extensions, each in an app of its own, the
    /// others at most one in the app under test and at most one in another known dependency app outside Microsoft's (XApp B); no
    /// subscriber of any event of the table (the cells declare none; the header lists subscribers as not measured).
    pub(crate) fn same_dep_cell(&self, table: usize) -> bool {
        let (program, events) = (&self.engine.program, &self.engine.events);
        *self.engine.table_facts[table].same_dep_cell.get_or_init(|| {
            subscriber_apps(program, events, table)
                .is_some_and(|subs| same_dep_cell(program, table, &subs, |app| self.of_microsoft_app(app)))
        })
    }

    /// Whether each row of the `ModifyAll` or `DeleteAll` (`bulk`) of AL code on `caller`, a Record variable of table object
    /// `table`, runs on a record as in the cells: the table is placed as in the cell, the call is in a test method or the
    /// procedures it called outside a TryFunction, and the caller's record is as measured (a normal record with a `SetFilter`
    /// range `1..2` in filter group 0, no marks, `SetCurrentKey(Name)`: cells `Same*_ModifyAll_True`, `Sub*_ModifyAll_*`,
    /// `Sub*_DeleteAll_*`). Then the row's record differs from main's in one fact, and the test passes flagged:
    /// - `ModifyAll` (true and false): its current key is the primary key, so the Rec and the xRec of the row's modify
    ///   events and triggers have it (`xk=Entry No.`, `rk=Entry No.`). Only when the caller's key is another one.
    /// - `DeleteAll` (true and false): it keeps the caller's filters, so the Rec of the row's delete events and triggers
    ///   has them (`rf=[Entry No.: 1..2]`; main clears them). Only when the caller has filters.
    ///
    /// Every other bulk call keeps main's row record.
    pub(crate) fn same_dep_bulk_row(&self, table: usize, caller: &RecordState, bulk: BulkRow) -> bool {
        let differs = match bulk {
            BulkRow::ModifyAll => caller.key != 0,
            BulkRow::DeleteAll => !caller.filters.is_empty(),
        };
        let measured = differs
            && !caller.temporary
            && caller.marks.is_empty()
            && !caller.marked_only
            && record_as_measured(caller, bulk == BulkRow::DeleteAll)
            && self.tx.try_depth == 0
            && self.no_trigger_frame()
            && self.same_dep_cell(table);
        if measured {
            assume(Assumption::TableExtSameDependencyApp);
        }
        measured
    }

    /// `raised`, what the subscribers of an event of table object `table` gave, or a refusal when they raised an error and the
    /// table is placed as in the cell: no cell has a subscriber that raises (XRecSameDepSubTests.al header "Not measured").
    pub(super) fn same_dep_subscriber_error(&self, table: usize, raised: Result<(), Signal>) -> Result<(), Signal> {
        match raised {
            Err(Signal::Error(_)) if self.same_dep_cell(table) => unsupported(
                "an error raised by a subscriber of a table event of a table placed as in corpus PR 1812 \
                 XRecSameDepSubTests.al (a table and a table extension in one dependency app): not measured",
            ),
            other => other,
        }
    }
}

/// The bulk statement of [`Session::same_dep_bulk_row`].
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum BulkRow {
    ModifyAll,
    DeleteAll,
}

/// The placement facts of [`Session::same_dep_cell`] of table object `table` of `program`; `microsoft` tells an app of
/// Microsoft's.
fn same_dep_cell(
    program: &al_ir::Program,
    table: usize,
    subscriber_apps: &[u32],
    microsoft: impl Fn(u32) -> bool,
) -> bool {
    let objects = &program.objects;
    let o = &objects[table];
    let app = |a: u32| program.apps.get(a as usize);
    let partner_dependency = |a: u32| app(a).is_some_and(|i| i.dependency) && !microsoft(a);
    let under_test = |a: u32| app(a).is_some_and(|i| !i.dependency);
    let exts = o.table.as_ref().map_or(&[][..], |s| &s.extensions[..]);
    let mut apps: Vec<u32> = exts.iter().map(|&e| objects[e].app).collect();
    apps.sort_unstable();
    apps.dedup();
    let one_per_app = apps.len() == exts.len() && apps.contains(&o.app);
    // The apps of the extensions and the subscribers: the cells measure A, A+main, A+B and A+B+main (XRecSameDepTests.al;
    // XRecSameDepSubTests.al with subscribers in A, B and the main app): at most one dependency app other than the
    // table's, and at most one app under test.
    apps.extend_from_slice(subscriber_apps);
    apps.sort_unstable();
    apps.dedup();
    let other_dependencies = apps.iter().filter(|&&a| a != o.app && !under_test(a)).count();
    let apps_under_test = apps.iter().filter(|&&a| under_test(a)).count();
    partner_dependency(o.app)
        && (1..=MOST_EXTENSIONS).contains(&exts.len())
        && one_per_app
        && other_dependencies <= 1
        && apps_under_test <= 1
        && apps
            .iter()
            .all(|&a| a == o.app || under_test(a) || partner_dependency(a))
}

/// The table events whose subscribers corpus PR 1812 XRecSameDepSubTests.al measures: "XA XSD Sub Subs" (XsdXaSubObjects.al),
/// "XB XSD Sub Subs" (XsdXbSubObjects.al) and "LT XSD Sub Subs" (XRecSameDepSubObjects.al) subscribe to these ten.
const MEASURED_EVENTS: [&str; 10] = [
    "onbeforeinsertevent",
    "onafterinsertevent",
    "onbeforemodifyevent",
    "onaftermodifyevent",
    "onbeforedeleteevent",
    "onafterdeleteevent",
    "onbeforerenameevent",
    "onafterrenameevent",
    "onbeforevalidateevent",
    "onaftervalidateevent",
];

/// The apps of the subscribers of the events of table object `table` (empty when none subscribes) when each is as in the
/// cells with subscribers (corpus PR 1812 XRecSameDepSubTests.al header), else `None`: every subscriber is compiled and
/// static (not `EventSubscriberInstance = Manual`), subscribes to one of [`MEASURED_EVENTS`], names no field on the
/// insert, modify, delete and rename events and on the validate events a field as [`validate_field_as_measured`] says,
/// and is the only one of its app for its event and field (one subscriber codeunit per app in the cells).
fn subscriber_apps(program: &al_ir::Program, events: &crate::events::Registry, table: usize) -> Option<Vec<u32>> {
    if events.missing.keys().any(|(o, _)| *o == table) {
        return None;
    }
    let mut seen: Vec<(&str, String, u32)> = Vec::new();
    for ((o, event), subs) in &events.subscribers {
        if *o != table || subs.is_empty() {
            continue;
        }
        if !MEASURED_EVENTS.contains(&event.as_str()) {
            return None;
        }
        let validate = matches!(event.as_str(), "onbeforevalidateevent" | "onaftervalidateevent");
        for s in subs {
            let field_as_measured = if validate {
                validate_field_as_measured(program, table, &s.element)
            } else {
                s.element.is_empty()
            };
            let key = (
                event.as_str(),
                s.element.to_ascii_lowercase(),
                program.objects[s.object].app,
            );
            if s.manual || !field_as_measured || seen.contains(&key) {
                return None;
            }
            seen.push(key);
        }
    }
    Some(seen.into_iter().map(|(_, _, app)| app).collect())
}

/// Whether `element`, the field a validate-event subscriber of table object `table` names, is placed as field Name of the
/// Sub tables (XsdXaSubObjects.al): a field of the table outside the primary key, with an OnValidate of the table itself,
/// and every extension of the table declares an OnBeforeValidate and an OnAfterValidate on it. An empty name and every
/// other field are not measured (the header's "Not measured").
fn validate_field_as_measured(program: &al_ir::Program, table: usize, element: &str) -> bool {
    let Some(t) = program.objects[table].table.as_ref() else {
        return false;
    };
    let mut exts = t.extensions.clone();
    exts.sort_unstable();
    let objects_of = |triggers: &[(usize, usize)]| {
        let mut o: Vec<usize> = triggers.iter().map(|&(e, _)| e).collect();
        o.sort_unstable();
        o
    };
    let field = t
        .fields
        .iter()
        .position(|f| !element.is_empty() && f.name.eq_ignore_ascii_case(element));
    field.is_some_and(|i| {
        let f = &t.fields[i];
        t.keys.first().is_some_and(|pk| !pk.contains(&i))
            && f.on_validate.is_some_and(|(o, _)| o == table)
            && objects_of(&f.ext_before_validate) == exts
            && objects_of(&f.ext_after_validate) == exts
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use al_ir::{AppInfo, Object, Program, Table};

    /// Apps: 0 = XApp A, 1 = XApp B (dependencies), 2 and 3 = apps under test. Table in app 0 with one extension per app of `ext_apps`.
    fn program(ext_apps: &[u32]) -> Program {
        let app = |dependency| AppInfo {
            dependency,
            ..AppInfo::default()
        };
        let mut objects = vec![Object {
            table: Some(Table {
                fields: vec![],
                keys: vec![],
                unique_keys: vec![],
                key_props: vec![],
                key_declared_in: vec![],
                per_company: true,
                extensions: vec![],
                unsupported: vec![],
            }),
            app: 0,
            ..Object::default()
        }];
        for (i, &a) in ext_apps.iter().enumerate() {
            objects.push(Object {
                app: a,
                ..Object::default()
            });
            objects[0].table.as_mut().unwrap().extensions.push(i + 1);
        }
        Program {
            objects: objects.into(),
            apps: vec![app(true), app(true), app(false), app(false)],
            ..Program::default()
        }
    }

    #[test]
    fn at_most_one_extension_in_an_app_under_test() {
        let served = |ext_apps: &[u32]| same_dep_cell(&program(ext_apps), 0, &[], |_| false);
        assert!(served(&[0, 2]), "A + one app under test is the cell SameAM");
        assert!(served(&[0, 1, 2]), "A + B + one app under test is the cell SameABM");
        assert!(!served(&[0, 2, 3]), "two apps under test are measured by no cell");
    }
}
