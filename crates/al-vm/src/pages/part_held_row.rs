//! The row a part holds while its host moves: what the part's next landing reads as xRec.
//!
//! One rule: a part on its untouched blank line holds the last row it stood on, over any number of host rows without part
//! rows; a part that never stood on a row holds none. A landing on a blank line and New() after it read that row in OnValidate
//! of the link fields and in OnNewRecord, and so does the insert (a blank record when there is none). OnAfterGetCurrRecord of a
//! landing on a row reads it too (the new line with only its link values when there is none). A GoToKey or GoToRecord reads the
//! host rows from the first one: at each row it passes that has part rows the part holds one of them, the last row at the first
//! host row and the first row at a later one.
//!
//! Next: corpus:"LT QJ Part Propagation Tests"/QN_EmptyPart_HostNext_ThenNextAgain `log-move = S.AGCR(50000 r=5 x=3)`, from H3
//! without lines after H2's line 30000 r=3. GoToKey, GoToRecord, Previous, First and Last on a Card and a Document host: corpus
//! PR 2803, codeunit "TBL QXP Tests"; OnValidate of the link fields: codeunit "TBL QXT Tests" (assumption
//! `xrec-ext-triggers-part-caller`: a read of a field whose value differs from the xRec main gives flags the test,
//! `RecordState::buffer_assumption`).
//! The triggers a part runs at the rows such a walk passes belong to `walk_parts.rs`. Entry points: `note_held_row`
//! (`parts.rs` `sync_parts_with`), `pass_host_row` (`rows.rs` `page_go_to_key`).

use super::open::StampXRec;
use super::walk_parts::WalkParts;
use super::*;
use crate::records::{BeforeImage, ValidateSite};
use al_builtins::assumptions::Assumption;
use al_builtins::filter::FieldFilter;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{BufferAssumption, FieldSet};

const UNDER: Assumption = Assumption::XRecExtTriggersPartCaller;

/// A row a part on its blank line gives its xRec, now or at a later step, and the fields of it that are assumed.
/// `Session::held_into_xrec` puts both into xRec.
#[derive(Clone, Debug)]
pub struct HeldXRec {
    pub(super) row: Vec<Value>,
    pub(super) assumed: FieldSet,
}

impl HeldXRec {
    /// A row the part read: no field of it is assumed.
    pub(super) fn read(row: Vec<Value>) -> Self {
        let assumed = FieldSet::Of(Vec::new());
        HeldXRec { row, assumed }
    }
}

/// The row a part on its blank line hands to its next landing.
#[derive(Clone, Debug)]
pub struct HeldRow {
    held: HeldXRec,
    /// The page's xRec as the host's move left the blank line: a field that keeps its value on the landing is no assumption.
    blank_line: Vec<Value>,
    /// The host moved with Next, which the merged corpus measures for a held row and for a landing on a blank line.
    pinned: bool,
}

/// What the parts have of the host rows a GoToKey or GoToRecord walk passes: the row they show (`walk_parts.rs`, when
/// the walk reads them) and the row they hold.
pub(super) struct RowsPassed {
    walk: Option<WalkParts>,
    show: Option<Vec<Value>>,
    hold: Option<Vec<Value>>,
    first: bool,
    /// The passed rows no part holds a row of yet, in walk order. A walk that finds no row drops them on a Card host; on a
    /// Document host the parts read at each passed row and hold them by then (measured otherwise, not served: issue 11883).
    links: Vec<PassedLink>,
}

/// The link of one part to a host row the walk passed.
struct PassedLink {
    part: St,
    filters: Vec<FieldFilter>,
    fields: Vec<usize>,
    /// The first row of the host's view.
    first: bool,
}

impl RowsPassed {
    /// `stood_on`: the key of the host row the walk starts from, when the host stands on one.
    pub(super) fn new(walk: Option<WalkParts>, stood_on: Option<Vec<Value>>) -> Self {
        let show = stood_on.clone().filter(|_| walk.is_some());
        RowsPassed {
            walk,
            show,
            hold: stood_on,
            first: true,
            links: Vec::new(),
        }
    }
}

