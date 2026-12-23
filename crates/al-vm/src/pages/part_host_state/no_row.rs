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
        self.measured_host_part(child, false).is_some_and(|pc| {
            pc.const_cells()
                && pc.host_has_source
                && pc.host.borrow().cursor == Cursor::None
                && !self.part_is_provider(&pc.host, pc.idx)
        })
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
            && self
                .measured_host_part(st, false)
                .is_some_and(|pc| !pc.list_part && (pc.const_cells() || pc.unlinked_true_cells()))
    }
}
