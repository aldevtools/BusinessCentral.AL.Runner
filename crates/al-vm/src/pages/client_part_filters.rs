//! A TestPage filter on a part is the client's: a host action whose code replaces the filters of the part's `Rec` and asks no
//! `CurrPage.Update` on the part leaves the test's filters on it (al-runner issue 11805, corpus PR 2796,
//! TestFilterAfterRecReset.al "LT FSR Test"/TPart_One_Reset_HostAction_ViewKept; corpus PR 2837,
//! TestFilterHostActionShapes.al "LT FSR2 Test"). Entry points:
//! `Session::hold_test_filtered_parts` (before the action's body) and `Session::restore_test_filtered_parts` (after it).

use super::*;
use crate::pages::state::RowKeyed;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FieldFilter;
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;
use std::cell::RefCell;
use std::rc::Rc;

/// Where the client stayed when a host action moved a part's `Rec` and replaced no filter: what `Rec` held then, for the next
/// host action ("LT FSR2 Test"/TempPart_TwoActions_GetThenReset_ThenValue). The test's own moves and writes on the part drop it
/// (`drop_client_place`), and so does any later read, which gives `Rec` a new position.
#[derive(Clone)]
pub struct ClientPlace {
    moved_to: Option<Rc<[Value]>>,
    row: al_builtins::record_fields::Fields,
    on_row: bool,
}

/// The part whose `Rec` held exactly the test's filters when a host action started.
pub(super) struct HeldPart {
    part: St,
    filters: Vec<FieldFilter>,
    test_filters: Vec<(usize, String)>,
    updates_asked: u32,
    saves_asked: u32,
    decimal_cut: Vec<FieldFilter>,
    /// `Rec` then: the client stays there, wherever the action leaves `Rec`.
    row: al_builtins::record_fields::Fields,
    /// The client is on the stored row `row`, not on the line past the last one.
    on_row: bool,
    /// The primary keys of the part's table then, under no filter.
    keys: Vec<Vec<Value>>,
}

impl Session {
    /// A call of the test on page `st` that moves or writes puts the client where `Rec` then is.
    pub(super) fn drop_client_place(&self, st: &St, m: PageMethod, has_args: bool) {
        if (m == PageMethod::Value && has_args) || !(Self::method_only_reads(m) || Self::filter_read(m)) {
            st.borrow_mut().client_place = None;
        }
    }

    /// The parts of `st` whose group 0 filters are the test's. Measured: a Card the test did not switch, opened with OpenEdit,
    /// or with OpenView when it has no source table and the part's is temporary (corpus PR 2776, NoSrcHostPartViewBlankLine.al
    /// "PAG VBL Tests"/ValueFilter_BuildQuiet_FilterStillApplies); no hidden part; each held part an unlinked ListPart
    /// without a row trigger, however many parts the host has ("LT FSR2 Test"/TwoParts_BothFiltered_ChangeBoth,
    /// ThreeParts_ChangeLast, ListPartAndCardPart_Reset); its primary key ascending, no marks, no other filter group; the
    /// test's filters matching a row. With no test filter, or with a filter page code added beside it, no cell says what BC
    /// does, and the part keeps what the action leaves.
    pub(super) fn hold_test_filtered_parts(&mut self, st: &St) -> Result<Vec<HeldPart>, Signal> {
        let engine = self.engine();
        let parts: Vec<(usize, St, Option<ClientPlace>)> = st
            .borrow()
            .parts
            .iter()
            .map(|(idx, part)| (*idx, part.clone(), part.borrow().client_place.clone()))
            .collect();
        {
            let host = st.borrow();
            if !(host.test_open_edit() || host.test_open_view())
                || host.mode_switched_since_open
                || engine.object_facts[host.object as usize].page_type != Some(ir::PageType::Card)
                || !host.hidden_parts.is_empty()
            {
                return Ok(Vec::new());
            }
        }
        let mut held = Vec::new();
        for (idx, part, place) in parts {
            held.extend(self.hold_test_filtered_part(st, idx, &part, place)?);
        }
        Ok(held)
    }

