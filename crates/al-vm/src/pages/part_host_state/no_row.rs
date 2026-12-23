//! A part linked by `const(..)` on a Card or Document host that stands on no record (al-runner issue 11290): BC does not
//! apply the link there at all. One decision, `link_not_applied`, from the state of the host; its readers:
//! - `sync_part` sets no link filter, so `Filter.GetFilter` is empty and a row the part inserts gets no `const` value;
//! - `page_first_row_from` shows no row, whatever the table holds;
//! - `move_without_link` (First, Next, Previous, Last) and `page_go_to_key_captions`;
//! - `const_card_part_no_row` (`TestField.Editable()`).
//!
//! - `gains_its_link`: a host that gains its first record makes such a part apply the link and read its rows.
//!
//! BC's rules (assumption const-part-shows-no-row, until the corpus pins the probe ConstPartNoHostRecord.al, codeunit
//! 72669, corpus PR 2615; the Editable() reads also PartUnderGroupRowState.al, codeunit 81132, corpus PR 2588):
//! - a ListPart shows no row and no call reaches one from the table, neither a line that matches the link nor another one;
//!   a move between the lines the test made reads the line again, which shows the part blank;
//! - a CardPart shows no row either; First() and Last() answer No (First() reads the blank record again, Last() does
//!   nothing), Next() and GoToKey read any line of the table;
//! - CurrPage.Update saves what was typed and opens the part again;
//! - the part's OnNewRecord and OnAfterGetCurrRecord run on the blank row, its OnFindRecord, OnNextRecord and
//!   OnAfterGetRecord not at the open;
//! - a CardPart that shows no row reads `Editable()` No for every field bound to its record (KPlain_OpenEdit `PlainCCstN
//!   NYNYNY...`, Ctl_OpenEdit `CCstN`), and so does an unlinked one with `Editable = true` on a Card without a source table
//!   (Ctl_Empty_OpenEdit `CardTrue`). Field-linked and plain unlinked ones are `part_host_says_no`'s.

use super::*;
use crate::pages::array_element_editable::NewLineEntry;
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

/// Where a ListPart whose link is not applied stands.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Line {
    /// The blank line the part opened on, or one read again.
    Open,
    /// A line `New()` started, untouched.
    New,
    /// The blank line below the row the test typed and left with `Next()`.
    BelowStoredRow,
    /// A line with a key field typed, not stored yet.
    Typed,
    /// The same on a line `New()` started, or any value typed there.
    TypedNew,
    /// The typed row, stored.
    Stored,
}

impl PartControl {
    /// The part controls the `const` cells have: a Card or a Document, without a property or with a literal
    /// `Editable = true` or `Enabled = true`, not added by a page extension.
    fn const_cells(&self) -> bool {
        (self.card_host || self.document_host)
            && matches!(self.link, Link::Const | Link::ConstAndFilter)
            && matches!(self.props, Props::None | Props::EditableTrue | Props::EnabledTrue)
            && !self.extension
    }

    /// An unlinked part with a literal `Editable = true` on a Card without a source table (Ctl_Empty_OpenEdit `CardTrue`).
    fn unlinked_true_cells(&self) -> bool {
        self.card_host
            && !self.host_has_source
            && self.link == Link::None
            && self.props == Props::EditableTrue
            && !self.extension
    }
}

impl Session {
    /// Whether BC leaves the link of part `child` out, because its host stands on no record. Not measured, so with the link
    /// as before: a part another part links through as its Provider.
    pub(in crate::pages) fn link_not_applied(&self, child: &St) -> bool {
        self.part_without_link(child).is_some()
    }

    fn part_without_link(&self, child: &St) -> Option<PartControl> {
        self.part_with_cells(child)
            .filter(|pc| pc.host.borrow().cursor == Cursor::None)
    }

