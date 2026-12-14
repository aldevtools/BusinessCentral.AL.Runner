//! The placement of corpus PR 1812 XRecSameDepTests.al (assumption `table-ext-same-dependency-app`, not yet pinned): a table
//! of a dependency app with one table extension in that same app, alone or with one more in another dependency app and one in
//! the app under test (tables "XA XSD SameA", "SameAM", "SameAB", "SameABM" of XApp A; their extensions in XApp A, XApp B and
//! the test app, XRecSameDepObjects.al). [`Session::same_dep_cell`] is the one predicate; two rules read it (the xRec of an `Insert(true)`,
//! `Delete(true)` or `DeleteAll(true)` holds the record at the call in every placement, cells `Same*_Insert_True`,
//! `Same*_Delete_True`, `Same*_DeleteAll_True`, and reads no placement):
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
use super::insert_delete_xrec::record_as_measured;
use super::sql_range::ModifyCaller;
use crate::Session;
use crate::table_facts::extensions_of;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::value::RecordState;
use al_data::TableDef;

/// The apps beside the table's own that hold an extension or a subscriber of table object `table`, when it is placed as in the
/// cell ([`placed_apps`]), worked out once per table; `None`: it is not. The dependencies between the apps and the app the
/// running test is in are read at each call ([`Session::same_dep_cell`]).
pub(crate) type SameDepCell = std::sync::OnceLock<Option<Vec<usize>>>;

impl Session {
    /// Whether table object `table` is placed as in the cell: the table in a known app outside Microsoft's; exactly one extension
    /// in the table's own app and each other extension in an app of its own; the subscribers of the table's events, if any, as
    /// in the cells of XRecSameDepSubTests.al ([`subscriber_apps`]); the apps beside the table's own among the extensions and
    /// subscribers, none of Microsoft's, stand as in [`chain_as_measured`]. A call from a `[Test]` method or a procedure it
    /// called adds the test's app to that chain (the cells' tests all stand in the last app of the chain); a call outside a test
    /// (install code, an OnRun, a runner step) has no test app and is placed by the apps of the extensions and subscribers
    /// alone, as the order of the extensions reads only those (`ext_validate_order.rs` `agreed_visit_order`). The kind of the
    /// apps is not read: BC sees the apps alike, whether the run loads XApp A as a dependency package or as an app under
    /// test (the corpus run loads every corpus app from source).
    pub(crate) fn same_dep_cell(&self, table: usize) -> bool {
        let (program, events) = (&self.engine.program, &self.engine.events);
        let placed = self.engine.table_facts[table].same_dep_cell.get_or_init(|| {
            subscriber_apps(program, events, table)
                .and_then(|subs| placed_apps(program, table, &subs, |app| self.of_microsoft_app(app)))
        });
        let Some(beside) = placed else {
            return false;
        };
        let table_app = program.objects[table].app as usize;
        let test_app = self.running_test_app().map(|a| a as usize);
        events
            .apps
            .answer(|g| chain_as_measured(&g, table_app, beside, test_app))
    }

