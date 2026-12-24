//! A part linked by `const(..)` on a Card or Document host that stands on no record (al-runner issue 11290): BC does not
//! apply the link there at all. One decision, `link_not_applied`, from the state of the host; its readers:
//! - `sync_part` sets no link filter, so `Filter.GetFilter` is empty and a row the part inserts gets no `const` value;
//! - `page_first_row_from` shows no row, whatever the table holds;
//! - `move_without_link` (First, Next, Previous, Last), `go_to_key_without_link` and `new_line_without_link`;
//! - `const_card_part_no_row` (`TestField.Editable()`).
//!
//! - `gains_its_link`: a host that gains its first record makes such a part apply the link and read its rows.
//!
//! BC's rules (assumption const-part-shows-no-row, until the corpus pins the probe ConstPartNoHostRecord.al, codeunit
//! 72669, corpus PR 2615; the Editable() reads also PartUnderGroupRowState.al, codeunit 81132, corpus PR 2588):
//! - a ListPart shows no row and no call reaches one from the table, neither a line that matches the link nor another one:
//!   each step moves between the lines the test made, as `held_lines.rs` says;
//! - a key typed on a line already stored is gone at the next step (`drop_key_typed_on_stored_line`);
//! - a typed line below a typed row that cannot be saved raises at `Close()`. At the end of a test method its error
//!   takes the place of the test's own; a test without an error passes (`holds_typed_line_below_without_link`);
//!   after a step that could not save it `Close()` ends without an error (`drop_refused_line_without_link`), and an action of
//!   the host leaves it typed (`line_stays_before_host_action`);
//! - only part pages whose every cell is BC's are served (`page_with_cells`), the others keep their link: issue 11459;
//! - a CardPart shows no row either; First() and Last() answer No (First() reads the blank record again, Last() does
//!   nothing), Next() and GoToKey read any line of the table;
//! - CurrPage.Update saves what was typed and opens the part again;
//! - the part's OnNewRecord and OnAfterGetCurrRecord run on the blank row, its OnFindRecord, OnNextRecord and
//!   OnAfterGetRecord not at the open;
//! - a CardPart that shows no row reads `Editable()` No for every field bound to its record (KPlain_OpenEdit `PlainCCstN
//!   NYNYNY...`, Ctl_OpenEdit `CCstN`), and so does an unlinked one with `Editable = true` on a Card without a source table
//!   (Ctl_Empty_OpenEdit `CardTrue`). Field-linked and plain unlinked ones are `part_host_says_no`'s.

use super::held_lines::{HeldLines, Moved, Step};
use super::*;
use crate::pages::array_element_editable::NewLineEntry;
use crate::pages::draft::CHANGED_ROW_GONE;
use crate::pages::parts::LINK_GROUP;
use al_builtins::page_op::PageMethod;

/// The part page's triggers that see at the open that the link is not applied: they run on another record, or not at all.
const SEES_NO_ROW: [&str; 7] = [
    "onfindrecord",
    "onnextrecord",
    "onnewrecord",
    "onaftergetrecord",
    "onaftergetcurrrecord",
    "onqueryclosepage",
    "onclosepage",
];

/// The page properties that decide what a page does with its lines, each with the value it has where the page does not say it.
const LINE_PROPERTIES: [(&str, &str); 9] = [
    ("autosplitkey", "false"),
    ("delayedinsert", "false"),
    ("deleteallowed", "true"),
    ("editable", "true"),
    ("insertallowed", "true"),
    ("modifyallowed", "true"),
    ("multiplenewlines", "false"),
    ("sourcetabletemporary", "false"),
    ("sourcetableview", ""),
];

impl PartControl {
    /// The part controls the `const` cells have: a Card or a Document, without a property or with a literal
    /// `Editable = true` or `Enabled = true`, not added by a page extension.
    fn const_cells(&self) -> bool {
        (self.card_host || self.document_host)
            && matches!(self.link, Link::Const | Link::ConstAndFilter)
            && matches!(self.props, Props::None | Props::EditableTrue | Props::EnabledTrue)
            && !self.extension
    }

