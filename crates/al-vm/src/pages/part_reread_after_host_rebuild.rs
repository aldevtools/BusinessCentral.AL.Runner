//! A temporary ListPart with OnAfterGetRecord alone, whose rows a procedure fills again inside the OnValidate of its host's
//! page-variable control, or whose own `CurrPage.Update` that procedure asked: the part reads its rows again after the
//! OnValidate, as its open read does (al-runner issue 12354).
//!
//! Measured by corpus PR 3010 (pages/parts/PartReadAfterHostVariableRebuild.al, codeunit 68602 "PAG VR Tests"), the same on
//! BC 27.5, 28.5 and 29.0. `Shape` lists what the cells measured, and everything else keeps main's path. Assumption
//! `part-reread-after-host-variable-rebuild` until that probe is pinned. A part with OnFindRecord and OnNextRecord is
//! `part_refill_from_host.rs`'s.
//!
//! A second set of cells (corpus PR 3349, pages/parts/PartRefillByHostValidate.al, codeunit 52765 "PAG RF Tests", assumption
//! `part-refill-rows-after-host-validate`) measures the same reread on a host with an OnAfterGetRecord, a part with a
//! `field()` SubPageLink, and after a Lookup() (al-runner issue 13065): `Rebuild::refilled`.

use super::part_refill_from_host::{AsksInHostCall, HostRefill, RefillFrom};
use super::pinned_shape::{TestCall, properties_within};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// The rows one read of BC's client holds, the runner's window of a part.
const CLIENT_ROWS: usize = 20;

/// A part over a temporary table before the OnValidate: its store's change counter and, for a part of the measured shape,
/// the primary keys of its rows.
#[derive(Debug, Clone)]
pub(super) struct PartBefore {
    index: usize,
    changes: u64,
    keys: Option<Vec<Vec<Value>>>,
    /// The rows `keys` are of.
    rows: Vec<Vec<Value>>,
    /// The filters on the part's `Rec`.
    filters: Vec<al_builtins::filter::FieldFilter>,
    /// The key of the row the part stands on.
    standing: Vec<Value>,
    /// The change counter of the database's store: a write to a stored table was not measured.
    database: u64,
    /// The close read an earlier rebuild left, put back when this OnValidate changed nothing.
    armed: Option<ArmedClose>,
    /// How often AL code had taken the part's page (`PageState::code_reaches`).
    reaches: usize,
}

#[derive(Debug, Clone)]
struct ArmedClose {
    refill: HostRefill,
    read_at: (u64, bool, usize),
}

/// What the cells measured of one rebuild: the part's rows before and after, whether its procedure wrote them, and the
/// `CurrPage.Update` calls it asked.
struct Rebuild<'a> {
    before: usize,
    after: usize,
    written: bool,
    asks: &'a [bool],
    /// The host was opened by the test's OpenEdit; else trapped at a run.
    open_edit: bool,
    linked: bool,
    extended: bool,
    /// The run that was trapped is a page variable's.
    variable_run: bool,
    /// The host declares OnAfterGetCurrRecord.
    host_curr: bool,
    /// The host declares OnAfterGetRecord.
    host_get: bool,
    /// The part's SubPageLink is `field()` entries only, without the bundle of `linked`.
    field_linked: bool,
    /// The OnValidate is a Lookup()'s.
    lookup: bool,
}

