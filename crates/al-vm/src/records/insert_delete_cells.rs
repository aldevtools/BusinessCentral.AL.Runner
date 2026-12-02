//! The facts of corpus PR 1829 (al-runner issue 6924, open, not yet merged or pinned: assumption `xrec-insert-delete-call`,
//! table-objects/extensions/xrec-insert-delete/XRecMsTablesTests.al, codeunit "LT XSM Tests") that the gate of
//! `insert_delete_xrec.rs` reads, one predicate per fact:
//! - [`MEASURED_1829_TABLES`] and [`layout_measured`]: the tables and the layouts of their table extensions the cells measure;
//! - [`identity_read`]: the reads of Rec that Base Application's own subscribers run in a measured call;
//! - [`own_trigger_method`]: the record methods on Rec that the table's own `OnInsert` or `OnDelete` may run while the call
//!   stays measured (`ext_trigger_xrec.rs` `WatchedBy::OwnTrigger`);
//! - `Session::call_site_measured`: the routines a measured call may stand in.
//!
//! Every other shape keeps main's answer (the gate returns no call).
//!
//! Entry points: [`layout_measured`], [`identity_read`], [`own_trigger_method`], `Session::call_site_measured`.

use super::insert_delete_xrec::CallKind;
use crate::Session;
use al_builtins::record_op::RecordOp;
use al_ir::ObjKind;

/// The Microsoft tables of the cells, by id: Sales Header (36), Sales Line (37), Item (27), Location (14), Purchase Header (38),
/// Vendor (23) and Sales Invoice Header (112) (XRecMsTablesTests.al:109-612). Each cell ran the table with the table extensions
/// its own app ships (Base Application's "Mfg. Location"; "Asm. Item", "Mfg. Item" and "Serv. Item"), so the layout leaves
/// those out.
pub(super) const MEASURED_1829_TABLES: [u32; 7] = [36, 37, 27, 14, 38, 23, 112];

/// How many of a table's extensions each app holds, apart from the ones the table's own Microsoft app ships.
#[derive(Default)]
pub(super) struct ExtLayout(Vec<(u32, usize)>);

impl ExtLayout {
    pub(super) fn add(&mut self, app: u32) {
        match self.0.iter_mut().find(|(a, _)| *a == app) {
            Some((_, n)) => *n += 1,
            None => self.0.push((app, 1)),
        }
    }
}

/// Whether `layout` is one a cell measures, on a Microsoft table of [`MEASURED_1829_TABLES`] (`microsoft_1829`) or another
/// measured table. `depends(a, b)`: app `a` declares a dependency on app `b`.
/// - One to four extensions in all (corpus PR 1802 "XA XRM Multi4", Customer with XApp B, C, D and the main app).
/// - On a table of [`MEASURED_1829_TABLES`], four apps placed as XApp B, D, C and the main app are (C depends on B and D, which
///   do not depend on each other; the main app depends on C), one extension in each of B, D and C and one to four in the main
///   app (one on Sales Header, Purchase Header, Vendor and Location, two on Sales Invoice Header, three on Sales Line, three
///   or four on Item, as the corpus app set holds them).
///
/// Every other layout keeps main's answer: "XA XSM Many8" and "XA XSM Many10" (:637-738, two and three extensions per app)
/// expect XApp D's triggers before XApp C's, and the runner runs C's first there.
pub(super) fn layout_measured(layout: &ExtLayout, microsoft_1829: bool, depends: impl Fn(u32, u32) -> bool) -> bool {
    let apps = &layout.0;
    if (1..=4).contains(&apps.iter().map(|(_, n)| n).sum::<usize>()) {
        return true;
    }
    if !microsoft_1829 || apps.len() != 4 {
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
            placed && [b, d, c].iter().all(|&i| apps[i].1 == 1) && (1..=4).contains(&apps[m].1)
        })
    })
}

/// Whether record method `method`, run on Rec while the table's own trigger of a call of `kind` runs, leaves the xRec of the
/// extensions' later triggers the caller's record ("XA XSM Own", XRecMsTablesTests.al): `Validate` (:823, :851), `TestField`
/// (:877, :905), `GetFilter` (:931, :961), `LockTable` (:989, :1017) and `CalcFields` (:1043, :1071) in `OnInsert` and
/// `OnDelete`; `Get` of another row in `OnDelete` only (:1207; in `OnInsert` not measured). Every other method (`Modify`,
/// :1233, :1259, raises in `OnInsert`; `SetRange` changes Rec's view, which the gate reads apart) keeps the call unmeasured.
pub(crate) fn own_trigger_method(kind: CallKind, method: Option<RecordOp>) -> bool {
    match method {
        Some(
            RecordOp::Validate | RecordOp::TestField | RecordOp::GetFilter | RecordOp::LockTable | RecordOp::CalcFields,
        ) => true,
        Some(RecordOp::Get) => kind == CallKind::Delete,
        // Sales Header's own `OnInsert` sets a filter group and a view on Rec (SalesHeader_Insert_True, :109); the gate reads
        // Rec's view at the extensions' triggers apart.
        Some(RecordOp::FilterGroup | RecordOp::SetView) => kind == CallKind::Insert,
        // Item's own `OnDelete` reads field numbers and captions of Rec (Item_Delete_True, :296).
        Some(RecordOp::FieldNo | RecordOp::FieldCaption) => kind == CallKind::Delete,
        _ => false,
    }
}