impl Session {
    /// The walk passes the host row of key `here`.
    pub(super) fn pass_host_row(&mut self, host: &St, passed: &mut RowsPassed, here: &[Value]) -> Result<(), Signal> {
        if passed.show.as_ref().is_some_and(|shown| !Self::same_key(shown, here)) {
            self.hold_rows_passed(passed)?;
            self.sync_parts_passed(host, passed.walk)?;
            passed.show = Some(here.to_vec());
        }
        if passed.hold.as_ref().is_some_and(|held| !Self::same_key(held, here)) {
            self.note_passed_links(host, passed)?;
            passed.hold = Some(here.to_vec());
        }
        passed.first = false;
        Ok(())
    }

    /// The host of `child` moves and `child` reads again: a part on its untouched blank line hands on the row it holds.
    pub(super) fn note_held_row(&mut self, child: &St) {
        let next = (self.host_move_running).is_some_and(|m| m.method == al_builtins::page_op::PageMethod::Next);
        let row = {
            let c = child.borrow();
            (c.open && Self::on_untouched_blank_line(&c))
                .then(|| c.empty_part_xrec.clone())
                .flatten()
        };
        let row = row.filter(|_| next || self.linked_list_part(child));
        child.borrow_mut().held_row = row.map(|held| HeldRow {
            held,
            blank_line: self.page_xrec_fields(child),
            pinned: next,
        });
    }

    fn on_untouched_blank_line(c: &PageState) -> bool {
        c.cursor == Cursor::NewLine && c.draft && !c.dirty && c.window.is_empty()
    }

    /// Before the refill of `child` looks for a row: xRec as OnAfterGetCurrRecord of a landing on a row reads it.
    pub(super) fn held_row_into_xrec(&mut self, child: &St) -> Result<(), Signal> {
        let Some(HeldRow {
            mut held,
            blank_line,
            pinned,
        }) = child.borrow().held_row.clone()
        else {
            return Ok(());
        };
        let table = self.page_rec(child).borrow().table as usize;
        let none = Self::same_values(&held.row, &self.initial_fields(table));
        let linked = self.linked_list_part(child);
        if none && linked {
            for (pos, value) in self.filter_stamps(child)?.1 {
                held.row[pos] = value;
            }
        }
        if !pinned || (none && linked) {
            held.assumed = Self::differing_fields(&held.row, &blank_line);
        }
        self.held_into_xrec(child, &held);
        Ok(())
    }

    /// xRec holds `held`, whatever it held before: a read of a field that `held` assumes flags the test under [`UNDER`], a read
    /// of another field does not.
    pub(super) fn held_into_xrec(&mut self, st: &St, held: &HeldXRec) {
        self.row_into_xrec(st, held.row.clone(), held.assumed.clone(), UNDER);
    }

    /// xRec holds `row`; a read of a field of `assumed` flags the test as `under`.
    pub(super) fn row_into_xrec(&mut self, st: &St, row: Vec<Value>, assumed: FieldSet, under: Assumption) {
        self.set_xrec_fields(st, row);
        self.xrec_measured(st);
        if let Some(x) = self.page_xrec_record(st) {
            BufferAssumption::mark(&mut x.borrow_mut().buffer_assumption, under, assumed);
        }
    }

    /// Stamps the link values of the new line of `st`. Their OnValidate reads the row the part holds, as OnNewRecord after it does:
    /// a blank record when it holds none (corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_New_ThenType `log-new`),
    /// else the last row it stood on, each link field alike (corpus PR 2803, codeunit "TBL QXT Tests"). A blank record
    /// that a GoToKey over host rows without part rows hands on and every other row are assumed. Any other part, and a
    /// line started below a row the part shows, validates with the line as stamped.
    pub(super) fn stamp_links_on_blank_line(&mut self, st: &St, held: Option<&HeldXRec>) -> Result<(), Signal> {
        let Some(held) = held else {
            return self.stamp_from_filters(st, true);
        };
        let none = self.blank_held_xrec(st, &held.row).is_some();
        if !none && !(self.linked_list_part(st) && Self::on_untouched_blank_line(&st.borrow())) {
            return self.stamp_from_filters(st, true);
        }
        let assumed = !none || !held.assumed.is_empty();
        self.stamp_from_filters_seen_as(st, held.row.clone(), assumed)
    }