impl Rebuild<'_> {
    /// The shapes of "PAG RF Tests" that `measured` does not hold: a host OnAfterGetRecord, a `field()` SubPageLink or a
    /// Lookup(), one unextended part written, no `Update` asked; the calls before are `refill_calls_measured` (`HostRead_*`, `Linked_*`, `LinkedRead_*`,
    /// `Bare_Lookup_PartRows`). The host's OnAfterGetRecord and the link make no difference there (the four hosts of each
    /// change give the same rows). Nor does the number of rows (corpus PR 3355, "PAG RN Tests": none, 2, 3, 25 and 30,
    /// `*_NoRows_*`, `*_NoneThenTwo_*`, `*_Many*`).
    fn refilled(&self) -> bool {
        (self.host_get || self.field_linked || self.lookup)
            && !self.host_curr
            && !self.extended
            && !self.linked
            && self.open_edit
            && self.written
            && self.asks.is_empty()
    }

    fn measured(&self) -> bool {
        if self.field_linked || self.lookup {
            return false;
        }
        let plain = !self.linked && !self.extended;
        // With OnAfterGetCurrRecord on the host, only one written row on both sides without `Update(true)` was measured
        // (`CurrentCard_*`, `LinkedCard_*`, `Full_*`). A linked part was measured only there, an extended one only linked
        // (`Full_*`).
        if self.host_curr && !(self.written && (self.before, self.after) == (1, 1) && !self.asks.contains(&true))
            || self.linked && !self.host_curr
            || self.extended && !self.linked
            // A host OnAfterGetRecord only as on the Full card.
            || self.host_get && !self.extended
        {
            return false;
        }
        // The number of `Update` calls and their flag decide nothing (`OpenCard_ThreeUpdates_RereadsTheNewRow`,
        // `OpenCard_UpdateTrueTwice_RereadsTheNewRow`, `Full_OpenEdit_NoUpdate_RereadsTheNewRow`).
        match (self.before, self.after) {
            // A trapped run, measured with a linked part: a page variable's with an extension
            // (`Full_RunVariable*`), `Page.Run` without (`LinkedCard_Trap*`).
            (1, 1) if !self.open_edit => self.linked && self.extended == self.variable_run,
            // `OpenCard_KeptRowsWithUpdate_RereadsTheRow`, `OpenCard_KeptRowsUpdateTrue_RereadsTheRow`.
            (1, 1) => self.written || plain,
            (0, 0) => false,
            // Any other row counts: `OpenCard_TwoRows_ReadsBothThenTheFirst`, `OpenCard_SixtyRows_ReadsTwentyThenTheFirst`,
            // `OpenCard_OnRow22_ReadsFromItBothWays`, `OpenCard_NoRowBecomesTwo_ReadsBothInSetValue` and their siblings.
            _ => self.written && self.open_edit && plain,
        }
    }
}

impl Session {
    /// Before a control's OnValidate of `host`: each part over a temporary table.
    pub(super) fn temporary_parts_before(&mut self, host: &St) -> Result<Vec<PartBefore>, Signal> {
        let mut before = Vec::new();
        let object = host.borrow().object as usize;
        if self.engine().object_facts[object].page_type != Some(ir::PageType::Card) {
            return Ok(before);
        }
        // A hidden temporary part may be filled unseen; no cell has one (a stored one moves the database's counter).
        let hidden = host.borrow().hidden_parts.clone();
        if hidden
            .iter()
            .any(|(_, p)| self.has_source(p) && self.page_rec(p).borrow().temporary)
        {
            return Ok(before);
        }
        let parts = host.borrow().parts.clone();
        for (index, part) in &parts {
            if !self.has_source(part) {
                continue;
            }
            let rec = self.page_rec(part);
            if !rec.borrow().temporary {
                continue;
            }
            let (keys, rows) = if self.rebuild_part_measured(host, *index, part) {
                // A new line is measured only as the one line of a part without rows.
                let new_line = part.borrow().draft;
                let (keys, rows) = self.rows_and_keys(&rec)?;
                (Some(keys).filter(|k| !new_line || k.is_empty()), rows)
            } else {
                (None, Vec::new())
            };
            let armed = {
                let mut p = part.borrow_mut();
                p.reread_at_changes.take().map(|read_at| ArmedClose {
                    refill: std::mem::take(&mut p.host_refill),
                    read_at,
                })
            };
            before.push(PartBefore {
                armed,
                reaches: part.borrow().code_reaches,
                index: *index,
                changes: self.store_changes(&rec),
                keys,
                rows,
                filters: rec.borrow().filters.to_vec(),
                standing: self.row_key(&rec)?,
                database: self.store.change_counter(),
            });
        }
        Ok(before)
    }

    /// The rows of the view of `rec` and their primary keys.
    #[allow(clippy::type_complexity)]
    fn rows_and_keys(&mut self, rec: &Rec) -> Result<(Vec<Vec<Value>>, Vec<Vec<Value>>), Signal> {
        let used = self.ret_used;
        let rows = self.view_rows(rec, usize::MAX);
        self.ret_used = used;
        let (rows, table) = (rows?, self.table(rec)?);
        Ok((rows.iter().map(|r| table.primary_key(r)).collect(), rows))
    }