    /// The part `part` shown by control `idx` of the host `st`, when it is one of those above.
    fn hold_test_filtered_part(
        &mut self,
        st: &St,
        idx: usize,
        part: &St,
        place: Option<ClientPlace>,
    ) -> Result<Option<HeldPart>, Signal> {
        let engine = self.engine();
        let object = part.borrow().object as usize;
        let control = &page_of(&engine, st).controls[idx];
        if part.borrow().test_filters.is_empty()
            || control
                .part_link
                .as_ref()
                .is_some_and(|l| !l.entries.is_empty() || l.view.is_some())
            || engine.object_facts[object].page_type != Some(ir::PageType::Other("listpart".into()))
            || engine.program.objects[object].rec_slot.is_none()
            || self.declares_or_ext_declares(part, "onfindrecord")
            || self.declares_or_ext_declares(part, "onnextrecord")
            || self.declares_or_ext_declares(part, "onaftergetrecord")
            || self.declares_or_ext_declares(part, "onaftergetcurrrecord")
            // An OnAfterGetRecordEvent subscriber needs no line: opening the part refuses it without the trigger.
            || engine.events.is_subscribed(object, "onaftergetcurrrecordevent")
        {
            return Ok(None);
        }
        let view = st.borrow().test_open_view();
        let sourceless = engine.program.objects[st.borrow().object as usize].rec_slot.is_none();
        let rec = self.page_rec(part);
        let held = {
            let p = part.borrow();
            let r = rec.borrow();
            let filters: Vec<FieldFilter> = r.filters.iter().filter(|f| f.group == 0).cloned().collect();
            let typed = (!view || sourceless && r.temporary)
                && default_sorting(&r)
                && filters.len() == r.filters.len()
                && filters.len() == p.test_filters.len()
                && p.test_filters
                    .iter()
                    .all(|t| p.test_typed_filter(&r, t.field).is_some());
            typed.then(|| HeldPart {
                part: part.clone(),
                filters,
                test_filters: typed_texts(&p),
                updates_asked: p.updates_asked,
                saves_asked: p.saves_asked,
                decimal_cut: r.decimal_cut_filters.clone(),
                row: r.fields.clone(),
                on_row: true,
                keys: Vec::new(),
            })
        };
        let Some(mut held) = held else {
            return Ok(None);
        };
        // Every cell's filter shows a row when the action starts.
        let copy = Rc::new(RefCell::new(rec.borrow().clone()));
        let used = self.ret_used;
        let rows = self.view_rows(&copy, 1);
        self.ret_used = true;
        let on_row = self.found(&copy, "=");
        self.ret_used = used;
        let on_line = part.borrow().cursor == Cursor::NewLine;
        held.on_row = on_row? && !on_line;
        let kept = place.and_then(|c| {
            let same = matches!((&c.moved_to, &rec.borrow().position), (Some(a), Some(b)) if Rc::ptr_eq(a, b));
            same.then_some((c.row, c.on_row))
        });
        if let Some((row, on_row)) = kept.filter(|_| !on_line) {
            (held.row, held.on_row) = (row, on_row);
        } else if !held.on_row && !on_line {
            // `Rec` outside the filters and not on the line: no cell says where the client is.
            return Ok(None);
        }
        held.keys = self.keys_of_table(rec.borrow().clone())?;
        Ok((!rows?.is_empty()).then_some(held))
    }

    /// Puts the test's filters back on each held part whose code asked no Update or SaveRecord, left the sorting and did not
    /// change the test's filters: every group 0 filter the action left goes,
    /// also one on another field ("LT FSR Test"/TPart_Range_SetRangeQty_HostAction_ViewKept). The host's own Update changes
    /// nothing here (TPart_One_Reset_HostAction_HostUpdateTrue_ViewKept). `Rec` goes back to the row `client_row` names.
    pub(super) fn restore_test_filtered_parts(&mut self, st: &St, held: Vec<HeldPart>) -> Result<(), Signal> {
        // An action that ran to its end spends every kept place: a part that is restored, or was not held, keeps none. A
        // failed action never gets here, and leaves the client where the action before it left it.
        for (_, part) in &st.borrow().parts {
            part.borrow_mut().client_place = None;
        }
        for h in held {
            let rec = self.page_rec(&h.part);
            let mut shown = {
                let p = h.part.borrow();
                let r = rec.borrow();
                if p.updates_asked != h.updates_asked
                    || p.saves_asked != h.saves_asked
                    || typed_texts(&p) != h.test_filters
                    || !default_sorting(&r)
                {
                    continue;
                }
                let left = r.filters.iter().filter(|f| f.group == 0);
                if left.clone().count() == h.filters.len()
                    && left
                        .zip(&h.filters)
                        .all(|(a, b)| a.field == b.field && crate::records::same_expr(&a.expr, &b.expr))
                {
                    // No filter replaced: `Rec` stays as the action left it, and the client's place is kept for the next one.
                    let moved = !Self::same_values(&h.row, &r.fields);
                    let place = moved.then(|| ClientPlace {
                        moved_to: r.position.clone(),
                        row: h.row.clone(),
                        on_row: h.on_row,
                    });
                    drop(r);
                    drop(p);
                    h.part.borrow_mut().client_place = place;
                    continue;
                }
                r.clone()
            };
            put_back_shown_filters(&mut shown, &h.filters, &h.decimal_cut);
            let used = self.ret_used;
            self.ret_used = true;
            let row = if h.on_row {
                self.client_row(shown, &h.row, &h.keys)
            } else {
                Ok(Some(Some(h.row.clone())))
            };
            self.ret_used = used;
            let Some(row) = row? else {
                continue;
            };
            assume(Assumption::HostActionPartTestFilter);
            put_back_shown_filters(&mut rec.borrow_mut(), &h.filters, &h.decimal_cut);
            if let Some(fields) = row {
                rec.borrow_mut().fields = fields;
                if h.on_row {
                    self.populate_current(&h.part)?;
                }
            }
        }
        Ok(())
    }