    /// A part whose CardPart without a row reads `Editable()` No, beside the `const(..)` ones: unlinked with a literal
    /// `Editable = true` on a Card that stands on no record or has no source table (the A cells with EDT, a Provider or not;
    /// Ctl_Empty_OpenEdit `CardTrue`), or linked by `filter(..)` only on a Card without a source table (the BF cells).
    fn no_row_reads_no_cells(&self) -> bool {
        let unlinked = self.card_host
            && self.link == Link::None
            && self.props == Props::EditableTrue
            && !self.extension
            && (!self.host_has_source || self.host.borrow().cursor == Cursor::None);
        unlinked || (self.link == Link::Filter && !self.host_has_source && self.fixed_link_cells())
    }
}

impl Session {
    /// Whether BC leaves the link of part `child` out, because its host stands on no record. Not measured, so with the link
    /// as before: a part another part links through as its Provider.
    pub(in crate::pages) fn link_not_applied(&self, child: &St) -> bool {
        self.part_without_link(child).is_some()
    }

    pub(super) fn part_without_link(&self, child: &St) -> Option<PartControl> {
        self.part_with_cells(child)
            .filter(|pc| pc.host.borrow().cursor == Cursor::None)
    }

    /// The control of part `child`, where the cells of this file cover it.
    fn part_with_cells(&self, child: &St) -> Option<PartControl> {
        self.host_part(child, false)
            .filter(|pc| pc.host_has_source && self.const_part_with_cells(pc, child))
    }

    /// Whether part `child` of control `pc` is linked by `const(..)` as the cells have it: its control, its page, and no other
    /// part links through it.
    fn const_part_with_cells(&self, pc: &PartControl, child: &St) -> bool {
        pc.const_cells() && self.page_with_cells(child, pc.list_part) && !self.part_is_provider(&pc.host, pc.idx)
    }

    /// Whether the page of part `child` is in a state where every cell is BC's (props cells BASE, NUM, DEF, DLI, DLAL, INFC,
    /// TMPO, TMPE). Every other state keeps its link: issue 11459 has their cells.
    fn page_with_cells(&self, child: &St, list_part: bool) -> bool {
        let engine = self.engine();
        let page = &engine.program.objects[child.borrow().object as usize];
        let says: Vec<(&str, String)> = LINE_PROPERTIES
            .iter()
            .filter_map(|(name, unsaid)| {
                let (_, value) = page.properties.iter().find(|(k, _)| k.eq_ignore_ascii_case(name))?;
                let value = value.trim().to_ascii_lowercase();
                (value != *unsaid).then_some((*name, value))
            })
            .collect();
        let says: Vec<(&str, &str)> = says.iter().map(|(name, value)| (*name, value.as_str())).collect();
        match (list_part, says.as_slice()) {
            (_, [] | [("deleteallowed", "false")] | [("delayedinsert", "true")]) => true,
            (true, [("autosplitkey", "true"), ("delayedinsert", "true")]) => true,
            (false, [("insertallowed", "false")]) => true,
            // Whoever fills the table, a trigger, a subscriber or a procedure of the page (TRG, S, M and PRC cells).
            (_, [("sourcetabletemporary", "true")]) => page.page.as_ref().is_some_and(|p| p.extensions.is_empty()),
            _ => false,
        }
    }

    /// Whether part `child` still stands without its link on a host that has its first record now: it applies the link and
    /// reads its rows (`H1_*_Gain` cells). Flags the test.
    pub(in crate::pages) fn gains_its_link(&self, child: &St) -> bool {
        let gains = self
            .part_with_cells(child)
            .is_some_and(|pc| pc.host.borrow().cursor == Cursor::Row)
            && !self
                .page_rec(child)
                .borrow()
                .filters
                .iter()
                .any(|f| f.group == LINK_GROUP);
        if gains {
            assume(Assumption::ConstPartShowsNoRow);
        }
        gains
    }

    /// Whether part `st` stands, while its link is not applied, on a blank line that is stored at once when a field outside
    /// the key is typed: the line a ListPart shows (Q1 cells `Qty_*_Dir` `set tbl=//0/`) and the one New() started on a CardPart
    /// (`Qty_*_New`). The line New() started on a ListPart is stored when the test leaves it (`KL1_Qty_*_New`).
    pub(in crate::pages) fn on_blank_line_without_link(&self, st: &St) -> bool {
        let s = st.borrow();
        s.cursor != Cursor::None
            && s.draft
            && !s.dirty
            && self.part_without_link(st).is_some_and(|pc| {
                if pc.list_part {
                    s.held_lines.as_ref().is_none_or(HeldLines::stored_at_first_field)
                } else {
                    s.new_line_entry == NewLineEntry::Started
                }
            })
    }