    /// Whether the rebuild left the keys as the cells do: each row that stays keeps its key and place, and `Rec` stands on a
    /// row that stays or, with that one gone, on the first (`OpenCard_OnSecondRowThreeBecomeOne_ReadsTheOneRow`,
    /// `OpenCard_OnThirdRow_StaysOnIt`). A new key was not measured.
    fn keys_as_measured(
        &mut self,
        rec: &Rec,
        stood_on: &[Value],
        before: &[Vec<Value>],
        after: &[Vec<Value>],
    ) -> Result<bool, Signal> {
        if after.is_empty() || before.is_empty() {
            return Ok(true);
        }
        let standing = self.row_key(rec)?;
        Ok(before.iter().zip(after).all(|(b, a)| Self::same_key(b, a))
            && (after.iter().any(|k| Self::same_key(k, &standing)) || Self::same_key(&standing, stood_on)))
    }

    /// After the OnValidate of control `idx` of `host` returned: the one part it wrote, or else the only one it asked
    /// (`part_updates`), reads its rows again when it is of the measured shape (`Rebuild::measured`), and then each further
    /// part only asked that is of the measured shape. `host_refreshed`: the OnValidate asked for the host's own refresh or saved it; that, a second written
    /// part, and every other shape keep main's path.
    pub(super) fn reread_rebuilt_parts(
        &mut self,
        host: &St,
        idx: usize,
        part_updates: &[(usize, bool)],
        before: &[PartBefore],
        host_refreshed: bool,
    ) -> Result<(), Signal> {
        self.keep_rebuild_close_reads(host, part_updates, before, host_refreshed)?;
        if host_refreshed || !self.rebuild_host_measured(host, idx) {
            return Ok(());
        }
        let parts = host.borrow().parts.clone();
        let mut touched = Vec::new();
        for b in before {
            let Some((_, part)) = parts.iter().find(|(i, _)| *i == b.index) else {
                continue;
            };
            let asks: Vec<bool> = part_updates
                .iter()
                .filter(|(i, _)| *i == b.index)
                .map(|(_, save)| *save)
                .collect();
            let rec = self.page_rec(part);
            let written = self.store_changes(&rec) != b.changes;
            if written || !asks.is_empty() {
                touched.push((b.clone(), part.clone(), asks, written));
            }
        }
        // The part the change is about: the one written, or else the only one asked. A further part only asked is measured
        // beside it (`Full_EmptyOtherPartAsked_ReadsOnlyTheRebuiltPart`, `Full_FilledOtherPartAsked_ReadsBothParts`).
        let written_parts: Vec<_> = touched.iter().filter(|t| t.3).collect();
        let (b, part, asks, written) = match (&written_parts[..], &touched[..]) {
            ([one], _) => *one,
            ([], [one]) => one,
            _ => return Ok(()),
        };
        let Some(keys_before) = &b.keys else {
            return Ok(());
        };
        let standing = self.row_key(&self.page_rec(part))?;
        if self.store.change_counter() != b.database {
            return Ok(());
        }
        // An asked part that is not temporary was not measured.
        if part_updates
            .iter()
            .any(|(i, _)| !touched.iter().any(|t| t.0.index == *i))
        {
            return Ok(());
        }
        let rec = self.page_rec(part);
        let engine = self.engine();
        let (keys_after, rows_after) = self.rows_and_keys(&rec)?;
        if !self.keys_as_measured(&rec, &b.standing, keys_before, &keys_after)? {
            return Ok(());
        }
        let variable_run = host.borrow().trapped_run_after_view_and_record();
        // Rec left on another row than the part stood on was not measured, unless that row is gone.
        let kept = keys_after.iter().any(|k| Self::same_key(k, &b.standing));
        if !keys_before.is_empty() && kept && !Self::same_key(&standing, &b.standing) {
            return Ok(());
        }
        let shape = Rebuild {
            before: keys_before.len(),
            after: keys_after.len(),
            written: *written,
            asks,
            open_edit: host.borrow().test_open_edit(),
            linked: Self::bundle_linked(&engine, host, b.index),
            extended: !page_of(&engine, part).extensions.is_empty(),
            variable_run,
            host_get: self.declares(host, "onaftergetrecord"),
            host_curr: self.declares(host, "onaftergetcurrrecord"),
            field_linked: Self::field_linked(&engine, host, b.index),
            lookup: host.borrow().lookup_setting_value,
        };
        // More rows than one read of the client holds, from none: which further rows it reads was not settled.
        if keys_before.is_empty() && keys_after.len() > CLIENT_ROWS {
            return Ok(());
        }
        // The part may have left the shape during the OnValidate (an edit of its own).
        // The cells of "PAG RF Tests" have one part standing on its first row, whose rows the OnValidate changed.
        let refilled = shape.refilled()
            && Self::refill_calls_measured(host, idx)
            // The cells' fill starts with `Rec.Reset()`: it may drop a filter, not add or change one.
            && rec.borrow().filters.iter().all(|f| crate::records::has_filter(&b.filters, f))
            && before.len() == 1
            && host.borrow().parts.len() == 1
            && host.borrow().hidden_parts.is_empty()
            && keys_before.first().is_none_or(|k| Self::same_key(k, &b.standing))
            && !(b.rows.len() == rows_after.len() && b.rows.iter().zip(&rows_after).all(|(x, y)| Self::same_key(x, y)));
        if !(shape.measured() || refilled) || !self.rebuild_part_measured(host, b.index, part) {
            return Ok(());
        }
        // A further part was asked only on the Full card, whose rebuilt part is extended. The rebuilt part read first
        // whatever that part was (`Full_*OtherPartAsked*`, `Full_*InfoPartAsked`).
        if touched.len() > 1 && !shape.extended {
            return Ok(());
        }
        // With the standing row gone and several left, the part was measured only with the fill leaving `Rec` on the first;
        // the runner shows the gone row there, or that first one.
        let on_gone_or_first =
            Self::same_key(&standing, &b.standing) || keys_after.first().is_some_and(|k| Self::same_key(k, &standing));
        if !kept && keys_after.len() > 1 && !on_gone_or_first {
            return Ok(());
        }
        if refilled {
            assume(Assumption::PartRefillRowsAfterHostValidate);
        } else {
            assume(Assumption::PartRereadAfterHostVariableRebuild);
        }
        // With the standing row gone, only a part left with one row reads it again at the close
        // (`OpenCard_OnSecondRowThreeBecomeOne_ReadsTheOneRow`, `OpenCard_OnThirdRowThreeBecomeTwo_GoesToTheFirst`).
        let stood_below = !keys_before.is_empty()
            && (kept || keys_after.len() == 1)
            && keys_after.first().is_some_and(|k| !Self::same_key(k, &b.standing));
        // The parts read in the order the host declares them (`Many_FurtherPartDeclaredFirstAsked`), whatever order they
        // were asked in (`Many_ThreeFurtherPartsAskedBackwards`).
        for (other, other_part, _, other_written) in &touched {
            if other.index == b.index {
                self.reread_rebuilt_part(part, stood_below, host.borrow().tree_calls.len())?;
                if keys_before.is_empty() && !keys_after.is_empty() {
                    self.stand_on_new_line_again(part)?;
                }
                // No cell of "PAG RF Tests" closes the host: the close keeps main's path.
                if refilled {
                    let mut p = part.borrow_mut();
                    p.host_refill = HostRefill::None;
                    p.reread_at_changes = None;
                }
            // A further part only asked reads its rows again, up to one read of them, when it has rows and stands on the first,
            // unlinked, unextended and of the measured shape (`Many_TwentyRowFurtherPartAsked_ReadsTwentyRowsThenTheFirst`,
            // `Many_TwentyOneRowFurtherPartAsked_*`); any other keeps main's path.
            } else if !*other_written
                && other
                    .keys
                    .as_ref()
                    .and_then(|k| k.first())
                    .is_some_and(|first| Self::same_key(first, &other.standing))
                && self.plain_part(host, other.index, other_part)
                && self.rebuild_part_measured(host, other.index, other_part)
                // The OnValidate left it on that row.
                && Self::same_key(&self.row_key(&self.page_rec(other_part))?, &other.standing)
            {
                self.reread_rebuilt_part(other_part, false, 0)?;
                // No cell moves in a further part before the close.
                let mut p = other_part.borrow_mut();
                p.host_refill = HostRefill::None;
                p.reread_at_changes = None;
            }
        }
        Ok(())
    }