    /// The app of the newest `[Test]` method frame of the call stack; `None` outside a test.
    fn running_test_app(&self) -> Option<u32> {
        (0..self.frames.len())
            .rev()
            .find(|&i| !self.call_stack[i].event && self.is_test_method(self.frames[i], self.call_stack[i].routine))
            .map(|i| self.engine.program.objects[self.frames[i]].app)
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

/// The apps beside the table's own, when table object `table` of `program` is placed as in the cell ([`Session::same_dep_cell`]
/// adds the dependencies and the test's app); `microsoft` tells an app of Microsoft's.
fn placed_apps(
    program: &al_ir::Program,
    table: usize,
    subscriber_apps: &[u32],
    microsoft: impl Fn(u32) -> bool,
) -> Option<Vec<usize>> {
    let objects = &program.objects;
    let o = &objects[table];
    let known = |a: u32| program.apps.get(a as usize).is_some() && !microsoft(a);
    let exts = extensions_of(program, table);
    let mut apps: Vec<u32> = exts.iter().map(|&e| objects[e].app).collect();
    apps.sort_unstable();
    apps.dedup();
    let one_per_app = apps.len() == exts.len() && apps.contains(&o.app);
    // The apps of the extensions and the subscribers: the cells measure A, A+main, A+B and A+B+main (XRecSameDepTests.al;
    // XRecSameDepSubTests.al with subscribers in A, B and the main app).
    apps.extend_from_slice(subscriber_apps);
    apps.sort_unstable();
    apps.dedup();
    let beside: Vec<usize> = apps.iter().filter(|&&a| a != o.app).map(|&a| a as usize).collect();
    (known(o.app) && !exts.is_empty() && one_per_app)
        .then_some(beside)
        .filter(|_| apps.iter().all(|&a| known(a)))
}

/// The most apps beside the table's own in the cells: two ("XApp B" and the test app of XRecSameDepTests.al). Three or more
/// are not measured (assumption `table-ext-same-dependency-app`, probe cell needed: an extension in a third app).
const MOST_BESIDE: usize = 2;

/// Whether the apps `beside` the table's app `table_app`, with the app `test_app` of the running test (`None`: no test runs),
/// stand as in the cells: the chain A (the table's), B, the test app of XRecSameDepTests.al (the cells `SameAM`, `SameAB`,
/// `SameABM` and the Sub cells), each app depending on the one before it. So at most [`MOST_BESIDE`] apps beside the table's,
/// the test's among them; each depends on the table's app; of every two one depends on the other; the test's app is not
/// the table's and is the last of the chain (depends on every other).
fn chain_as_measured(
    graph: &crate::app_graph::View<'_>,
    table_app: usize,
    beside: &[usize],
    test_app: Option<usize>,
) -> bool {
    let mut chain = beside.to_vec();
    if let Some(t) = test_app {
        if t == table_app || !chain.iter().all(|&a| a == t || graph.depends(t, a)) {
            return false;
        }
        if !chain.contains(&t) {
            chain.push(t);
        }
    }
    chain.len() <= MOST_BESIDE
        && chain.iter().all(|&a| graph.depends(a, table_app))
        && chain.iter().enumerate().all(|(i, &x)| {
            chain[i + 1..]
                .iter()
                .all(|&y| graph.depends(x, y) || graph.depends(y, x))
        })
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
            apps: vec![AppInfo::default(); 4],
            ..Program::default()
        }
    }

    #[test]
    fn apps_beside_the_table_app() {
        let beside = |ext_apps: &[u32]| placed_apps(&program(ext_apps), 0, &[], |_| false);
        assert_eq!(beside(&[0]), Some(vec![]), "the cell SameA");
        assert_eq!(beside(&[0, 2]), Some(vec![2]), "the cell SameAM");
        assert_eq!(beside(&[0, 1, 2]), Some(vec![1, 2]), "the cell SameABM");
        assert_eq!(
            beside(&[0, 1, 2, 3]),
            Some(vec![1, 2, 3]),
            "a chain of three beside the table's app: no count"
        );
        assert_eq!(beside(&[1, 2]), None, "no extension in the table's own app");
        assert_eq!(beside(&[0, 1, 1]), None, "two extensions in one app");
        assert_eq!(
            placed_apps(&program(&[0, 2]), 0, &[3, 1], |_| false),
            Some(vec![1, 2, 3]),
            "subscribers' apps too"
        );
        assert_eq!(
            placed_apps(&program(&[0, 2]), 0, &[], |a| a == 2),
            None,
            "an app of Microsoft's"
        );
    }

    /// Apps 0 (the table's), 1, 2, 3 in a chain: each depends on the one before it; app 4 depends on app 0 only.
    fn graph() -> crate::app_graph::AppGraph {
        let app = |id: &str, dep: &[&str]| AppInfo {
            id: id.into(),
            dependencies: dep.iter().map(|d| d.to_string()).collect(),
            ..AppInfo::default()
        };
        crate::app_graph::AppGraph::new(&[
            app("a", &[]),
            app("b", &["a"]),
            app("c", &["b"]),
            app("d", &["c"]),
            app("e", &["a"]),
        ])
    }

    #[test]
    fn the_chain_of_the_cells() {
        let g = graph();
        let served = |beside: &[usize], test: Option<usize>| g.answer(|v| chain_as_measured(&v, 0, beside, test));
        assert!(served(&[], None), "no test, no extension beside the table's");
        assert!(served(&[1], None), "SameAB outside a test: the extension apps alone");
        assert!(served(&[1, 2], None), "SameABM outside a test");
        assert!(served(&[2], Some(2)), "SameAM: the test's app holds the extension");
        assert!(
            served(&[1], Some(2)),
            "SameAB: the test's app, depending on B, holds none"
        );
        assert!(served(&[1, 2], Some(2)), "SameABM");
        assert!(!served(&[1], Some(0)), "the test stands in the table's app");
        assert!(!served(&[1], Some(4)), "the test's app depends on A only, not on B");
        assert!(
            !served(&[4], Some(2)),
            "the test's app does not depend on every extension app"
        );
        assert!(
            !served(&[1, 2, 3], None),
            "three apps beside the table's are not measured"
        );
        assert!(!served(&[1, 2], Some(3)), "the test's app makes a third");
        assert!(
            !served(&[1, 4], None),
            "two apps that depend on A and not on each other"
        );
    }
}