/// Whether record method `method`, run on Rec in a measured call, is one of the reads of Rec's identity that Base
/// Application's own subscribers of the measured Microsoft tables' table events run in the cells: `IsTemporary` and
/// `RecordId` (XRecMsTablesTests.al:109 `SalesHeader_Insert_True` and the other Microsoft-table cells, :109-612, where every
/// extension trigger after them still got the caller's record). Neither changes Rec.
pub(crate) fn identity_read(method: Option<RecordOp>) -> bool {
    matches!(method, Some(RecordOp::IsTemporary | RecordOp::RecordId))
}

impl Session {
    /// The call of `kind` on table object `table` stands where a measured cell's statement stands: in a `[Test]` method or a
    /// procedure it called (`Session::no_trigger_frame`, corpus PRs 1794, 1802, 1812), or as a statement of
    /// - the `OnInsert` (for an insert) or `OnDelete` (for a delete) of another table that is no table extension, itself
    ///   called from there ("XA XSM Parent", XRecMsTablesTests.al:1373, :1395);
    /// - a subscriber of an integration event of a codeunit, right above that publisher's frame, which a `[Test]` method or a
    ///   procedure it called raised ("LT XSM Subs" on "XA XSM Events" `OnXsmRaised`, :1418, :1439, :1461).
    ///
    /// Not measured, so main's answer: a codeunit's `OnRun` (the cells start it by `Codeunit.Run(Codeunit::X)`; the runner does
    /// not tell that from `Cu.Run()`), a procedure that such a trigger or subscriber called, another trigger, a table event
    /// subscriber.
    pub(super) fn call_site_measured(&self, kind: CallKind, table: usize) -> bool {
        if self.no_trigger_frame() {
            return true;
        }
        let Some(top) = self.frames.len().checked_sub(1) else {
            return false;
        };
        let objects = &self.engine.program.objects;
        let (o, f) = (self.frames[top], &self.call_stack[top]);
        let routine = &objects[o].routines[f.routine];
        if f.event {
            return false;
        }
        let trigger = match kind {
            CallKind::Insert => "OnInsert",
            CallKind::Delete => "OnDelete",
        };
        let other_table_trigger = objects[o].kind == ObjKind::Table
            && o != table
            && routine.is_trigger
            && routine.field.is_none()
            && routine.name.eq_ignore_ascii_case(trigger);
        if other_table_trigger {
            return self.plain_frames_below(top);
        }
        let subscribed = self.engine.events.subscriptions_of(o, f.routine);
        let integration_subscriber = !routine.is_trigger
            && top >= 1
            && matches!(subscribed.as_slice(), [(p, _)] if objects[*p].kind == ObjKind::Codeunit
                && self.frames[top - 1] == *p
                && self.call_stack[top - 1].event
                && Self::has_attribute(&objects[*p].routines[self.call_stack[top - 1].routine], "IntegrationEvent"));
        integration_subscriber && self.plain_frames_below(top - 1)
    }
}

#[cfg(test)]
mod tests {
    use super::{ExtLayout, layout_measured};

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
                layout_measured(&layout([1, 1, 1, main]), true, cell_apps),
                "main app with {main}"
            );
        }
        for main in 2..=4 {
            assert!(
                !layout_measured(&layout([1, 1, 1, main]), false, cell_apps),
                "not a 1829 table, main app with {main}"
            );
        }
        assert!(!layout_measured(&layout([1, 1, 1, 5]), true, cell_apps));
        assert!(!layout_measured(&layout([2, 1, 1, 1]), true, cell_apps));
        // Many8 and Many10: the runner's order of XApp C and D differs there.
        assert!(!layout_measured(&layout([2, 2, 2, 2]), false, cell_apps));
        assert!(!layout_measured(&layout([3, 2, 2, 3]), false, cell_apps));
        // Three dependency apps that do not depend on each other.
        assert!(!layout_measured(&layout([1, 1, 1, 2]), true, |a, b| a == 3 && b < 3));
        // One to four in all, whatever the apps.
        assert!(layout_measured(&layout([1, 1, 1, 1]), false, |_, _| false));
        assert!(layout_measured(&layout([0, 0, 0, 4]), false, |_, _| false));
    }
}