    /// A close read an earlier rebuild left stays only past an OnValidate that asked no refresh or update, wrote no store,
    /// called into no temporary part and left each part's `Rec` on its row, as the one other control the cells set
    /// (`OpenCard_RebuildThenOtherSet_ReadsNothingMore`, `OpenCard_NextAfterRebuildThenOtherSet_ReadsRowTwoAtClose`); no cell
    /// has another, so the close then keeps main's path.
    pub(super) fn keep_rebuild_close_reads(
        &mut self,
        host: &St,
        part_updates: &[(usize, bool)],
        before: &[PartBefore],
        host_refreshed: bool,
    ) -> Result<(), Signal> {
        if host_refreshed || !part_updates.is_empty() {
            return Ok(());
        }
        let parts = host.borrow().parts.clone();
        let mut armed = Vec::new();
        for b in before {
            let Some((_, part)) = parts.iter().find(|(i, _)| *i == b.index) else {
                return Ok(());
            };
            let rec = self.page_rec(part);
            if self.store_changes(&rec) != b.changes
                || self.store.change_counter() != b.database
                || !Self::same_key(&self.row_key(&rec)?, &b.standing)
                // A call into the part, whatever it did.
                || part.borrow().code_reaches != b.reaches
            {
                return Ok(());
            }
            if let Some(a) = &b.armed {
                armed.push((part, a));
            }
        }
        for (part, a) in armed {
            let mut p = part.borrow_mut();
            p.host_refill = a.refill;
            p.reread_at_changes = Some(a.read_at);
        }
        Ok(())
    }