    /// `CurrPage.Update` of host `host`, which stands on no record and refreshes its parts too where `parts` says so: a part
    /// whose link is not applied saves what was typed and opens again (Q3 cells `ReadUpd`; `S_*_Upd`, `New Upd`, `Set Upd`).
    pub(in crate::pages) fn refresh_parts_without_link(&mut self, host: &St, parts: bool) -> Result<(), Signal> {
        if !parts {
            return Ok(());
        }
        for (i, child) in Self::open_parts_with_hidden(host) {
            if !child.borrow().open || self.part_without_link(&child).is_none() {
                continue;
            }
            if let Left::Stay = self.leave_row(&child, PageMethod::Next)? {
                continue;
            }
            // The line the test stood on is no position to read on from.
            {
                let mut c = child.borrow_mut();
                c.cursor = Cursor::None;
                c.draft = false;
                c.dirty = false;
            }
            self.sync_part(host, i, &child)?;
            self.hold_open_line_without_link(&child, true);
        }
        Ok(())
    }

    /// First, Next, Previous or Last on a part whose link is not applied. `None` for any other part, and for a step from a
    /// row a CardPart reached, which reads the table like a part without a link.
    pub(in crate::pages) fn move_without_link(&mut self, st: &St, how: PageMethod) -> Result<Option<bool>, Signal> {
        let Some(pc) = self.part_without_link(st) else {
            return Ok(None);
        };
        if pc.list_part {
            let step = match how {
                PageMethod::First => Step::First,
                PageMethod::Previous => Step::Previous,
                PageMethod::Next => Step::Next,
                _ => Step::Last,
            };
            return self.step_without_link(st, step).map(Some);
        }
        if how != PageMethod::Last || !self.shows_whole_key(st)? {
            self.drop_key_typed_on_stored_line(st)?;
        }
        if how == PageMethod::Last {
            // No, and the CardPart stays where it is: no trigger runs and nothing typed is saved (`S_KC_*_Last`).
            return Ok(Some(false));
        }
        let (cursor, draft) = {
            let s = st.borrow();
            (s.cursor, s.draft)
        };
        let step = matches!(how, PageMethod::Next | PageMethod::Previous);
        if cursor == Cursor::Row && !draft && step {
            return Ok(None);
        }
        if let Left::Stay = self.leave_row(st, how)? {
            return Ok(Some(false));
        }
        // Previous() from the line just stored reads the row before it (`Va_C_N_HK_P`).
        if how == PageMethod::Previous && draft && st.borrow().cursor == Cursor::Row {
            return Ok(None);
        }
        if !step {
            self.land_card_part_without_link(st)?;
            return Ok(Some(false));
        }
        // From the blank record to the first row after the blank key.
        Ok(Some(how == PageMethod::Next && self.read_on_without_link(st)?))
    }

    /// The next row of the table, read onto a CardPart whose link is not applied; false when there is none.
    fn read_on_without_link(&mut self, st: &St) -> Result<bool, Signal> {
        let found = self.nav_next(st, 1)?;
        if found {
            st.borrow_mut().cursor = Cursor::Row;
            self.arrive(st)?;
        }
        Ok(found)
    }

    /// The one blank line a ListPart whose link is not applied opens on, or shows after `CurrPage.Update` of its host (`updated`).
    pub(in crate::pages) fn hold_open_line_without_link(&mut self, st: &St, updated: bool) {
        let Some(pc) = self.part_without_link(st) else {
            st.borrow_mut().held_lines = None;
            return;
        };
        st.borrow_mut().held_lines = pc.list_part.then(|| HeldLines::open(updated));
        if !self.pages.scope_saved.iter().any(|p| Rc::ptr_eq(p, &pc.host)) {
            self.pages.scope_saved.push(pc.host);
        }
    }

    /// `New()` on part `st`, after the save: one more line where the link is not applied.
    pub(in crate::pages) fn new_line_without_link(&mut self, st: &St) -> Result<(), Signal> {
        if self.part_without_link(st).is_some_and(|pc| pc.list_part) {
            self.note_saved_line(st)?;
            Self::held_lines(st, HeldLines::start_line);
        }
        Ok(())
    }