    /// Where the client stands under the shown filters after the action, `held` being the row it was on; `shown` is a copy of
    /// the part's `Rec` with those filters. `Some(Some(_))` is what `Rec` holds then: the stored held row, not what the
    /// action left in its buffer ("LT FSR2 Test"/TempPart_BufferAssign_ThenQty, TempPart_OnSecond_FindLast_ThenNext), or,
    /// the action having deleted it, the row before it (TempPart_OnSecond_DeleteCurrent_ThenValue). `Some(None)` leaves
    /// `Rec` alone: the row is deleted and no row matches the filters. `None` is a state no cell measures: the held row
    /// there but outside the filters, gone while the table holds a new key (a rename), or deleted with only rows after it.
    fn client_row(
        &mut self,
        mut shown: al_builtins::value::RecordState,
        held: &al_builtins::record_fields::Fields,
        keys: &[Vec<Value>],
    ) -> Result<Option<Option<al_builtins::record_fields::Fields>>, Signal> {
        // No row of its own: `Find('=')` through `Rec` itself finds that row also outside the filters.
        shown.position = None;
        let shown = Rc::new(RefCell::new(shown));
        shown.borrow_mut().fields = held.clone();
        let key = self.row_key(&shown)?;
        if self.found(&shown, "=")? {
            return Ok(Some(Some(shown.borrow().fields.clone())));
        }
        let mut pk = key.clone();
        if matches!(self.record_op(RecordOp::Get, &shown, &mut pk)?, Value::Boolean(true)) {
            return Ok(None);
        }
        // A renamed row is gone by key too, and no cell has one: any key the table did not hold before may be it.
        let now = self.keys_of_table(shown.borrow().clone())?;
        let mut was = RowKeyed::default();
        keys.iter().for_each(|k| was.insert(k.clone(), ()));
        if !now.iter().all(|k| was.contains(k)) {
            return Ok(None);
        }
        shown.borrow_mut().fields = held.clone();
        if self.found(&shown, "<")? {
            // The probes delete only the client's row: with others gone too, no cell says where the client is.
            return Ok((now.len() + 1 == keys.len()).then(|| Some(shown.borrow().fields.clone())));
        }
        let any = self.record_op(RecordOp::FindFirst, &shown, &mut [])?;
        Ok((!matches!(any, Value::Boolean(true))).then_some(None))
    }

    fn keys_of_table(&mut self, mut r: al_builtins::value::RecordState) -> Result<Vec<Vec<Value>>, Signal> {
        r.filters.retain(|_| false);
        r.marked_only = false;
        let rec = Rc::new(RefCell::new(r));
        let table = self.table(&rec)?;
        let used = self.ret_used;
        let rows = self.view_rows(&rec, usize::MAX);
        self.ret_used = used;
        Ok(rows?.iter().map(|fields| table.primary_key(fields)).collect())
    }

    fn found(&mut self, rec: &Rec, which: &str) -> Result<bool, Signal> {
        let found = self.record_op(RecordOp::Find, rec, &mut [Value::Text(which.into())])?;
        Ok(matches!(found, Value::Boolean(true)))
    }
}

/// The primary key, ascending, no field descending, no marked row and MarkedOnly off.
fn default_sorting(r: &al_builtins::value::RecordState) -> bool {
    r.key == 0 && r.ascending && r.field_descending == 0 && !r.marked_only && r.marks.is_empty()
}

fn typed_texts(p: &PageState) -> Vec<(usize, String)> {
    p.test_filters.iter().map(|t| (t.field, t.text.clone())).collect()
}

/// The group 0 filters `r` holds are replaced by those of `filters`, the ones the page showed.
pub(super) fn put_back_shown_filters(
    r: &mut al_builtins::value::RecordState,
    filters: &[FieldFilter],
    decimal_cut: &[FieldFilter],
) {
    r.filters.retain(|f| f.group != 0);
    r.filters.extend(filters.iter().filter(|f| f.group == 0).cloned());
    r.decimal_cut_filters.retain(|f| f.group != 0);
    r.decimal_cut_filters
        .extend(decimal_cut.iter().filter(|f| f.group == 0).cloned());
}
