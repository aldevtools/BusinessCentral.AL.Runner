//! The facts of corpus PR 1829 (merged, not pinned; al-runner issue 6924; assumption `xrec-insert-delete-call`,
//! table-objects/extensions/xrec-insert-delete/XRecMsTablesTests.al, codeunit "LT XSM Tests") that the gate of
//! `insert_delete_xrec.rs` reads, one predicate per fact:
//! - [`MEASURED_1829_TABLES`] (`Session::of_1829`) and [`layout_measured`]: the tables and the layouts of their table
//!   extensions the cells measure, with at most one declaring extension per app and insert or delete trigger on a 1829 table
//!   (`Session::placement_pinned`: outside them the extensions' order of a call whose table code names xRec is assumed);
//! - [`CellReads::measured`]: the record methods on Rec that leave the call measured, by where they run: the reads of Rec's
//!   identity that Base Application's own subscribers run, and the methods the table's own
//!   `OnInsert` or `OnDelete` may run for a single `Insert(true)` or `Delete(true)`;
//! - `Session::call_site_miss`: the routines a measured call may stand in.
//!
//! Every other shape keeps main's answer (the gate returns no call).
//!
//! Entry points: [`layout_measured`], [`CellReads::measured`], `Session::call_site_miss`.

use super::ext_trigger_xrec::ExtXrecMiss;
use super::insert_delete_xrec::CallKind;
use crate::Session;
use al_builtins::record_op::RecordOp;
use al_ir::ObjKind;
use std::ops::RangeBounds;

/// The Microsoft tables of the cells, by id: Sales Header (36), Sales Line (37), Item (27), Location (14), Purchase Header (38),
/// Vendor (23) and Sales Invoice Header (112) (XRecMsTablesTests.al:109-612). Each cell ran the table with the table extensions
/// its own app ships (Base Application's "Mfg. Location"; "Asm. Item", "Mfg. Item" and "Serv. Item"), so the layout leaves
/// those out.
pub(super) const MEASURED_1829_TABLES: [u32; 7] = [36, 37, 27, 14, 38, 23, 112];

/// The measured tables, as the layouts of [`layout_measured`] tell them apart.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum TableSet {
    /// A table outside Microsoft's apps.
    OutsideMicrosoft,
    /// A table of `insert_delete_xrec.rs` `MEASURED_MICROSOFT_TABLES`.
    MeasuredMicrosoft,
    /// A table of [`MEASURED_1829_TABLES`].
    Of1829,
}