    /// The line of the ListPart `st` is stored: by the save of a step, or at once when a field was typed.
    fn note_saved_line(&mut self, st: &St) -> Result<(), Signal> {
        self.drop_key_typed_on_stored_line(st)?;
        let stored = {
            let s = st.borrow();
            s.cursor == Cursor::Row && !s.draft
        };
        if stored {
            let row = self.page_rec(st).borrow().fields.to_vec();
            Self::held_lines(st, |held| held.saved(row));
        }
        Ok(())
    }

    /// The row part `st` stands on, stored, whose key the test typed over: the row as it was read. `None` for any other line.
    fn stored_line_with_typed_key(&mut self, st: &St) -> Result<Option<Vec<Value>>, Signal> {
        let stored = {
            let s = st.borrow();
            s.cursor == Cursor::Row && !s.draft && s.dirty
        };
        if !stored {
            return Ok(None);
        }
        let read = self.page_xrec_fields(st);
        let rec = self.page_rec(st);
        let key = self.table(&rec)?.primary_key(&read);
        if Self::same_key(&key, &self.row_key(&rec)?) {
            return Ok(None);
        }
        // No cell has it on a ListPart that reads its lines again: refused, as without this file.
        if st.borrow().held_lines.is_some() && self.rereads_lines(st) {
            return unsupported(CHANGED_ROW_GONE);
        }
        Ok(Some(read))
    }

    /// A step takes a key typed on a stored line back: the row keeps its key, and what else was typed stays (`L_O_QK_*`,
    /// `C_N_QK_*`, `V6_SetKeyM1KyNext`).
    fn drop_key_typed_on_stored_line(&mut self, st: &St) -> Result<(), Signal> {
        let Some(read) = self.stored_line_with_typed_key(st)? else {
            return Ok(());
        };
        let rec = self.page_rec(st);
        if self.shows_whole_key(st)? {
            // The row stays as it is stored, without the other values typed on it.
            rec.borrow_mut().fields = read.into();
            st.borrow_mut().dirty = false;
            return Ok(());
        }
        let key_fields = self.table(&rec)?.keys[0].clone();
        let mut fields = rec.borrow().fields.to_vec();
        for at in key_fields {
            fields[at] = read[at].clone();
        }
        rec.borrow_mut().fields = fields.into();
        Ok(())
    }

    /// Whether part `st` shows every field of the key (`Va`, `Vc` cells); false when one is not shown (`V0`, `Vb`, `Vd`). More than
    /// one is not measured.
    fn shows_whole_key(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let key = self.table(&rec)?.keys[0].clone();
        let engine = self.engine();
        let controls = &page_of(&engine, st).controls;
        let shown = |at: &usize| {
            controls
                .iter()
                .any(|c| matches!(c.binding, ir::Binding::Field(p) if p == *at))
        };
        match key.iter().filter(|at| !shown(at)).count() {
            0 => Ok(true),
            1 => Ok(false),
            _ => unsupported(CHANGED_ROW_GONE),
        }
    }

    /// First() or Previous() on the first line of the ListPart `st`: whether it goes on showing a key typed on the stored line.
    /// It does where nothing else was typed since the save (`V6_SetLastKyFirst`), not with another value (`L_O_QK_F`, `L_O_QK_P`),
    /// unless the part shows the whole key (`Va_L_O_QK_F`).
    fn shows_typed_key(&mut self, st: &St) -> Result<bool, Signal> {
        let Some(read) = self.stored_line_with_typed_key(st)? else {
            return Ok(false);
        };
        if self.shows_whole_key(st)? {
            return Ok(true);
        }
        let rec = self.page_rec(st);
        let key_fields = self.table(&rec)?.keys[0].clone();
        let r = rec.borrow();
        Ok((0..read.len()).all(|at| key_fields.contains(&at) || Self::same_values(&r.fields[at..=at], &read[at..=at])))
    }

    /// Whether the line of part `st` has a key and the control last typed is bound to a field outside it (`NewKySet*`).
    fn key_typed_before_the_focus(&mut self, st: &St) -> Result<bool, Signal> {
        let Some(focus) = st.borrow().focus else {
            return Ok(false);
        };
        let ir::Binding::Field(pos) = page_of(&self.engine(), st).controls[focus].binding else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let blank = table.primary_key(&self.initial_fields(table.object as usize));
        Ok(!table.keys[0].contains(&pos) && !Self::same_key(&blank, &self.row_key(&rec)?))
    }