    /// Whether a part's link stamp validates the record at `handle` now; `Some(true)`: with an xRec that is assumed.
    pub(crate) fn link_stamp(&self, handle: usize) -> Option<bool> {
        let stamp = self.stamp_validating.iter().find(|(h, _)| *h == handle);
        stamp.map(|(_, assumed)| *assumed)
    }

    /// `before` as the xRec of a Validate of `rec` from `site` while a link stamp validates the record at `handle`, when a field
    /// of it is assumed: a read of that field flags the test. Main gives an assumed stamp's own Validate the line as it is. One
    /// the table's own code nests reads the xRec of the Validate around it, with its marks. One other code nests in a stamp that
    /// is not assumed reads the record as it was; main gives it the row the stamp pushed.
    pub(crate) fn stamp_xrec(
        &self,
        handle: usize,
        site: Option<ValidateSite>,
        rec: &Rec,
        before: &BeforeImage,
    ) -> Option<Rec> {
        let assumed = self.link_stamp(handle)?;
        let table = self.engine.tables[rec.borrow().table as usize].as_ref()?;
        let stamp_or_own = self
            .outer_validate_before(handle, site, table.object as usize)
            .is_some();
        let around = self.validate_sites.iter().rev().find(|v| v.handle == handle);
        let fields = match around {
            Some(around) if stamp_or_own => Self::assumed_fields(&around.xrec),
            None if assumed => Self::differing_fields(&before.0, &rec.borrow().fields),
            Some(_) if !assumed => {
                // The first entry is the stamp's own: a Validate that other code nests pushes one more.
                let (_, (pushed, _)) = self.validating.iter().find(|(h, _)| *h == handle)?;
                Self::differing_fields(pushed, &before.0)
            }
            _ => return None,
        };
        if fields.is_empty() {
            return None;
        }
        let xrec = Self::validate_xrec_handle(rec, before);
        BufferAssumption::mark(&mut xrec.borrow_mut().buffer_assumption, UNDER, fields);
        Some(xrec)
    }

    /// `Last()` on a part that shows no row: two landings on its blank line, each reading the row the part holds
    /// (`part_last_first`). It answers No.
    pub(super) fn last_on_blank_line(&mut self, st: &St, held: &HeldXRec) -> Result<Option<bool>, Signal> {
        for _ in 0..2 {
            self.held_into_xrec(st, held);
            if let Some(e) = self.land_on_new_line_as(st, StampXRec::Held(held))? {
                return Err(Signal::Error(e));
            }
        }
        st.borrow_mut().blank_after_empty_last = true;
        Ok(Some(false))
    }

    /// The row xRec of `st` holds now, with the fields of it that are assumed.
    pub(super) fn held_in_xrec(&self, st: &St) -> HeldXRec {
        HeldXRec {
            row: self.page_xrec_fields(st),
            assumed: self.assumed_xrec_fields(st),
        }
    }

    /// The row `st` holds as it lands on a blank line: the one its host's move handed on, else xRec, the row it stood on.
    /// `New()` on that line reads the same row; main gives it the new line there, so its link values count as assumed too,
    /// unless the blank line the host left is a blank record like the row the part holds: main gives a blank record then.
    pub(super) fn held_row_on_blank_landing(&mut self, st: &St) -> Result<HeldXRec, Signal> {
        let handed_on = st.borrow().held_row.clone();
        let Some(HeldRow {
            mut held,
            blank_line,
            pinned,
        }) = handed_on
        else {
            return Ok(self.held_in_xrec(st));
        };
        if !pinned {
            held.assumed = Self::differing_fields(&held.row, &blank_line);
            if self.blank_held_xrec(st, &held.row).is_some() && Self::same_values(&held.row, &blank_line) {
                return Ok(held);
            }
            for (pos, value) in self.filter_stamps(st)?.1 {
                if !Self::same_values(&held.row[pos..=pos], &[value]) {
                    held.assumed.add(pos);
                }
            }
        }
        Ok(held)
    }