/// How many of a table's extensions each app holds, and how many of them declare each insert and delete trigger, apart from
/// the ones the table's own Microsoft app ships.
#[derive(Default)]
pub(super) struct ExtLayout {
    exts: Vec<(u32, usize)>,
    declaring: Vec<((u32, &'static str), usize)>,
}

fn count<K: PartialEq>(counts: &mut Vec<(K, usize)>, key: K) {
    match counts.iter_mut().find(|(k, _)| *k == key) {
        Some((_, n)) => *n += 1,
        None => counts.push((key, 1)),
    }
}

impl ExtLayout {
    pub(super) fn add(&mut self, app: u32) {
        count(&mut self.exts, app);
    }

    /// The number of extensions in all.
    pub(super) fn extensions(&self) -> usize {
        self.exts.iter().map(|(_, n)| n).sum()
    }

    /// An extension of `app` declares insert or delete trigger `trigger`.
    pub(super) fn declares(&mut self, app: u32, trigger: &'static str) {
        count(&mut self.declaring, (app, trigger));
    }
}

/// Whether `layout` is one a cell measures, on the measured tables of `table`. `depends(a, b)`: app `a` declares a dependency on app `b`.
/// - One to four extensions in all (corpus PR 1802 "XA XRM Multi4", Customer with XApp B, C, D and the main app).
/// - On a table of [`MEASURED_1829_TABLES`], four apps placed as XApp B, D, C and the main app are (C depends on B and D, which
///   do not depend on each other; the main app depends on C), one extension in each of B, D and C and one to four in the main
///   app (one on Sales Header, Purchase Header, Vendor and Location, two on Sales Invoice Header, three on Sales Line, three
///   or four on Item, as the corpus app set holds them).
///
/// On a table of [`MEASURED_1829_TABLES`] both only with one declaring extension per app and insert or delete trigger: in
/// the cells one main-app extension declares them (54210-54216), and no cell on those tables has two declaring extensions
/// in one app (review of PR 9995 r1, H1), so such a layout stays outside every layout here.
///
/// - On a table outside Microsoft's apps, three or four apps placed as in the cells ([`placed_as_cells`]), any number of extensions in each,
///   where `ext_validate_order.rs` serves the order of every insert and delete trigger of the table's extensions
///   (`orders_served`, `Session::ext_trigger_order_measured`): "XA XSM Many8" and "XA XSM Many10" (:637-738), and the cells
///   of the probe of al-runner PR 10249 (XRecExtOrderTests.al, every extension declaring OnBeforeInsert, OnAfterInsert and
///   OnAfterDelete :40-:517, one extension declaring OnAfterInsert and OnAfterDelete :545-:564, one per app also declaring
///   OnInsert and OnDelete :586-:624): xRec in every extension trigger is the caller's record on an insert, also after the
///   table's OnInsert set a field of Rec, and the record as read on a delete.
///
/// On a table of `MEASURED_MICROSOFT_TABLES` only the first: no cell measures more than four extensions there. Every other
/// layout keeps main's answer.
pub(super) fn layout_measured(
    layout: &ExtLayout,
    table: TableSet,
    orders_served: impl FnOnce() -> bool,
    depends: impl Fn(u32, u32) -> bool,
) -> bool {
    let apps = &layout.exts;
    let up_to_four = (1..=4).contains(&layout.extensions());
    match table {
        TableSet::OutsideMicrosoft => {
            return up_to_four || placed_as_cells(apps, depends) && orders_served();
        }
        TableSet::MeasuredMicrosoft => return up_to_four,
        TableSet::Of1829 => {}
    }
    let one_declaring_per_app = layout.declaring.iter().all(|&(_, n)| n == 1);
    one_declaring_per_app && (up_to_four || placed_as_b_d_c_main(apps, 1..=1, 1..=4, depends))
}

/// Three or four apps placed as in the cells of more than four extensions on a table outside the 1829 tables, any number of
/// extensions in each: XApp B, D, C and the main app ([`placed_as_b_d_c_main`]), or three of them, B, D and C (C depends
/// on both, which do not depend on each other) or D, C and the main app (the main app depends on C, C on D). The probe of
/// al-runner PR 10249, corpus PR 1928, XRecExtOrderTests.al: ThreeApps :83, ThreeAppsMain
/// :126, Mixed :169, OneInMain :212, ManyPerApp :345, XOneEach :431, XMixed :485; B and D are alike for the dependencies.
fn placed_as_cells(apps: &[(u32, usize)], depends: impl Fn(u32, u32) -> bool) -> bool {
    let dep = |x: usize, y: usize| depends(apps[x].0, apps[y].0);
    match apps.len() {
        4 => placed_as_b_d_c_main(apps, 1.., 1.., &depends),
        3 => [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
            .iter()
            .any(|&[x, y, z]| {
                let b_d_c = dep(z, x) && dep(z, y) && !dep(x, y) && !dep(y, x);
                let d_c_main = dep(z, y) && dep(y, x);
                b_d_c || d_c_main
            }),
        _ => false,
    }
}

/// Four apps placed as XApp B, D, C and the main app of [`layout_measured`], `dependency` extensions in each of B, D and C,
/// `main` in the main app.
fn placed_as_b_d_c_main(
    apps: &[(u32, usize)],
    dependency: impl RangeBounds<usize>,
    main: impl RangeBounds<usize>,
    depends: impl Fn(u32, u32) -> bool,
) -> bool {
    if apps.len() != 4 {
        return false;
    }
    let dep = |x: usize, y: usize| depends(apps[x].0, apps[y].0);
    // c: XApp C, m: the main app, b and d: XApp B and D in either order.
    (0..4).any(|c| {
        (0..4).filter(|&m| m != c).any(|m| {
            let [b, d] = (0..4).filter(|&i| i != c && i != m).collect::<Vec<_>>()[..] else {
                return false;
            };
            let placed = dep(m, c) && dep(c, b) && dep(c, d) && !dep(b, d) && !dep(d, b);
            placed && [b, d, c].iter().all(|&i| dependency.contains(&apps[i].1)) && main.contains(&apps[m].1)
        })
    })
}

/// Where the watch of a measured call stands (`ext_trigger_xrec.rs` `WatchedBy::InsertDeleteCall`): which record methods on
/// Rec leave the call measured.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) struct CellReads {
    pub(crate) kind: CallKind,
    /// The table's own `OnInsert` or `OnDelete` of a single `Insert(true)` or `Delete(true)` statement runs now
    /// (`insert_delete_xrec.rs` `Session::run_insert_delete_table_trigger`); no cell measures a row of a `DeleteAll` there
    /// (review of PR 9995 r1, H2).
    pub(crate) own_trigger: bool,
}

impl CellReads {
    /// Whether record method `method`, run on Rec, leaves the xRec of the extensions' later triggers the caller's record:
    /// - anywhere in the call, `IsTemporary` and `RecordId`: the reads of Rec's identity that Base Application's own subscribers
    ///   run (XRecMsTablesTests.al:109 `SalesHeader_Insert_True` and the other Microsoft-table cells, :109-612, where every
    ///   extension trigger after them still got the caller's record; corpus PR 1885 XRecSitesPurchLineTests.al:94 on Purchase
    ///   Line). Neither changes Rec; which table runs them is no fact of the xRec.
    /// - in the table's own trigger ("XA XSM Own", XRecMsTablesTests.al): `Validate` (:823, :851), `TestField` (:877, :905),
    ///   `GetFilter` (:931, :961), `LockTable` (:989, :1017) and `CalcFields` (:1043, :1071) in `OnInsert` and `OnDelete`;
    ///   `Get` of another row in `OnDelete` only (:1207; in `OnInsert` not measured); `FilterGroup` and `SetView` in
    ///   `OnInsert` (Sales Header's, SalesHeader_Insert_True, :109; the gate reads Rec's view at the extensions' triggers apart)
    ///   and `FieldNo` and `FieldCaption` in `OnDelete` (Item_Delete_True, :296).
    ///
    /// Every other method (`Modify`, :1233, :1259, raises in `OnInsert`; `SetRange` changes Rec's view, which the gate reads
    /// apart) keeps the call unmeasured.
    pub(crate) fn measured(self, method: Option<RecordOp>) -> bool {
        let identity = matches!(method, Some(RecordOp::IsTemporary | RecordOp::RecordId));
        identity
            || super::write_call_xrec::measured_act(method)
            || (self.own_trigger && self.own_trigger_method(method))
    }

    fn own_trigger_method(self, method: Option<RecordOp>) -> bool {
        let (insert, delete) = (self.kind == CallKind::Insert, self.kind == CallKind::Delete);
        match method {
            Some(
                RecordOp::Validate
                | RecordOp::TestField
                | RecordOp::GetFilter
                | RecordOp::LockTable
                | RecordOp::CalcFields,
            ) => true,
            Some(RecordOp::Get) => delete,
            Some(RecordOp::FilterGroup | RecordOp::SetView) => insert,
            Some(RecordOp::FieldNo | RecordOp::FieldCaption) => delete,
            _ => false,
        }
    }
}

impl Session {
    /// Table object `table` is one of [`MEASURED_1829_TABLES`] in Microsoft's Base Application, by app id (the cells run
    /// Base Application's own tables; a table of the same id in another app is not one, recurring-findings item 25).
    pub(super) fn of_1829(&self, table: usize) -> bool {
        let o = &self.engine.program.objects[table];
        self.of_microsoft_app(o.app)
            && self.of_base_application(o.app)
            && o.id.is_some_and(|id| MEASURED_1829_TABLES.contains(&id))
    }

    /// The call of `kind` on table object `table` stands where a measured cell's statement stands: in a `[Test]` method or a
    /// procedure it called (`Session::no_trigger_frame`, corpus PRs 1794, 1802, 1812), or as a statement of
    /// - the `OnInsert` (for an insert) or `OnDelete` (for a delete) of another table that is no table extension, run by a
    ///   single `Insert(true)` or `Delete(true)` statement there ("XA XSM Parent", XRecMsTablesTests.al:1373, :1395;
    ///   `Session::statement_table_triggers`; not by a row of a `DeleteAll`, review of PR 9995 r1, H2);
    /// - a subscriber of an integration event of a codeunit, right above that publisher's frame, which a `[Test]` method or a
    ///   procedure it called raised ("LT XSM Subs" on "XA XSM Events" `OnXsmRaised`, :1418, :1439, :1461).
    ///
    /// Not measured, so main's answer: a codeunit's `OnRun` (the cells start it by `Codeunit.Run(Codeunit::X)`; the runner does
    /// not tell that from `Cu.Run()`), a procedure that such a trigger or subscriber called, another trigger, a table event
    /// subscriber.
    ///
    /// Not measured: the first fact that does not hold, of the alternative whose frame stands right above the call (the test
    /// method's frames when it is neither).
    pub(super) fn call_site_miss(&self, kind: CallKind, table: usize) -> Result<(), ExtXrecMiss> {
        let direct = self.plain_frames_miss(self.frames.len());
        if direct.is_ok() {
            return direct;
        }
        let Some(top) = self.frames.len().checked_sub(1) else {
            return direct;
        };
        let objects = &self.engine.program.objects;
        let (o, f) = (self.frames[top], &self.call_stack[top]);
        let routine = &objects[o].routines[f.routine];
        if f.event {
            return direct;
        }
        let trigger = match kind {
            CallKind::Insert => "OnInsert",
            CallKind::Delete => "OnDelete",
            // No cell starts a Modify or a Rename from another table's trigger or a subscriber (corpus PR 1912).
            CallKind::Modify | CallKind::Rename => return direct,
        };
        let other_table_trigger = objects[o].kind == ObjKind::Table
            && o != table
            && routine.is_trigger
            && routine.field.is_none()
            && routine.name.eq_ignore_ascii_case(trigger)
            && self.statement_table_triggers.contains(&top);
        if other_table_trigger {
            return self.plain_frames_miss(top);
        }
        let subscribed = self.engine.events.subscriptions_of(o, f.routine);
        let integration_subscriber = !routine.is_trigger
            && top >= 1
            && matches!(subscribed.as_slice(), [(p, _)] if self.frames[top - 1] == *p
                && objects[*p].kind == ObjKind::Codeunit
                && self.call_stack[top - 1].event
                && Self::has_attribute(&objects[*p].routines[self.call_stack[top - 1].routine], "IntegrationEvent"));
        if integration_subscriber {
            return self.plain_frames_miss(top - 1);
        }
        direct
    }
}

#[cfg(test)]
mod tests {
    use super::{ExtLayout, TableSet, layout_measured};

    /// Apps 0 to 3 as XApp B, D, C and the main app of the cells: C depends on B and D, the main app on C.
    fn cell_apps(a: u32, b: u32) -> bool {
        matches!((a, b), (2, 0) | (2, 1) | (3, 2))
    }

    fn layout(counts: [usize; 4]) -> ExtLayout {
        let mut l = ExtLayout::default();
        for (app, n) in counts.into_iter().enumerate() {
            (0..n).for_each(|_| l.add(app as u32));
        }
        l
    }

    #[test]
    fn only_the_measured_layouts_of_more_than_four_extensions() {
        for main in 1..=4 {
            assert!(
                layout_measured(&layout([1, 1, 1, main]), TableSet::Of1829, || false, cell_apps),
                "main app with {main}"
            );
        }
        for main in 2..=4 {
            assert!(
                !layout_measured(
                    &layout([1, 1, 1, main]),
                    TableSet::OutsideMicrosoft,
                    || false,
                    cell_apps
                ),
                "not a 1829 table, main app with {main}"
            );
        }
        assert!(!layout_measured(
            &layout([1, 1, 1, 5]),
            TableSet::Of1829,
            || false,
            cell_apps
        ));
        assert!(!layout_measured(
            &layout([2, 1, 1, 1]),
            TableSet::Of1829,
            || false,
            cell_apps
        ));
        // Many8 and Many10: more than four extensions on a table outside the 1829 tables, measured where
        // `ext_validate_order.rs` serves the order of every insert and delete trigger.
        assert!(!layout_measured(
            &layout([2, 2, 2, 2]),
            TableSet::OutsideMicrosoft,
            || false,
            cell_apps
        ));
        assert!(!layout_measured(
            &layout([3, 2, 2, 3]),
            TableSet::OutsideMicrosoft,
            || false,
            cell_apps
        ));
        assert!(layout_measured(
            &layout([2, 2, 2, 2]),
            TableSet::OutsideMicrosoft,
            || true,
            cell_apps
        ));
        assert!(layout_measured(
            &layout([3, 2, 2, 3]),
            TableSet::OutsideMicrosoft,
            || true,
            cell_apps
        ));
        // The probe of al-runner PR 10249 (XRecExtOrderTests.al): one extension next to several (XOneEach :431, XMixed
        // :485, Mixed :169, OneInMain :212), four per app (ManyPerApp :345), three apps B, D, C (ThreeApps :83) and D, C,
        // the main app (ThreeAppsMain :126).
        assert!(layout_measured(
            &layout([1, 1, 1, 2]),
            TableSet::OutsideMicrosoft,
            || true,
            cell_apps
        ));
        assert!(layout_measured(
            &layout([1, 2, 1, 3]),
            TableSet::OutsideMicrosoft,
            || true,
            cell_apps
        ));
        assert!(layout_measured(
            &layout([1, 2, 1, 2]),
            TableSet::OutsideMicrosoft,
            || true,
            cell_apps
        ));
        assert!(layout_measured(
            &layout([2, 2, 2, 1]),
            TableSet::OutsideMicrosoft,
            || true,
            cell_apps
        ));
        assert!(layout_measured(
            &layout([4, 4, 4, 4]),
            TableSet::OutsideMicrosoft,
            || true,
            cell_apps
        ));
        assert!(layout_measured(
            &layout([2, 2, 2, 0]),
            TableSet::OutsideMicrosoft,
            || true,
            cell_apps
        ));
        assert!(layout_measured(
            &layout([0, 2, 2, 2]),
            TableSet::OutsideMicrosoft,
            || true,
            cell_apps
        ));
        assert!(layout_measured(
            &layout([2, 0, 2, 2]),
            TableSet::OutsideMicrosoft,
            || true,
            cell_apps
        ));
        assert!(!layout_measured(
            &layout([0, 2, 2, 2]),
            TableSet::OutsideMicrosoft,
            || false,
            cell_apps
        ));
        // Apps no cell places so: B, D and the main app; two apps with more than four.
        assert!(!layout_measured(
            &layout([3, 3, 0, 3]),
            TableSet::OutsideMicrosoft,
            || true,
            cell_apps
        ));
        assert!(!layout_measured(
            &layout([0, 3, 3, 0]),
            TableSet::OutsideMicrosoft,
            || true,
            cell_apps
        ));
        assert!(!layout_measured(
            &layout([2, 2, 2, 2]),
            TableSet::OutsideMicrosoft,
            || true,
            |a, b| a == 3 && b < 3
        ));
        // Standard Text (one of `MEASURED_MICROSOFT_TABLES`) with two extensions in each of B, D, C and the main app: no cell
        // measures more than four extensions on a Microsoft table outside the 1829 tables, so main's answer (review of PR
        // 10249 r2, H1).
        assert!(!layout_measured(
            &layout([2, 2, 2, 2]),
            TableSet::MeasuredMicrosoft,
            || true,
            cell_apps
        ));
        assert!(layout_measured(
            &layout([1, 1, 1, 1]),
            TableSet::MeasuredMicrosoft,
            || true,
            cell_apps
        ));
        // On a 1829 table the served order does not widen the layouts.
        assert!(!layout_measured(
            &layout([2, 2, 2, 2]),
            TableSet::Of1829,
            || true,
            cell_apps
        ));
        // Two extensions of one app declare the same trigger (review of PR 9995 r1, H1): on a 1829 table in no layout; on
        // another table main's answer.
        let mut two_declaring = layout([1, 1, 1, 2]);
        two_declaring.declares(3, "OnAfterInsert");
        two_declaring.declares(3, "OnAfterInsert");
        assert!(!layout_measured(&two_declaring, TableSet::Of1829, || false, cell_apps));
        let mut two_declaring = layout([0, 0, 0, 2]);
        two_declaring.declares(3, "OnAfterInsert");
        two_declaring.declares(3, "OnAfterInsert");
        assert!(!layout_measured(&two_declaring, TableSet::Of1829, || false, cell_apps));
        assert!(layout_measured(
            &two_declaring,
            TableSet::OutsideMicrosoft,
            || false,
            cell_apps
        ));
        // One declaring extension per app and trigger, two triggers in the main app.
        let mut one_each = layout([1, 1, 1, 2]);
        one_each.declares(3, "OnAfterInsert");
        one_each.declares(3, "OnBeforeInsert");
        one_each.declares(0, "OnAfterInsert");
        assert!(layout_measured(&one_each, TableSet::Of1829, || false, cell_apps));
        // Three dependency apps that do not depend on each other.
        assert!(!layout_measured(
            &layout([1, 1, 1, 2]),
            TableSet::Of1829,
            || false,
            |a, b| a == 3 && b < 3
        ));
        // One to four in all, whatever the apps.
        assert!(layout_measured(
            &layout([1, 1, 1, 1]),
            TableSet::OutsideMicrosoft,
            || false,
            |_, _| false
        ));
        assert!(layout_measured(
            &layout([0, 0, 0, 4]),
            TableSet::OutsideMicrosoft,
            || false,
            |_, _| false
        ));
    }
}
