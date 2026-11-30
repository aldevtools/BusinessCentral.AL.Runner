//! Code a test body runs beside its own procedures, which no cell of the committed-before-failure assumption has
//! ([`DataAccess::side_code_effects`](super::DataAccess::side_code_effects), read by al-testrun
//! `isolation/failed_test.rs` `committed_after_insert`). Entry points: `SideCode::of`, `Session::note_frame_entered`.
//!
//! The cells call only procedures of codeunits from the test body: the pages and the table of corpus PR 1713
//! SqTestPageAfterCommit.al TA-TM (SqTestPageFixture.al page 79585, SqMixedAccessFixture.al page 79523, table 79520)
//! have no triggers, and no cell has an event subscriber or a handler but the `[PageHandler]` of SqEarlierCommit.al EG
//! (:536), which only closes its page. So every frame entered inside a test body whose routine is a trigger, an event
//! subscriber, a handler or a routine of a page or page extension counts; a `[PageHandler]` does not, and instead every
//! frame entered, Record write, AL Commit(), Page or TestPage call other than Close and error leaving a frame while it
//! runs counts.

use crate::Session;
use crate::ui::UiKind;
use al_builtins::page_op::PageOp;
use al_ir as ir;

/// What a routine is to [`Session::note_frame_entered`].
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub(crate) enum SideCode {
    /// A procedure of a codeunit, table, report or other object that is no page: the code of the cells.
    #[default]
    Plain,
    /// A trigger, an event subscriber, a handler other than a `[PageHandler]`, or a routine of a page or page extension.
    Counted,
    /// A `[PageHandler]` (EG's handler).
    PageHandler,
}

impl SideCode {
    /// The kind of routine `r` of an object of kind `kind`.
    pub(crate) fn of(r: &ir::Routine, kind: ir::ObjKind) -> SideCode {
        SideCode::of_parts(r.is_trigger, &r.attributes, kind)
    }

    fn of_parts(is_trigger: bool, attributes: &[ir::Attribute], kind: ir::ObjKind) -> SideCode {
        match attributes.iter().find_map(|a| UiKind::from_attribute(&a.name)) {
            Some(UiKind::Page) => SideCode::PageHandler,
            Some(_) => SideCode::Counted,
            None if is_trigger
                || matches!(kind, ir::ObjKind::Page | ir::ObjKind::PageExtension)
                || attributes
                    .iter()
                    .any(|a| a.name.eq_ignore_ascii_case("EventSubscriber")) =>
            {
                SideCode::Counted
            }
            None => SideCode::Plain,
        }
    }
}

impl Session {
    /// A frame of a routine of kind `side` is entered (`Session::call_inner`).
    #[inline]
    pub(crate) fn note_frame_entered(&mut self, side: SideCode) {
        if side != SideCode::Plain || self.access_notes.page_handlers > 0 {
            self.side_frame_entered(side);
        }
    }

    #[cold]
    fn side_frame_entered(&mut self, side: SideCode) {
        if side == SideCode::Counted || self.access_notes.page_handlers > 0 {
            self.note_side_effect();
        }
        self.access_notes.page_handlers += u32::from(side == SideCode::PageHandler);
    }

    /// The frame of a routine of kind `side` is left, normally or by an error.
    #[inline]
    pub(crate) fn note_frame_left(&mut self, side: SideCode) {
        if side == SideCode::PageHandler {
            self.access_notes.page_handlers = self.access_notes.page_handlers.saturating_sub(1);
        }
    }

    /// An error leaves a frame.
    pub(crate) fn note_error_leaving(&mut self) {
        if self.access_notes.page_handlers > 0 {
            self.note_side_effect();
        }
    }

    /// `written` table writes by an outermost table call from AL code, or (`written` 1) an AL Commit().
    pub(super) fn note_write_or_commit(&mut self, written: u64) {
        if written > 0 && self.access_notes.page_handlers > 0 && self.counting_side_code() {
            self.access_notes.access.side_code_effects += written;
        }
    }

    /// A Page or TestPage call `method`: EG's handler calls only Close.
    pub(super) fn note_page_call_side(&mut self, method: PageOp) {
        if method != PageOp::TestPageClose && self.access_notes.page_handlers > 0 {
            self.note_side_effect();
        }
    }

    fn note_side_effect(&mut self) {
        if self.counting_side_code() {
            self.access_notes.access.side_code_effects += 1;
        }
    }

    /// Inside a test method body while [`Session::note_tx_ends`] notes.
    fn counting_side_code(&self) -> bool {
        self.access_notes.in_body && self.access_notes.tx_log.is_some()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn of(is_trigger: bool, attribute: Option<&str>, kind: ir::ObjKind) -> SideCode {
        let attributes: Vec<ir::Attribute> = (attribute.into_iter())
            .map(|name| ir::Attribute {
                name: name.into(),
                args: vec![],
                text: String::new(),
                publisher: ir::PublisherRef::NotSubscriber,
            })
            .collect();
        SideCode::of_parts(is_trigger, &attributes, kind)
    }

    #[test]
    fn triggers_subscribers_handlers_and_page_routines_count_and_a_page_handler_is_apart() {
        let codeunit = ir::ObjKind::Codeunit;
        assert_eq!(of(false, None, codeunit), SideCode::Plain);
        assert_eq!(of(false, None, ir::ObjKind::Table), SideCode::Plain);
        assert_eq!(of(true, None, ir::ObjKind::Table), SideCode::Counted);
        assert_eq!(of(false, None, ir::ObjKind::Page), SideCode::Counted);
        assert_eq!(of(false, None, ir::ObjKind::PageExtension), SideCode::Counted);
        for counted in [
            "EventSubscriber",
            "MessageHandler",
            "ModalPageHandler",
            "ConfirmHandler",
        ] {
            assert_eq!(of(false, Some(counted), codeunit), SideCode::Counted, "{counted}");
        }
        assert_eq!(of(false, Some("PageHandler"), codeunit), SideCode::PageHandler);
        assert_eq!(of(false, Some("Test"), codeunit), SideCode::Plain);
    }
}