    /// Whether the calls on `host` since a rebuild, `mark` calls in, are ones the cells made before the close: values read,
    /// another page-variable control set, `First` and `Next` of a part (`OpenCard_RebuildThenOtherSet_ReadsNothingMore`,
    /// `OpenCard_NextAfterRebuildThenOtherSet_ReadsRowTwoAtClose`, `OpenCard_OnThirdRow_StaysOnIt`). After any other call, an
    /// action among them (`OpenCard_NextAfterRebuildThenAction_ReadsRowTwoAtClose`), the close keeps main's path.
    pub(super) fn calls_since_rebuild_measured(&self, host: &St, mark: usize) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, host);
        let h = host.borrow();
        super::pinned_shape::tree_calls_all_kept(&h)
            && h.tree_calls.iter().skip(mark).all(|c| match (c.part, c.call) {
                (_, TestCall::Read) => true,
                (None, TestCall::Write(i)) => matches!(page.controls[i].binding, ir::Binding::Var(_)),
                (None, TestCall::Page(PageMethod::Close)) => true,
                (Some(_), TestCall::Page(PageMethod::First | PageMethod::Next)) => true,
                (_, TestCall::Other(m)) => m == PageMethod::AssertEquals || Self::field_read(m),
                _ => false,
            })
    }

    /// A part that had no row stays on its new line when it reads the rows it got: the value shown is the default until a
    /// move (`OpenCard_NoRowBecomesOne_ReadsItInSetValue` `standing=0|...first=201|firstLog=|`).
    fn stand_on_new_line_again(&mut self, part: &St) -> Result<(), Signal> {
        let rec = self.page_rec(part);
        let fresh = self.initial_fields(rec.borrow().table as usize);
        rec.borrow_mut().fields = fresh;
        part.borrow_mut().cursor = Cursor::None;
        if !self.part_takes_no_line(part) {
            self.part_blank_line(part, 1)?;
        }
        Ok(())
    }

    /// A top-level Card over a stored table, on a row it holds no edit of, opened by the test's OpenEdit, trapped at `Page.Run(Id, Rec)` or
    /// trapped at a page variable's `Run()` after SetTableView and SetRecord, control `idx` bound to a page variable, and since
    /// the open only value reads, SetValue and action Invokes of the host and value reads, First and Next of its parts
    /// (`Full_RunVariable_RereadsTheNewRow`, `Full_ActionBeforeSet_RereadsTheNewRow`).
    fn rebuild_host_measured(&self, host: &St, idx: usize) -> bool {
        let engine = self.engine();
        let object = host.borrow().object as usize;
        let card = engine.object_facts[object].page_type == Some(ir::PageType::Card);
        let stored = self.has_source(host) && !self.page_rec(host).borrow().temporary;
        let variable = matches!(page_of(&engine, host).controls[idx].binding, ir::Binding::Var(_));
        let h = host.borrow();
        // A Lookup() is admitted only as the call that runs (`Rebuild::refilled`).
        let running = usize::from(
            h.lookup_setting_value
                && h.tree_calls
                    .last()
                    .is_some_and(|c| c.part.is_none() && c.call == TestCall::Other(PageMethod::Lookup)),
        );
        let calls = super::pinned_shape::tree_calls_all_kept(&h)
            && h.tree_calls[..h.tree_calls.len() - running]
                .iter()
                .all(|c| match (c.part, c.call) {
                    (None, TestCall::Write(_) | TestCall::Read) => true,
                    (Some(_), TestCall::Read | TestCall::Page(PageMethod::First | PageMethod::Next)) => true,
                    (None, TestCall::Other(PageMethod::Invoke)) => true,
                    // An assertion on a value reads it (the issue's repro reads the part this way before the change).
                    (_, TestCall::Other(PageMethod::AssertEquals)) => true,
                    (_, TestCall::Other(m)) => Self::field_read(m),
                    _ => false,
                });
        // A host page extension's triggers and subscribers to the host were not measured (`host_curr` reads the page's own).
        card && stored
            && page_of(&engine, host).ext_triggers.is_empty()
            && page_of(&engine, host).controls[idx].ext_triggers.is_empty()
            && Self::host_properties_measured(&engine, host)
            && !engine.events.any_subscriber_of(object)
            && variable
            && h.host.is_none()
            && (h.test_open_edit() || h.trapped_static_run_with_record() || h.trapped_run_after_view_and_record())
            && calls
            && h.cursor == Cursor::Row
            && !h.draft
            && !h.dirty
    }

    /// The calls before a `Rebuild::refilled` fill: only SetValue of this control, the running one among them (`*_AllRowsAgain_*`,
    /// `*_TwentyFiveThenTwo_*`), or the one Lookup() that runs (`*_Lookup*`).
    fn refill_calls_measured(host: &St, idx: usize) -> bool {
        let h = host.borrow();
        if h.lookup_setting_value {
            matches!(&h.tree_calls[..], [c] if c.part.is_none() && c.call == TestCall::Other(PageMethod::Lookup))
        } else {
            h.tree_calls
                .iter()
                .all(|c| c.part.is_none() && c.call == TestCall::Write(idx))
        }
    }

    /// A part without a `SubPageLink` or page extensions.
    fn plain_part(&self, host: &St, part_idx: usize, part: &St) -> bool {
        let engine = self.engine();
        let link = &page_of(&engine, host).controls[part_idx].part_link;
        link.as_ref().is_none_or(|l| l.entries.is_empty()) && page_of(&engine, part).extensions.is_empty()
    }

    /// An open ListPart over a temporary table with OnAfterGetRecord and without OnFindRecord, OnNextRecord and
    /// OnAfterGetCurrRecord and no subscriber, holding no edit; its control has no Provider and no
    /// SubPageView, a `SubPageLink` with both `field()` and `const()`, with `field()` entries only, or none, and the properties of that bundle
    /// (`part_properties_measured`). Its page extensions add no code the read runs (`extensions_add_no_read_code`).
    fn rebuild_part_measured(&self, host: &St, part_idx: usize, part: &St) -> bool {
        let engine = self.engine();
        let control = &page_of(&engine, host).controls[part_idx];
        let control_measured = control.ext_triggers.is_empty()
            && control.ext_modifies.is_empty()
            && control
                .props
                .iter()
                .all(|(k, _)| k.eq_ignore_ascii_case("applicationarea") || k.eq_ignore_ascii_case("subpagelink"));
        let link_measured = control.part_link.as_ref().is_none_or(|l| {
            l.provider.is_none()
                && l.view.is_none()
                && (l.entries.is_empty()
                    || Self::field_linked(&engine, host, part_idx)
                    || l.entries.iter().any(|e| matches!(e, ir::LinkEntry::Field(..)))
                        && !l.consts.is_empty()
                        && l.entries.iter().enumerate().all(|(n, e)| match e {
                            ir::LinkEntry::Field(..) => true,
                            ir::LinkEntry::Filter(..) => l.consts.contains(&n),
                            ir::LinkEntry::FieldFilter(..) => false,
                        }))
        });
        let linked = Self::bundle_linked(&engine, host, part_idx);
        let object = part.borrow().object as usize;
        let page = page_of(&engine, part);
        let list_part = engine.object_facts[object]
            .page_type
            .as_ref()
            .is_some_and(|t| t.lower() == "listpart");
        let triggers = self.declares(part, "onaftergetrecord")
            && ["onfindrecord", "onnextrecord", "onaftergetcurrrecord"]
                .iter()
                .all(|t| !self.declares(part, t));
        let properties = Self::part_properties_measured(&engine, object, linked);
        let p = part.borrow();
        link_measured
            && control_measured
            && properties
            && list_part
            && triggers
            && Self::extensions_add_no_read_code(&engine, page)
            && !engine.events.any_subscriber_of(object)
            && p.open
            && !p.dirty
    }

    /// The host declares no property that the plain Cards lack, or, when a part on it is extended, those of page 68606
    /// "PAG VR Full Card".
    fn host_properties_measured(engine: &crate::Engine, host: &St) -> bool {
        const FULL: [&str; 6] = [
            "extensible",
            "abouttitle",
            "abouttext",
            "datacaptionexpression",
            "insertallowed",
            "deleteallowed",
        ];
        let object = host.borrow().object as usize;
        let parts = host.borrow().parts.clone();
        let extended = parts.iter().any(|(_, p)| !page_of(engine, p).extensions.is_empty());
        properties_within(engine, object, if extended { &FULL } else { &[] })
    }

    /// The part has a `SubPageLink` that is not `field_linked`: the one of page 68601's bundle.
    fn bundle_linked(engine: &crate::Engine, host: &St, part_idx: usize) -> bool {
        let link = &page_of(engine, host).controls[part_idx].part_link;
        link.as_ref().is_some_and(|l| !l.entries.is_empty()) && !Self::field_linked(engine, host, part_idx)
    }

    /// The part's SubPageLink has entries, each `PartField = field(HostField)`, and no Provider or SubPageView
    /// ("PAG RF Linked Card").
    fn field_linked(engine: &crate::Engine, host: &St, part_idx: usize) -> bool {
        page_of(engine, host).controls[part_idx]
            .part_link
            .as_ref()
            .is_some_and(|l| {
                l.provider.is_none()
                    && l.view.is_none()
                    && l.consts.is_empty()
                    && !l.entries.is_empty()
                    && l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Field(..)))
            })
    }

    /// The part's properties are one of the two measured bundles: beside those that change no read, none for an unlinked
    /// part, and for a linked one `SourceTableView`, `InsertAllowed = false` and `DeleteAllowed = false` (page 68601
    /// "PAG VR Linked Part").
    fn part_properties_measured(engine: &crate::Engine, object: usize, linked: bool) -> bool {
        const PLAIN: [&str; 2] = ["sourcetabletemporary", "extensible"];
        const BUNDLE: [&str; 3] = ["sourcetableview", "insertallowed", "deleteallowed"];
        let properties = &engine.program.objects[object].properties;
        let off = |name: &str| {
            properties
                .iter()
                .any(|(k, v)| k.eq_ignore_ascii_case(name) && v.eq_ignore_ascii_case("false"))
        };
        if linked {
            let extra: Vec<&str> = PLAIN.iter().chain(&BUNDLE).copied().collect();
            // A view that only filters: a sorting or an order would change which row is first.
            let filters_only = properties.iter().any(|(k, v)| {
                k.eq_ignore_ascii_case("sourcetableview") && v.trim().to_ascii_lowercase().starts_with("where")
            });
            properties_within(engine, object, &extra) && filters_only && off("insertallowed") && off("deleteallowed")
        } else {
            properties_within(engine, object, &PLAIN)
        }
    }

    /// The page's extensions set no page property and have no page trigger and no subscriber: the triggers the read runs are
    /// the part's own. Their added and modified controls decide nothing in it (`Full_OpenEdit_RereadsTheNewRow`, page
    /// extension 68605 "PAG VR Ext Part Ext": an added field and a `modify` with a trigger).
    fn extensions_add_no_read_code(engine: &crate::Engine, page: &ir::Page) -> bool {
        page.ext_triggers.is_empty()
            && page
                .extensions
                .iter()
                .all(|ext| engine.program.objects[*ext].properties.is_empty() && !engine.events.any_subscriber_of(*ext))
    }

    /// The part reads from the row it stands on as its open read does: below the view's first row it reads that row once
    /// more first and steps back over the rows above it after the window (`OpenCard_OnSecondRow_StaysOnIt`
    /// `R2=202;R2=202;R3=203;R2=202;R1=201;`). A view with no row reads nothing
    /// (`OpenCard_OneRowBecomesNone_ShowsNoRow`).
    fn reread_rebuilt_part(&mut self, part: &St, stood_below: bool, calls: usize) -> Result<(), Signal> {
        part.borrow_mut().refresh.cancel();
        let rec = self.page_rec(part);
        let used = self.ret_used;
        let view = self.view_rows(&rec, usize::MAX);
        self.ret_used = used;
        let view = view?;
        // The row the part stood on is gone: it stands on the first (`OpenCard_OnSecondRowThreeBecomeOne_ReadsTheOneRow`).
        let stands = self.row_key(&rec)?;
        let table = self.table(&rec)?;
        if let Some(first) = view.first()
            && !view.iter().any(|r| Self::same_key(&table.primary_key(r), &stands))
        {
            rec.borrow_mut().fields = first.clone().into();
        }
        if view.is_empty() {
            let fresh = self.initial_fields(rec.borrow().table as usize);
            rec.borrow_mut().fields = fresh;
            let mut p = part.borrow_mut();
            p.cursor = Cursor::None;
            p.window.clear();
            p.window.from_start = false;
            p.stale = false;
            drop(p);
            // A part that takes a new line stands on it (value 0).
            if !self.part_takes_no_line(part) {
                self.part_blank_line(part, 1)?;
            }
            part.borrow_mut().host_refill = HostRefill::None;
            return Ok(());
        }
        let key = self.row_key(&rec)?;
        let below_first = part
            .borrow()
            .window
            .first()
            .is_some_and(|w| !Self::same_key(&w.key, &key));
        {
            let mut p = part.borrow_mut();
            p.window.clear();
            p.stale = false;
            p.landing_first = true;
            p.host_refill = HostRefill::Reading;
        }
        let r = self.read_window_from_row(part, below_first);
        let mut p = part.borrow_mut();
        p.landing_first = false;
        p.window.from_start = true;
        // With more than one row the host's close reads the row the part stands on (`OpenCard_ThreeRows_ReadsAllThenTheFirst`
        // `close` `R2=202;`); with one row it reads nothing.
        p.reread_at_changes = Some((self.store_changes(&rec), stood_below, calls));
        // Having stood below the first row, the close reads the row it stands on even with one row left
        // (`OpenCard_OnSecondRowThreeBecomeOne_ReadsTheOneRow`).
        p.host_refill = if r.is_ok() && (p.window.len() > 1 || stood_below) {
            HostRefill::Done(RefillFrom::Validate, AsksInHostCall::default())
        } else {
            HostRefill::None
        };
        r
    }

    fn read_window_from_row(&mut self, part: &St, below_first: bool) -> Result<(), Signal> {
        if below_first {
            self.page_trigger(part, "onaftergetrecord", vec![])?;
        }
        self.populate_window(part)?;
        if below_first && self.nav_next(part, -1)? {
            let forward = part.borrow_mut().window.take();
            self.read_rows_before_the_first(part, forward, false, None)?;
        }
        Ok(())
    }
}