    /// After the refill of `child`: on a row, xRec is that row again and measured.
    pub(super) fn held_row_landed(&mut self, child: &St) {
        child.borrow_mut().held_row = None;
        if child.borrow().cursor == Cursor::Row {
            self.xrec_measured(child);
        }
    }

    /// The page's xRec holds a row no assumption gave: a read of it flags nothing under [`UNDER`].
    pub(super) fn xrec_measured(&self, st: &St) {
        if let Some(x) = self.page_xrec_record(st) {
            x.borrow_mut().buffer_assumption.take_if(|m| m.under == UNDER);
        }
    }

    /// The fields of the page's xRec that are assumed under [`UNDER`].
    pub(super) fn assumed_xrec_fields(&self, st: &St) -> FieldSet {
        self.page_xrec_record(st)
            .map_or(FieldSet::Of(Vec::new()), |x| Self::assumed_fields(&x))
    }

    /// The fields of `xrec` that are assumed under [`UNDER`].
    fn assumed_fields(xrec: &Rec) -> FieldSet {
        let mark = xrec.borrow().buffer_assumption.clone();
        mark.filter(|m| m.under == UNDER)
            .map_or(FieldSet::Of(Vec::new()), |m| m.fields)
    }

    /// The walk passes the row in the Rec of `host`, whose lines the parts do not hold: the link of each linked list part to it.
    fn note_passed_links(&mut self, host: &St, passed: &mut RowsPassed) -> Result<(), Signal> {
        let engine = self.engine();
        let parts = host.borrow().parts.clone();
        for (control, part) in parts {
            if !part.borrow().open || !self.linked_list_part(&part) {
                continue;
            }
            let Some(link) = page_of(&engine, host).controls[control].part_link.as_ref() else {
                continue;
            };
            let (filters, fields) = self.link_filters(host, control, &part, link)?;
            passed.links.push(PassedLink {
                part,
                filters,
                fields,
                first: passed.first,
            });
        }
        Ok(())
    }

    /// The parts read next, or the walk found its row: each part holds a row of the last passed host row that has part rows.
    pub(super) fn hold_rows_passed(&mut self, passed: &mut RowsPassed) -> Result<(), Signal> {
        let mut holding: Vec<St> = Vec::new();
        for link in std::mem::take(&mut passed.links).into_iter().rev() {
            if holding.iter().any(|part| Rc::ptr_eq(part, &link.part)) {
                continue;
            }
            let Some(row) = self.passed_part_row(&link)? else {
                continue;
            };
            self.hold_passed_row(&link.part, row);
            holding.push(link.part);
        }
        Ok(())
    }

    /// The part row of the passed host row: its last one at the first row of the host's view, its first one at a later row.
    fn passed_part_row(&mut self, link: &PassedLink) -> Result<Option<Vec<Value>>, Signal> {
        let probe = Rc::new(RefCell::new(self.page_rec(&link.part).borrow().clone()));
        {
            let mut p = probe.borrow_mut();
            p.filters
                .retain(|f| !(f.group == super::parts::LINK_GROUP && link.fields.contains(&f.field)));
            p.filters.extend(link.filters.iter().cloned());
        }
        let end = if link.first {
            RecordOp::FindLast
        } else {
            RecordOp::FindFirst
        };
        self.ret_used = true;
        let found = matches!(self.record_op(end, &probe, &mut [])?, Value::Boolean(true));
        let row = probe.borrow().fields.to_vec();
        Ok(found.then_some(row))
    }

    fn hold_passed_row(&mut self, part: &St, row: Vec<Value>) {
        let mut assumed = Self::differing_fields(&row, &self.page_xrec_fields(part));
        assumed.add_all(self.assumed_xrec_fields(part));
        let held = HeldXRec { row, assumed };
        if Self::on_untouched_blank_line(&part.borrow()) {
            let mut c = part.borrow_mut();
            c.empty_part_xrec = Some(held);
            // The client read those lines from their first one on (`part_new_xrec` asks).
            c.window.from_start = true;
        } else {
            self.held_into_xrec(part, &held);
        }
    }
}
