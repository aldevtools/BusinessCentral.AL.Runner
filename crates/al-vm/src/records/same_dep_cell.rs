//! The placement of corpus PR 1812 XRecSameDepTests.al (assumption `table-ext-same-dependency-app`, not yet pinned): a table
//! of a dependency app with one table extension in that same app, alone or with one more in another dependency app and one in
//! the app under test (tables "XA XSD SameA", "SameAM", "SameAB", "SameABM" of XApp A; their extensions in XApp A, XApp B and
//! the test app, XRecSameDepObjects.al). [`Session::same_dep_cell`] is the one predicate; two rules read it:
//! - the order of the extensions' insert, modify, delete and rename triggers (`ext_validate_order.rs` `cross_app_order`):
//!   XApp A (the table's app), then XApp B, then the test app, although the extensions of B and the test app have lower
//!   object ids (header "Order", cells `SameAB*` and `SameABM*`; the rename triggers only where every extension declares
//!   all three, as in the cells `Same*_Rename` and `Sub*_Rename`);
//! - the record of each row of a `ModifyAll` or `DeleteAll` ([`Session::same_dep_bulk_row`]): with a subscriber of the
//!   statement's events, the primary key as the current key of a `ModifyAll` row (cells `Sub*_ModifyAll_*` `rk=Entry No.`)
//!   and the caller's filters on a `DeleteAll` row (`Sub*_DeleteAll_*` `rf=`); with no subscriber of the table, only the
//!   xRec of a `ModifyAll(.., true)` row gets the primary key (header "ModifyAll(true)", cells `Same*_ModifyAll_True`
//!   `xk=Entry No.`).
//!
//! Entry points: `Session::same_dep_cell`, `Session::same_dep_bulk_row`, `Session::serve_modify_all_pk_xrec`.

use super::Rec;
use super::sql_range::ModifyCaller;
use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FilterExpr;
use al_builtins::native::Signal;
use al_builtins::value::RecordState;
use al_data::TableDef;

/// The most extensions a table of the cell has: three, one per app ("XA XSD SameABM": XApp A, XApp B and the test app).
const MOST_EXTENSIONS: usize = 3;

/// Whether table object `table` is placed as in the cell, worked out by [`same_dep_cell`] once per table.
pub(crate) type SameDepCell = std::sync::OnceLock<bool>;

impl Session {
    /// Whether table object `table` is placed as in the cell: the table in a known dependency app outside Microsoft's apps
    /// (XApp A); exactly one extension in that app; one to [`MOST_EXTENSIONS`] extensions, each in an app of its own, the
    /// others at most one in the app under test and at most one in another known dependency app outside Microsoft's (XApp B); the
    /// subscribers of the table's events, if any, as in the cells of XRecSameDepSubTests.al ([`subscriber_apps`]), their apps
    /// counted with the extensions' apps.
    pub(crate) fn same_dep_cell(&self, table: usize) -> bool {
        let (program, events) = (&self.engine.program, &self.engine.events);
        *self.engine.table_facts[table].same_dep_cell.get_or_init(|| {
            subscriber_apps(program, events, table)
                .is_some_and(|subs| same_dep_cell(program, table, &subs, |app| self.of_microsoft_app(app)))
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
            && self.same_dep_cell(table);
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

/// The filters the probe sets before the call, in filter group 0: `SetRange` with both ends (XRecInsDelTests.al:240, :788,
/// :810, :1012); before a `DeleteAll` (`delete_all`) also the `SetFilter` forms of its cells: a range `1..2`
/// (XRecPartialDepTests.al `DepBI_DeleteAll_True`), `A|B` of two values (XRecPartialMsTests.al `Cust_DeleteAll_True`) and a
/// wildcard `XRM*` or `B*` (XRecMsMultiAppsTests.al `StdText_DeleteAll_True_SetFilter`, XRecMsMultiThreeTests.al
/// `DeleteAll_True_ThreeExt_SetFilter_Filters`).
fn filters_as_measured(r: &RecordState, delete_all: bool) -> bool {
    let form = |e: &FilterExpr| match e {
        FilterExpr::Range(Some(_), Some(_)) => true,
        FilterExpr::Like(_, false) => delete_all,
        FilterExpr::Or(v) => delete_all && v.len() == 2 && v.iter().all(|e| matches!(e, FilterExpr::Eq(_))),
        _ => false,
    };
    r.filter_group == 0 && r.filters.iter().all(|f| f.group == 0 && form(&f.expr))
}

/// The record facts of the measured calls: no mark, fields of its own (no `:=`, `TransferFields`, `RecordRef.SetTable`,
/// `Page.GetRecord`, `Page.SetSelectionFilter` and no `Copy` into it since the last `Clear`), no
/// `SetLoadFields`, the session company (also after `ChangeCompany(CompanyName())`, :765, :1079), normal or temporary (:329,
/// :740, :1100), marks only with `MarkedOnly` (:856, :1055), a declared key (:881) in ascending order.
fn record_as_measured(r: &RecordState, delete_all: bool) -> bool {
    r.unpinned_buffer.is_none()
        && !r.fields_from_other
        && !r.copied_in
        && r.load.request.is_none()
        && !r.load.partial
        && r.company.is_none()
        && r.marks.is_empty() == !r.marked_only
        && r.adhoc.is_none()
        && r.ascending
        && r.field_descending == 0
        && filters_as_measured(r, delete_all)
}

impl Session {
    /// The call runs in a `[Test]` method or in procedures it called: from the newest `[Test]` method frame up, every frame runs a
    /// procedure that is neither a trigger nor an event subscriber and declares no attribute (no handler the platform calls),
    /// and none is an event publisher's frame (the probe's statements stand in test methods and their callees, which declare
    /// none; the test runner's frames below the test method are not the call's). A bulk statement started from a trigger,
    /// a subscriber or a handler is not measured.
    fn no_trigger_frame(&self) -> bool {
        self.plain_frames_below(self.frames.len())
    }

    /// [`Self::no_trigger_frame`] for the frames below `end`: the call stands in the routine of frame `end`, which a `[Test]`
    /// method or a procedure it called called.
    fn plain_frames_below(&self, end: usize) -> bool {
        let objects = &self.engine.program.objects;
        let Some(test) = (0..end)
            .rev()
            .find(|&i| !self.call_stack[i].event && self.is_test_method(self.frames[i], self.call_stack[i].routine))
        else {
            return false;
        };
        (test..end).all(|i| {
            let (o, f) = (self.frames[i], &self.call_stack[i]);
            let routine = &objects[o].routines[f.routine];
            !f.event
                && !routine.is_trigger
                && (i == test || routine.attributes.is_empty())
                && self.engine.events.subscriptions_of(o, f.routine).is_empty()
        })
    }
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
