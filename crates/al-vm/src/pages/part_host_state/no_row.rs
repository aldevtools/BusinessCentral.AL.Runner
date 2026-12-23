//! A part linked by `const(..)` on a Card or Document host that stands on no record (al-runner issue 11290): BC does not
//! apply the link there at all. One decision, `link_not_applied`, from the state of the host; its readers:
//! - `sync_part` sets no link filter, so `Filter.GetFilter` is empty and a row the part inserts gets no `const` value;
//! - `page_first_row_from` shows no row, whatever the table holds;
//! - `move_without_link` (First, Next, Previous, Last) and `page_go_to_key_captions`;
//! - `const_card_part_no_row` (`TestField.Editable()`).
//!
//! BC's rules (assumption const-part-shows-no-row, until the corpus pins the probe ConstPartNoHostRecord.al, codeunit
//! 72669, corpus PR 2615; the Editable() reads also PartUnderGroupRowState.al, codeunit 81132, corpus PR 2588):
//! - a ListPart shows no row and no call reaches one, neither a line that matches the link nor another one;
//! - a CardPart shows no row either, First() and Last() answer No, but Next() and GoToKey reach any line of the table;
//! - the part's OnNewRecord and OnAfterGetCurrRecord run on the blank row, its OnFindRecord, OnNextRecord and
//!   OnAfterGetRecord never;
//! - a CardPart that shows no row reads `Editable()` No for every field bound to its record (KPlain_OpenEdit `PlainCCstN
//!   NYNYNY...`, Ctl_OpenEdit `CCstN`), and so does an unlinked one with `Editable = true` on a Card without a source table
//!   (Ctl_Empty_OpenEdit `CardTrue`). Field-linked and plain unlinked ones are `part_host_says_no`'s.

use super::*;
use crate::pages::array_element_editable::NewLineEntry;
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
        self.host_part(child, false).filter(|pc| {
            pc.const_cells()
                && pc.host_has_source
                && pc.host.borrow().cursor == Cursor::None
                && !self.part_is_provider(&pc.host, pc.idx)
        })
    }

    /// Whether part `st` stands, while its link is not applied, on a blank line that is stored at once when a field outside
    /// the key is typed: the line a ListPart shows (Q1 cells `Qty_*_Dir` `set tbl=//0/`) and the one New() started on a CardPart
    /// (`Qty_*_New`). The line New() started on a ListPart is stored when the test leaves it (`KL1_Qty_*_New`).
    pub(in crate::pages) fn on_blank_line_without_link(&self, st: &St) -> bool {
        let (untouched, entry) = {
            let s = st.borrow();
            (
                s.cursor != Cursor::None && s.draft && !s.dirty,
                s.new_line_entry,
            )
        };
        untouched
            && self.part_without_link(st).is_some_and(|pc| match entry {
                NewLineEntry::Moved | NewLineEntry::OpenOverEmptyTable => pc.list_part,
                NewLineEntry::Started => !pc.list_part,
                NewLineEntry::None => false,
            })
    }

    /// `CurrPage.Update` of host `host`, which stands on no record and refreshes its parts too where `parts` says so: a
    /// CardPart whose link is not applied and that a call moved onto a row shows the blank record again (Q3 cells `ReadUpd`,
    /// `after[raw ///`).
    pub(in crate::pages) fn refresh_card_parts_without_link(&mut self, host: &St, parts: bool) -> Result<(), Signal> {
        if !parts {
            return Ok(());
        }
        for (i, child) in Self::open_parts_with_hidden(host) {
            let on_row = {
                let c = child.borrow();
                c.open && c.cursor == Cursor::Row && !c.draft
            };
            if on_row && self.part_without_link(&child).is_some_and(|pc| !pc.list_part) {
                self.sync_part(host, i, &child)?;
            }
        }
        Ok(())
    }

    /// First, Next, Previous or Last on a part whose link is not applied. `None` for any other part, and for a step from a
    /// row a CardPart reached, which reads the table like a part without a link.
    pub(in crate::pages) fn move_without_link(&mut self, st: &St, how: PageMethod) -> Result<Option<bool>, Signal> {
        let Some(pc) = self.part_without_link(st) else {
            return Ok(None);
        };
        let (cursor, draft, started) = {
            let s = st.borrow();
            (s.cursor, s.draft, s.new_line_entry == NewLineEntry::Started)
        };
        let step = matches!(how, PageMethod::Next | PageMethod::Previous);
        if !pc.list_part && cursor == Cursor::Row && !draft && step {
            return Ok(None);
        }
        if let Left::Stay = self.leave_row(st, how)? {
            return Ok(Some(false));
        }
        if pc.list_part {
            // The client holds only the row the test typed: First() finds it when a call before stored it, Next() goes to
            // the blank line below it. A row New() started is not held.
            let typed = st.borrow().cursor == Cursor::Row;
            return Ok(Some(match how {
                _ if !typed => false,
                _ if draft && started => {
                    self.walk_onto_new_line(st)?;
                    false
                }
                PageMethod::Next => self.walk_onto_new_line(st)?,
                PageMethod::Previous => false,
                _ => !draft,
            }));
        }
        if !step {
            self.land_card_part_without_link(st)?;
            return Ok(Some(false));
        }
        // From the blank record to the first row after the blank key.
        let found = how == PageMethod::Next && self.nav_next(st, 1)?;
        if found {
            st.borrow_mut().cursor = Cursor::Row;
            self.arrive(st)?;
        }
        Ok(Some(found))
    }

    /// GoToKey `want` on a part whose link is not applied: a CardPart reads the whole table and shows the next row when none
    /// has the key, a ListPart reaches no row. `None` for any other part.
    pub(in crate::pages) fn go_to_key_without_link(&mut self, st: &St, want: &[Value]) -> Result<Option<bool>, Signal> {
        let Some(pc) = self.part_without_link(st) else {
            return Ok(None);
        };
        if pc.list_part {
            return Ok(Some(false));
        }
        let rec = self.page_rec(st);
        let key = self.table(&rec)?.keys[0].clone();
        let mut fresh = self.initial_fields(rec.borrow().table as usize);
        for (n, f) in key.iter().enumerate() {
            fresh[*f] = want[n].clone();
        }
        rec.borrow_mut().fields = fresh;
        if !self.nav_find(st, "=>")? {
            self.land_card_part_without_link(st)?;
            return Ok(Some(false));
        }
        st.borrow_mut().cursor = Cursor::Row;
        self.arrive(st)?;
        Ok(Some(Self::same_key(&self.row_key(&rec)?, want)))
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
                || self
                    .engine()
                    .events
                    .is_subscribed(object, &format!("{name}event"))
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
