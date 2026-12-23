//! The placement of corpus PR 1812 XRecSameDepTests.al (assumption `table-ext-same-dependency-app`, not yet pinned): a table
//! of a dependency app with one table extension in that same app, alone or with one more in another dependency app and one in
//! the app under test (tables "XA XSD SameA", "SameAM", "SameAB", "SameABM" of XApp A; their extensions in XApp A, XApp B and
//! the test app, XRecSameDepObjects.al). [`Session::same_dep_cell`] is the one predicate, by facts of the table's declarations
//! only. Two rules read it. The order of the extensions' triggers is not one of them: it is the general rule of
//! `ext_validate_order.rs` `Session::ext_lists` (assumption `cross-app-table-ext-trigger-order`).
//! - the xRec of an `Insert(true)`, `Delete(true)` or `DeleteAll(true)` holds the record at the call in every placement (cells
//!   `Same*_Insert_True`, `Same*_Delete_True`, `Same*_DeleteAll_True`) and reads no placement;
//! - the record of each row of a `ModifyAll` or `DeleteAll` ([`Session::same_dep_bulk_row`], called from a test of an app that
//!   depends on the table's app, as the cells' tests do): with a subscriber of the
//!   statement's events, the primary key as the current key of a `ModifyAll` row (cells `Sub*_ModifyAll_*` `rk=Entry No.`)
//!   and the caller's filters on a `DeleteAll` row (`Sub*_DeleteAll_*` `rf=`); with no subscriber of the table, only the
//!   xRec of a `ModifyAll(.., true)` row gets the primary key (header "ModifyAll(true)", cells `Same*_ModifyAll_True`
//!   `xk=Entry No.`).
//!
//! Entry points: `Session::same_dep_cell`, `Session::same_dep_bulk_row`, `Session::serve_modify_all_pk_xrec`.

use super::Rec;
use super::insert_delete_xrec::record_as_measured;
use super::sql_range::ModifyCaller;
use crate::Session;
use crate::table_facts::extensions_of;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::value::RecordState;
use al_data::TableDef;

/// Whether table object `table` is placed as in the cell, worked out by [`Session::same_dep_cell`] once per table.
pub(crate) type SameDepCell = std::sync::OnceLock<bool>;

impl Session {
    /// Whether table object `table` is placed as in the cell, by facts of its declarations only ([`placed`]): the table in
    /// a known app outside Microsoft's; exactly one extension in that app and each other extension in an app of its own;
    /// the subscribers of the table's events, if any, as in the cells of XRecSameDepSubTests.al ([`subscriber_apps`]); the
    /// apps of the extensions and subscribers known, none of Microsoft's. Not read: the kind of the apps (BC sees the apps
    /// alike, whether the run loads XApp A as a dependency package or as an app under test; the corpus run loads every
    /// corpus app from source), the number of apps (1812 cells A, A+M, A+B and A+B+M give the same xRec and row record for
    /// one, two and three apps), the dependencies between them and the running test.
    pub(crate) fn same_dep_cell(&self, table: usize) -> bool {
        let (program, events) = (&self.engine.program, &self.engine.events);
        *self.engine.table_facts[table].same_dep_cell.get_or_init(|| {
            subscriber_apps(program, events, table)
                .is_some_and(|subs| placed(program, table, &subs, |app| self.of_microsoft_app(app)))
        })
    }

    /// Whether the app of the newest `[Test]` method frame depends on app `app` (the cells' tests stand in the main app,
    /// which depends on XApp A, the app of the tables; a test in the table's own app is main's answer).
    fn test_app_depends_on(&self, app: u32) -> bool {
        self.test_method_below(self.frames.len()).is_ok_and(|i| {
            let test_app = self.engine.program.objects[self.frames[i]].app as usize;
            self.engine.events.apps.answer(|g| g.depends(test_app, app as usize))
        })
    }