    /// The control of part `child`, where the cells of this file cover it.
    fn part_with_cells(&self, child: &St) -> Option<PartControl> {
        self.host_part(child, false)
            .filter(|pc| pc.const_cells() && pc.host_has_source && !self.part_is_provider(&pc.host, pc.idx))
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
        let (untouched, entry) = {
            let s = st.borrow();
            (s.cursor != Cursor::None && s.draft && !s.dirty, s.new_line_entry)
        };
        untouched
            && self.part_without_link(st).is_some_and(|pc| match entry {
                NewLineEntry::Moved | NewLineEntry::OpenOverEmptyTable | NewLineEntry::BelowStoredRow => pc.list_part,
                NewLineEntry::Started => !pc.list_part,
                NewLineEntry::None => false,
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
            return self.move_list_part_without_link(st, how).map(Some);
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

    fn line_without_link(st: &St) -> Line {
        let s = st.borrow();
        let started = s.new_line_entry == NewLineEntry::Started;
        match s.cursor {
            Cursor::Row if !s.draft => Line::Stored,
            _ if started && (s.dirty || s.cursor == Cursor::Row) => Line::TypedNew,
            _ if s.dirty => Line::Typed,
            _ if started => Line::New,
            _ if s.new_line_entry == NewLineEntry::BelowStoredRow => Line::BelowStoredRow,
            _ => Line::Open,
        }
    }

    /// A move of a ListPart whose link is not applied (`S_KL_*`, `S_DL_*`, Q1 cells). The client holds the lines the test made,
    /// none read from the table: a move to a line above reads that line again, which shows the part blank.
    fn move_list_part_without_link(&mut self, st: &St, how: PageMethod) -> Result<bool, Signal> {
        let line = Self::line_without_link(st);
        // A stored line is the typed row: First() finds it and Previous() has nothing above it, and neither saves it.
        if line == Line::Stored && matches!(how, PageMethod::First | PageMethod::Previous) {
            return Ok(how == PageMethod::First);
        }
        if let Left::Stay = self.leave_row(st, how)? {
            return Ok(false);
        }
        let (answer, runs) = match (line, how) {
            (Line::Stored | Line::TypedNew, PageMethod::Next) => {
                if !self.walk_onto_new_line(st)? {
                    return Ok(false);
                }
                if line == Line::Stored {
                    st.borrow_mut().new_line_entry = NewLineEntry::BelowStoredRow;
                }
                return Ok(true);
            }
            (Line::Typed, _) | (_, PageMethod::Next) => return Ok(false),
            (Line::Open, PageMethod::Last) => (false, 2),
            (Line::Open, _) => return Ok(false),
            (_, PageMethod::Last) => (false, 3),
            (Line::New | Line::TypedNew, PageMethod::Previous) => (true, 1),
            (Line::New | Line::TypedNew, _) => (false, 1),
            (Line::BelowStoredRow, PageMethod::Previous) => (true, 2),
            (Line::BelowStoredRow, _) => (false, 2),
            (Line::Stored, _) => return Ok(false),
        };
        self.reload_blank_line(st, runs)?;
        Ok(answer)
    }

    /// The blank line of a ListPart again, with `runs` of OnNewRecord and OnAfterGetCurrRecord. A part opened for view has
    /// no line to read again.
    fn reload_blank_line(&mut self, st: &St, runs: usize) -> Result<(), Signal> {
        if st.borrow().mode == PageMode::View {
            return Ok(());
        }
        st.borrow_mut().dirty = false;
        self.land_on_part_open_line_runs(st, runs)
    }

    /// GoToKey `want` on a part whose link is not applied. A CardPart starts at the blank record and reads the table until the
    /// key; without it the part returns to the row it was on, or stays on the last one. A ListPart reaches no row. `None` for
    /// any other part.
    pub(in crate::pages) fn go_to_key_without_link(&mut self, st: &St, want: &[Value]) -> Result<Option<bool>, Signal> {
        let Some(pc) = self.part_without_link(st) else {
            return Ok(None);
        };
        if pc.list_part {
            let runs = match Self::line_without_link(st) {
                Line::Open | Line::Typed => return Ok(Some(false)),
                Line::New | Line::BelowStoredRow => 2,
                Line::TypedNew | Line::Stored => 3,
            };
            if let Left::Go = self.leave_row(st, PageMethod::Last)? {
                self.reload_blank_line(st, runs)?;
            }
            return Ok(Some(false));
        }
        let rec = self.page_rec(st);
        let on_row = {
            let s = st.borrow();
            s.cursor == Cursor::Row && !s.draft
        };
        let back = if on_row { Some(self.row_key(&rec)?) } else { None };
        if let Left::Stay = self.leave_row(st, PageMethod::Last)? {
            return Ok(Some(false));
        }
        self.land_card_part_without_link(st)?;
        while self.read_on_without_link(st)? {
            if Self::same_key(&self.row_key(&rec)?, want) {
                return Ok(Some(true));
            }
        }
        if let Some(back) = back {
            self.land_card_part_without_link(st)?;
            let key = self.table(&rec)?.keys[0].clone();
            let mut fresh = self.initial_fields(rec.borrow().table as usize);
            for (n, f) in key.iter().enumerate() {
                fresh[*f] = back[n].clone();
            }
            rec.borrow_mut().fields = fresh;
            if self.nav_find(st, "=")? {
                st.borrow_mut().cursor = Cursor::Row;
                self.arrive(st)?;
            }
        }
        Ok(Some(false))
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
                || self
                    .measured_host_part(st, false)
                    .is_some_and(|pc| !pc.list_part && (pc.const_cells() || pc.unlinked_true_cells())))
    }
}
