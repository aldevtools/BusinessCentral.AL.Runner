//! The placement of corpus PR 1812 XRecSameDepTests.al (assumption `table-ext-same-dependency-app`, not yet pinned): a table
//! of a dependency app with one table extension in that same app, alone or with one more in another dependency app and one in
//! the app under test (tables "XA XSD SameA", "SameAM", "SameAB", "SameABM" of XApp A; their extensions in XApp A, XApp B and
//! the test app, XRecSameDepObjects.al). [`Session::same_dep_cell`] is the one predicate; three rules read it:
//! - the xRec of an `Insert(true)`, `Delete(true)` or `DeleteAll(true)` (`insert_delete_xrec.rs` `placement_measured`): as
//!   in the other placements of that file (cells `Same*_Insert_True`, `Same*_Delete_True`, `Same*_DeleteAll_True`);
//! - the order of the extensions' insert, modify and delete triggers (`ext_validate_order.rs` `cross_app_order`): XApp A
//!   (the table's app), then XApp B, then the test app, although the extensions of B and the test app have lower object ids
//!   (header "Order", cells `SameAB*` and `SameABM*`);
//! - the current key of the xRec of each row of a `ModifyAll(.., true)` ([`Session::modify_all_pk_xrec`]): the primary key,
//!   not the caller's `SetCurrentKey` (header "ModifyAll(true)", cells `Same*_ModifyAll_True` `xk=Entry No.`).
//!
//! Entry points: `Session::same_dep_cell`, `Session::modify_all_pk_xrec`, `Session::serve_modify_all_pk_xrec`.

use super::Rec;
use super::insert_delete_xrec::record_as_measured;
use super::sql_range::ModifyCaller;
use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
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
            same_dep_cell(program, table, |app| self.of_microsoft_app(app)) && !events.any_subscriber_of(table)
        })
    }

    /// Whether each row of the `ModifyAll(.., true)` of AL code on `caller`, a Record variable of table object `table`, gives
    /// the xRec of its modify events and triggers the primary key as its current key (cells `Same*_ModifyAll_True`: a normal
    /// record with a `SetFilter` range `1..2` in filter group 0, no marks, `SetCurrentKey(Name)`, called from the test
    /// method): the table is placed as in the cell, the call is in a test method or the procedures it called outside a
    /// TryFunction, and the caller's record is as measured with a key other than the primary key (on the primary key the
    /// xRec is main's already). Every other `ModifyAll` keeps the caller's key (main's).
    pub(crate) fn modify_all_pk_xrec(&self, table: usize, caller: &RecordState) -> bool {
        caller.key != 0
            && !caller.temporary
            && caller.marks.is_empty()
            && !caller.marked_only
            && record_as_measured(caller, false)
            && self.tx.try_depth == 0
            && self.no_trigger_frame()
            && self.same_dep_cell(table)
    }

    /// Gives `xrec`, the xRec of a Modify by `caller`, the primary key as its current key when the Modify is one row of a
    /// `ModifyAll(.., true)` that [`Self::modify_all_pk_xrec`] measures (`recmeta.rs` `modify_all_rows` sets the session
    /// field for that row); the test passes flagged. Every other Modify keeps its xRec.
    pub(super) fn serve_modify_all_pk_xrec(&self, caller: ModifyCaller, xrec: Option<&Rec>) {
        if let Some(x) = xrec
            && caller == ModifyCaller::ModifyAllRow
            && self.modify_all_pk_xrec
        {
            x.borrow_mut().key = 0;
            assume(Assumption::TableExtSameDependencyApp);
        }
    }
}

/// The placement facts of [`Session::same_dep_cell`] of table object `table` of `program`; `microsoft` tells an app of
/// Microsoft's.
fn same_dep_cell(program: &al_ir::Program, table: usize, microsoft: impl Fn(u32) -> bool) -> bool {
    let objects = &program.objects;
    let o = &objects[table];
    let app = |a: u32| program.apps.get(a as usize);
    let partner_dependency = |a: u32| app(a).is_some_and(|i| i.dependency) && !microsoft(a);
    let under_test = |a: u32| app(a).is_some_and(|i| !i.dependency);
    let exts = o.table.as_ref().map_or(&[][..], |s| &s.extensions[..]);
    let mut apps: Vec<u32> = exts.iter().map(|&e| objects[e].app).collect();
    apps.sort_unstable();
    apps.dedup();
    // The cells measure A, A+main, A+B and A+B+main: at most one extension in a dependency app other than the table's and at
    // most one in an app under test ("M" is one test app; no cell has two).
    let other_dependencies = apps.iter().filter(|&&a| a != o.app && !under_test(a)).count();
    partner_dependency(o.app)
        && (1..=MOST_EXTENSIONS).contains(&exts.len())
        && apps.len() == exts.len()
        && apps.contains(&o.app)
        && other_dependencies <= 1
        && apps.iter().filter(|&&a| under_test(a)).count() <= 1
        && apps
            .iter()
            .all(|&a| a == o.app || under_test(a) || partner_dependency(a))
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
        let served = |ext_apps: &[u32]| same_dep_cell(&program(ext_apps), 0, |_| false);
        assert!(served(&[0, 2]), "A + one app under test is the cell SameAM");
        assert!(served(&[0, 1, 2]), "A + B + one app under test is the cell SameABM");
        assert!(!served(&[0, 2, 3]), "two apps under test are measured by no cell");
    }
}