    /// What each row of the `ModifyAll` or `DeleteAll` (`bulk`) of AL code on `caller`, a Record variable of table object `t`,
    /// runs on. Measured: `rows` rows run, the table is placed as in the cell, the call is in a test method or the procedures
    /// it called outside a TryFunction, and the caller's record is as measured (a normal record with `SetFilter` ranges with
    /// both ends in filter group 0, no marks, `SetCurrentKey(Name)`; the `A|B` and wildcard forms of a DeleteAll's xRec are
    /// not measured here). Then, by who observes the row's record in the cells:
    /// - [`BulkServe::Row`]: a subscriber of the statement's before or after event. Its Rec differs from main's in one fact
    ///   (cells `Sub*_ModifyAll_*` `rk=Entry No.`, `Sub*_DeleteAll_*` `rf=[Entry No.: 1..2]`, logged by the subscribers
    ///   "XA/XB/LT XSD Sub Subs"): a `ModifyAll` row has the primary key as its current key when the caller's key is another
    ///   one, so its xRec has it too; a `DeleteAll` row keeps the caller's filters (main clears them) when the caller has
    ///   filters. Flagged.
    /// - [`BulkServe::XRecKey`]: a `ModifyAll(.., true)` on a table with no subscriber of any event (cells
    ///   `Same*_ModifyAll_True`, whose triggers log `xk=Entry No.` and no key of Rec): the xRec of the row's modify triggers
    ///   has the primary key; the Rec keeps the caller's key (main's). Flagged where the Modify serves it
    ///   ([`Session::serve_modify_all_pk_xrec`]).
    /// - [`BulkServe::Main`]: every other bulk call, also one whose triggers alone read the row's filters or Rec key (no
    ///   cell logs them in a trigger): main's row record, clean.
    pub(crate) fn same_dep_bulk_row(
        &mut self,
        t: &TableDef,
        caller: &RecordState,
        bulk: BulkRow,
        (rows, run): (usize, bool),
    ) -> Result<BulkServe, Signal> {
        let differs = match bulk {
            BulkRow::ModifyAll => caller.key != 0,
            BulkRow::DeleteAll => !caller.filters.is_empty(),
        };
        let table = t.object as usize;
        let measured = rows > 0
            && differs
            && !caller.temporary
            && caller.marks.is_empty()
            && !caller.marked_only
            && record_as_measured(caller, false)
            && self.tx.try_depth == 0
            && self.no_trigger_frame()
            && self.same_dep_cell(table)
            && self.test_app_depends_on(self.engine.program.objects[table].app);
        if !measured {
            return Ok(BulkServe::Main);
        }
        let (before, after) = match bulk {
            BulkRow::ModifyAll => ("onbeforemodifyevent", "onaftermodifyevent"),
            BulkRow::DeleteAll => ("onbeforedeleteevent", "onafterdeleteevent"),
        };
        if self.listened(t, before, None)? || self.listened(t, after, None)? {
            assume(Assumption::TableExtSameDependencyApp);
            return Ok(BulkServe::Row);
        }
        let same_cell = !self.engine.events.any_subscriber_of(table);
        Ok(if bulk == BulkRow::ModifyAll && run && same_cell {
            BulkServe::XRecKey
        } else {
            BulkServe::Main
        })
    }

    /// Gives `xrec`, the xRec of a Modify by `caller`, the primary key as its current key when the Modify is one row of a
    /// `ModifyAll(.., true)` served [`BulkServe::XRecKey`] (`recmeta.rs` `modify_all_rows` sets the session field for that
    /// row); the test passes flagged. Every other Modify keeps its xRec.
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

/// What each row of a bulk statement runs on ([`Session::same_dep_bulk_row`]).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum BulkServe {
    /// Main's row record.
    Main,
    /// The row's Rec as the subscribers of the cells observe it.
    Row,
    /// Main's Rec; the xRec of the row's Modify has the primary key as its current key.
    XRecKey,
}

/// The bulk statement of [`Session::same_dep_bulk_row`].
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum BulkRow {
    ModifyAll,
    DeleteAll,
}

/// The placement facts of [`Session::same_dep_cell`] of table object `table` of `program`; `microsoft` tells an app of
/// Microsoft's.
fn placed(program: &al_ir::Program, table: usize, subscriber_apps: &[u32], microsoft: impl Fn(u32) -> bool) -> bool {
    let objects = &program.objects;
    let table_app = objects[table].app;
    let known = |a: u32| program.apps.get(a as usize).is_some() && !microsoft(a);
    let ext_apps: Vec<u32> = extensions_of(program, table).iter().map(|&e| objects[e].app).collect();
    let mut distinct = ext_apps.clone();
    distinct.sort_unstable();
    distinct.dedup();
    // XRecSameDepTests.al: the table's app holds one extension, every other extension is in an app of its own.
    known(table_app)
        && distinct.len() == ext_apps.len()
        && distinct.contains(&table_app)
        && ext_apps.iter().chain(subscriber_apps).all(|&a| known(a))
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

    /// Apps 0 to 3. Table in app 0 with one extension per app of `ext_apps`.
    fn program(ext_apps: &[u32]) -> Program {
        let mut objects = vec![Object {
            table: Some(Table {
                fields: vec![],
                keys: vec![],
                unique_keys: vec![],
                key_props: vec![],
                key_order_assumed: false,
                removed_row_order_assumed: false,
                key_declared_in: vec![],
                removed_key_declared_in: vec![],
                removed_keys: vec![],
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
            apps: vec![AppInfo::default(); 4],
            ..Program::default()
        }
    }

    #[test]
    fn placement_facts() {
        let placed = |ext_apps: &[u32], subs: &[u32]| placed(&program(ext_apps), 0, subs, |_| false);
        assert!(placed(&[0], &[]), "the cell SameA");
        assert!(placed(&[0, 2], &[]), "the cell SameAM");
        assert!(placed(&[0, 1, 2], &[]), "the cell SameABM");
        assert!(placed(&[0, 1, 2, 3], &[]), "four apps: no count");
        assert!(placed(&[0, 2], &[3, 1]), "subscribers' apps too");
        assert!(!placed(&[1, 2], &[]), "no extension in the table's own app");
        assert!(!placed(&[0, 1, 1], &[]), "two extensions in one app");
        assert!(
            !super::placed(&program(&[0, 2]), 0, &[], |a| a == 2),
            "an app of Microsoft's"
        );
    }
}