    /// Whether a value typed after the key on part `st` leaves the line unsaved: the line `New()` started on a ListPart whose
    /// link is not applied is saved when the test leaves it (`NewKySetFirst`, `KL1_Qty_*_New`), not at a second control. A
    /// CardPart's waits too while its key is blank and control `idx`, just typed, stands before the key (`Vd_C_N_Q_*`).
    pub(in crate::pages) fn new_line_without_link_waits(&mut self, st: &St, idx: usize) -> Result<bool, Signal> {
        if !st.borrow().draft {
            return Ok(false);
        }
        let Some(pc) = self.part_without_link(st) else {
            return Ok(false);
        };
        if pc.list_part {
            return Ok(st.borrow().held_lines.as_ref().is_some_and(HeldLines::waits_for_a_step));
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let blank = table.primary_key(&self.initial_fields(table.object as usize));
        let engine = self.engine();
        let key_first = page_of(&engine, st).controls[..idx]
            .iter()
            .any(|c| matches!(c.binding, ir::Binding::Field(p) if table.keys[0].contains(&p)));
        Ok(!key_first && Self::same_key(&blank, &self.row_key(&rec)?))
    }

    /// Whether the open page `host` has a ListPart whose link is not applied, on a line typed below a typed row and not saved:
    /// when the test method ends with an error, the page closes and the error of a save that fails takes the place of the
    /// test's (`S_KL_E_SetNextSet`, `S_DL_E_SetNextSet`, `T_KL_NewSetNextSet`). A test that ends without an error passes
    /// (`End_KL_SetNextSet`, `End_DL_SetNextSet`); `Close()` raises (`T_KL_SetNextSetClose`).
    pub(in crate::pages) fn holds_typed_line_below_without_link(&self, host: &St) -> bool {
        host.borrow().open
            && Self::open_parts_with_hidden(host).into_iter().any(|(_, child)| {
                // A step that could not save it left it `refused`: then the page closes without a word (`T_KL_SetNextSetPrev`).
                !child.borrow().refused && self.typed_line_below_without_link(&child)
            })
    }

    /// Whether part `st`, whose link is not applied, stands on a line typed below a typed row, or in the place of one.
    fn typed_line_below_without_link(&self, st: &St) -> bool {
        let s = st.borrow();
        (s.dirty || s.cursor == Cursor::Row)
            && s.held_lines
                .as_ref()
                .is_some_and(|held| held.below_typed_line() || held.replaces_typed_line())
            && self.link_not_applied(st)
    }

    /// Whether the typed line of part `st` stays unsaved, without an error, before an action of its host: the line below a typed
    /// row that cannot be saved (`T_KL_SetNextSetUpd`, `V6_SetNextSetUpd`). Saves it where it can be saved.
    pub(in crate::pages) fn line_stays_before_host_action(&mut self, st: &St) -> Result<bool, Signal> {
        Ok(self.typed_line_below_without_link(st) && matches!(self.leave_row(st, PageMethod::Next)?, Left::Stay))
    }

    /// Drops the line of part `st` that a step could not save, as its host closes: `Close()` ends without an error
    /// (`T_KL_SetNextSetFirstClose`, `V6_SetNextSetFirstClose`).
    /// So is a key typed on a stored line (`V*_QK_X`).
    pub(in crate::pages) fn drop_refused_line_without_link(&mut self, st: &St) -> Result<(), Signal> {
        if self.link_not_applied(st) {
            st.borrow_mut().drop_refused_line();
            self.drop_key_typed_on_stored_line(st)?;
        }
        Ok(())
    }

    /// Whether the client reads a typed line of part `st` again: OnAfterGetCurrRecord runs on the page, its own (also an empty
    /// one), an extension's or a subscriber's (the KL, EMP, EXT and SUB cells against the V0 and V6 ones).
    fn rereads_lines(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        self.declares_or_ext_declares(st, "onaftergetcurrrecord")
            || self.engine().events.is_subscribed(object, "onaftergetcurrrecordevent")
    }

    /// Saves the line of the ListPart `st` before a step; false when it cannot be saved: then the part stays on it, whatever the
    /// step (`SetNextSetFirst`, `SetNextSetPrev`).
    fn save_held_line(&mut self, st: &St) -> Result<bool, Signal> {
        if let Left::Stay = self.leave_row(st, PageMethod::Last)? {
            return Ok(false);
        }
        self.note_saved_line(st)?;
        Ok(true)
    }

    /// Saves what was typed on the parts of `host` whose link is not applied, as the last variable of the page goes away. A line
    /// that cannot be saved is lost without an error (`Read_KL_SetNextSet`, `Proc_KL_SetNextSet`).
    pub(in crate::pages) fn save_lines_without_link(&mut self, host: &St) -> Result<(), Signal> {
        for (_, child) in Self::open_parts_with_hidden(host) {
            if self.link_not_applied(&child) && !child.borrow().refused {
                self.drop_key_typed_on_stored_line(&child)?;
                self.leave_row(&child, PageMethod::Last)?;
            }
        }
        Ok(())
    }

    /// The lines the client holds of the ListPart `st`.
    fn held_lines<T>(st: &St, f: impl FnOnce(&mut HeldLines<Vec<Value>>) -> T) -> T {
        f(st.borrow_mut().held_lines.get_or_insert_with(|| HeldLines::open(false)))
    }

    /// Does `step` on the ListPart `st`, whose link is not applied, as `held_lines.rs` says.
    fn step_without_link(&mut self, st: &St, step: Step) -> Result<bool, Signal> {
        let at_top = Self::held_lines(st, |held| held.on_first_line());
        if at_top && matches!(step, Step::First | Step::Previous) && self.shows_typed_key(st)? {
            return Ok(step == Step::First);
        }
        self.note_saved_line(st)?;
        let typed = st.borrow().dirty;
        if let Some(answer) = Self::held_lines(st, |held| held.stays(step, typed)) {
            return Ok(answer);
        }
        if !self.save_held_line(st)? {
            return Ok(false);
        }
        let rereads = self.rereads_lines(st);
        let moved = Self::held_lines(st, |held| held.step(step, rereads));
        self.show_held_line(st, moved, step == Step::Next)
    }

    /// GoToKey `want` on the ListPart `st`, whose link is not applied, as `held_lines.rs` says.
    fn go_to_key_on_held_lines(&mut self, st: &St, want: &[Value]) -> Result<bool, Signal> {
        if self.stored_line_with_typed_key(st)?.is_some() && self.shows_whole_key(st)? {
            return Ok(Self::same_key(&self.row_key(&self.page_rec(st))?, want));
        }
        self.note_saved_line(st)?;
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let blank_key = Self::same_key(&table.primary_key(&self.initial_fields(table.object as usize)), want);
        let has_key = Self::same_key(&self.row_key(&rec)?, want);
        let typed = st.borrow().dirty;
        // KyKeyOwn, KySetKeyOwn, SetKeyBlank: the typed line is found and not saved.
        if let Some(answer) = Self::held_lines(st, |held| held.go_to_key_stays(typed, has_key, blank_key)) {
            return Ok(answer);
        }
        let keyed = typed && self.key_typed_before_the_focus(st)?;
        if !self.save_held_line(st)? {
            return Ok(false);
        }
        let rereads = self.rereads_lines(st);
        let moved = Self::held_lines(st, |held| {
            held.go_to_key(rereads, keyed, blank_key, |row| {
                Self::same_key(&table.primary_key(row), want)
            })
        });
        self.show_held_line(st, moved, false)
    }

    /// Shows the line the test stands on after a step, with the runs of OnNewRecord and OnAfterGetCurrRecord it took, and gives
    /// the step's answer. `walked`: the step was Next(). A part opened for view has no line to read again.
    fn show_held_line(&mut self, st: &St, moved: Moved, walked: bool) -> Result<bool, Signal> {
        if st.borrow().mode == PageMode::View {
            return Ok(moved.answer);
        }
        st.borrow_mut().dirty = false;
        let (row, below) = Self::held_lines(st, |held| (held.row().cloned(), held.below_typed_line()));
        if walked && below {
            self.land_on_new_line(st)?;
        } else if moved.runs > 0 {
            self.land_on_part_open_line_runs(st, moved.runs)?;
        }
        if let Some(row) = row {
            self.page_rec(st).borrow_mut().fields = row.into();
            {
                let mut s = st.borrow_mut();
                s.cursor = Cursor::Row;
                s.draft = false;
                s.placeholder_line = false;
            }
            self.set_xrec(st);
        }
        Ok(moved.answer)
    }

    /// GoToKey `want` on a part whose link is not applied. A ListPart reaches no row of the table: Yes only when the line it
    /// shows has the key. A CardPart walks the table from the blank record to the key; without it, it walks a second time, to
    /// the row or the started line it stood on (`KeyL1KeyMiss`, `NewKeyMiss`, `NewKyKeyMiss`), unless the first walk ended there
    /// (`KeyMissKeyMiss`, `KeyM1KeyMiss`). `None` for any other part.
    pub(in crate::pages) fn go_to_key_without_link(&mut self, st: &St, want: &[Value]) -> Result<Option<bool>, Signal> {
        let Some(pc) = self.part_without_link(st) else {
            return Ok(None);
        };
        if pc.list_part {
            return self.go_to_key_on_held_lines(st, want).map(Some);
        }
        self.drop_key_typed_on_stored_line(st)?;
        self.save_row(st)?;
        st.borrow_mut().take_after_new();
        let rec = self.page_rec(st);
        let stood_on = self.row_key(&rec)?;
        let on_line = {
            let s = st.borrow();
            s.cursor == Cursor::Row || s.new_line_entry == NewLineEntry::Started
        };
        let found = self.walk_card_part_to(st, want)?;
        if !found && on_line && !Self::same_key(&self.row_key(&rec)?, &stood_on) {
            self.walk_card_part_to(st, &stood_on)?;
        }
        Ok(Some(found))
    }

    /// Reads a CardPart whose link is not applied from the blank record on, row by row, until the one with key `want`; false
    /// when it ends on the last row.
    fn walk_card_part_to(&mut self, st: &St, want: &[Value]) -> Result<bool, Signal> {
        self.land_card_part_without_link(st)?;
        while self.read_on_without_link(st)? {
            if Self::same_key(&self.row_key(&self.page_rec(st))?, want) {
                return Ok(true);
            }
        }
        Ok(false)
    }

    /// The blank record a CardPart shows while its link is not applied: OnNewRecord and OnAfterGetCurrRecord run on it, twice
    /// on a host opened for edit and once on one opened for view (Q2 cells `New`, `Curr`; First() runs them again).
    pub(in crate::pages) fn land_card_part_without_link(&mut self, st: &St) -> Result<(), Signal> {
        let runs = if st.borrow().mode == PageMode::View { 1 } else { 2 };
        {
            let mut s = st.borrow_mut();
            s.cursor = Cursor::None;
            s.draft = false;
        }
        for _ in 0..runs {
            let rec = self.page_rec(st);
            let fresh = self.initial_fields(rec.borrow().table as usize);
            rec.borrow_mut().fields = fresh;
            self.page_trigger(st, "onnewrecord", vec![Value::Boolean(true)])?;
            self.page_event(st, "onnewrecordevent", None, Some(true))?;
            self.populate_expressions(st)?;
            self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
            self.page_event(st, "onaftergetcurrrecordevent", None, None)?;
        }
        Ok(())
    }

    /// Flags the test as it reaches part `part` while its link is not applied: before that the test sees nothing of it.
    pub(in crate::pages) fn assume_no_row_reached(&self, part: &St) {
        if self.has_source(part) && self.link_not_applied(part) {
            assume(Assumption::ConstPartShowsNoRow);
        }
    }

    /// Flags the open of part `st` whose link is not applied, when code of the part page sees it: its own trigger, an
    /// extension's or a subscriber's.
    pub(in crate::pages) fn assume_no_row_landing(&self, st: &St) {
        let object = st.borrow().object as usize;
        let seen = SEES_NO_ROW.iter().any(|name| {
            self.declares_or_ext_declares(st, name)
                || self.engine().events.is_subscribed(object, &format!("{name}event"))
        });
        if seen {
            assume(Assumption::ConstPartShowsNoRow);
        }
    }

    /// Whether field `read` of part `st` belongs to a CardPart of these cells that shows no row and is bound to its record.
    pub(in crate::pages) fn const_card_part_no_row(&self, st: &St, read: usize) -> bool {
        let engine = self.engine();
        let control = &page_of(&engine, st).controls[read];
        let record_field = control.kind == ir::ControlKind::Field && matches!(control.binding, ir::Binding::Field(_));
        drop(engine);
        record_field
            && st.borrow().cursor == Cursor::None
            && (self.part_without_link(st).is_some_and(|pc| !pc.list_part)
                || self.measured_host_part(st, false).is_some_and(|pc| {
                    !pc.list_part && (self.const_part_with_cells(&pc, st) || pc.no_row_reads_no_cells())
                }))
    }
}
