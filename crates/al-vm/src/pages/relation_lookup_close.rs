//! How the list page a TableRelation lookup opened (`LookupKind::Relation`) closes, and what the lookup writes back, by
//! where the looked-up control is (al-runner issue 7479; corpus:"CEM Lookup Tests", codeunit 99524). Pinned for a field of a
//! top-level Card and of a ListPart on a Document; assumed for a field of a List the test opened with OpenEdit or OpenView
//! (relation-lookup-close-list, corpus PR 2059), from OpenEdit also through a lookup page with code of its own
//! (`relation_page_code_measured`); each in the exact shape of its cells (`relation_origin`, `pinned_origin`).
//! Served there: the action the page reports (`relation_close_action`), `TestPage.Close()` in the handler, the write-back
//! (`relation_pick_written`), the close after a handler error, the errors that come out wrapped or are swallowed after the
//! platform close, and OnClosePage errors at a close by an action or the platform; the error paths only where cells measure
//! errors (`relation_errors_served`). A veto of the close is refused. Every other place keeps the earlier closes (only
//! `LookupOK` writes, `TestPage.Close()` in the handler is refused). Entry points: `relation_origin`, `note_relation_close`
//! (by `close_with`), `relation_close_action` (by `close_action`), `relation_pick_written`, `relation_lookup_error` (by
//! `lookup_through_page`), `relation_close_page_error` (by `close_with`), `relation_errors_served` (by `page_close` and
//! `close_modal_after_handler_error`), `close_relation_lookup_after_handler_error`, `relation_open_runs_once` (by
//! `lookup_pre_open`).

use super::pinned_shape::{PinnedCode, TestCall};
use super::relation_lookup_page::{LookupStart, RowCode};
use super::*;
use al_builtins::page_op::PageMethod;

/// The start of the text of an error out of OnClosePage (`page_close`, corpus:"LT CC Page Leads"/TriggerError_OnQueryClosePage, corpus:"LT CC Page Leads"/TriggerError_OnClosePage).
pub(crate) const CLOSING_ERRORS: &str = "One or more errors occurred while closing the page.";

/// The refusal of an error out of a lookup from a List whose lookup page has code of its own, where its cells raise none
/// (`relation_errors_served`, `relation_lookup_error`).
const LIST_CODE_ERROR_REFUSED: &str = "an error out of a TableRelation lookup from a List whose lookup page has code of its own, other than an AL error of its OnQueryClosePage or OnClosePage after the handler returned or invoked OK (not pinned)";

/// The error an error of OnClosePage with the text `message` comes out as: `CLOSING_ERRORS`, two line breaks (shown as two
/// backslashes) and the text, with the code TestWrapped (corpus:"LT CC Page Leads"/TriggerError_OnQueryClosePage, corpus:"LT CC Page Leads"/TriggerError_OnClosePage).
pub(crate) fn closing_error(message: &str) -> Signal {
    error_code(format!("{CLOSING_ERRORS}\\\\{message}"), "TestWrapped")
}

/// Where the control whose `Lookup()` opened the relation's list page sits, for the places the corpus pins.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RelationOrigin {
    /// A field of a Card the test opened (corpus:"CEM Lookup Tests"/CardField_Lookup_HandlerReturns_NoError `Card.Ref.Lookup()`, page CEM Card).
    Card,
    /// A field of a ListPart on a Document the test opened (corpus:"CEM Lookup Tests" `Doc.Lines.RefCode.Lookup()`, page CEM Doc).
    DocumentListPart,
    /// A field of a List the test opened with OpenEdit (assumption relation-lookup-close-list: corpus PR 2059,
    /// CemLookupTests.al `ListField_*`, `ListFieldNewRow_*`, page CEM List), whose lookup page is the plain CEM Codes.
    List,
    /// The same field whose lookup page has more code: an action and OnOpenPage, a page extension, event subscribers
    /// (assumption relation-lookup-close-list: corpus PR 2059, CemLookupPageCodeTests.al `ListFieldActionOnOpen_*`,
    /// `ListFieldPageExt_*`, `ListFieldSubscriber_*`; `relation_page_code_measured`). Its cells raise errors in two handler
    /// modes only (`relation_errors_served`).
    ListCode,
    /// A field of a List the test opened with OpenView, the handler returning, invoking OK or Cancel, or calling Close(),
    /// and no page raising an error (assumption relation-lookup-close-list: corpus PR 2059, CemLookupTests.al
    /// `ListFieldOpenView_*`).
    ListView,
}

/// What closed the relation's list page.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RelationClose {
    /// The handler invoked OK (LookupOK).
    Ok,
    /// The handler invoked Cancel (LookupCancel).
    Cancel,
    /// The handler called `TestPage.Close()`.
    TestClose,
    /// The handler returned and the platform closed the page.
    Platform,
}

impl Session {
    /// The pinned place of control `idx` of page `st`, bound to the table field `field`, whose lookup opens the list page `related`, or `None` for every other
    /// shape (the lookup then closes and writes as before). Every fact of the pins is required (CemFixtures.al: pages CEM Card,
    /// CEM Doc with CEM Lines Part, lookup page CEM Codes; corpus:"CEM Lookup Tests" opens the card and the document with OpenEdit only):
    /// - the origin: a top-level Card or List, or a ListPart on a top-level Document, opened by the test with OpenEdit, or a
    ///   top-level List opened with OpenView (corpus PR 2059), neither modal nor in lookup mode, with no page extension and no
    ///   subscriber;
    /// - the control: a field of Rec declared by the page, with no trigger; its table field has no OnValidate or OnLookup
    ///   trigger, and the table no extension and no subscriber;
    /// - the lookup page: a List with `Editable = false` whose only code is its OnQueryClosePage and OnClosePage, whose controls
    ///   are a repeater and fields of Rec without triggers (no action, no part), with no extension and no subscriber, over a
    ///   table that runs no code (`page_code_is`).
    pub(super) fn relation_origin(
        &mut self,
        st: &St,
        idx: usize,
        field: &ir::Field,
        related: &St,
        holds_value: bool,
        start: Option<&Vec<Value>>,
    ) -> Result<Option<RelationOrigin>, Signal> {
        let engine = self.engine();
        let page_type = |s: &St| engine.object_facts[s.borrow().object as usize].page_type.clone();
        let plain_page = |s: &St| {
            let page = page_of(&engine, s);
            page.extensions.is_empty()
                && page.ext_triggers.is_empty()
                && !engine.events.any_subscriber_of(s.borrow().object as usize)
        };
        let opened_by_test = |s: &St, mode: PageMode| {
            let s = s.borrow();
            s.host.is_none() && s.opened_by_test && s.mode == mode && !s.modal && !s.lookup
        };
        let (host, modal, lookup) = {
            let s = st.borrow();
            (s.host.clone(), s.modal, s.lookup)
        };
        if modal || lookup || !plain_page(st) {
            return Ok(None);
        }
        let origin = match host {
            None => match page_type(st) {
                Some(ir::PageType::Card) if opened_by_test(st, PageMode::Edit) => Some(RelationOrigin::Card),
                Some(ir::PageType::List) if opened_by_test(st, PageMode::Edit) => Some(RelationOrigin::List),
                Some(ir::PageType::List) if opened_by_test(st, PageMode::View) => Some(RelationOrigin::ListView),
                _ => None,
            },
            Some((h, _)) => h.upgrade().and_then(|h| {
                (opened_by_test(&h, PageMode::Edit)
                    && plain_page(&h)
                    && page_type(&h) == Some(ir::PageType::Document)
                    && matches!(page_type(st), Some(ir::PageType::Other(t)) if t == "listpart"))
                .then_some(RelationOrigin::DocumentListPart)
            }),
        };
        let Some(origin) = origin else {
            return Ok(None);
        };
        let ctl = &page_of(&engine, st).controls[idx];
        if !matches!(ctl.binding, ir::Binding::Field(_))
            || ctl.kind != ir::ControlKind::Field
            || ctl.owner.is_some()
            || !ctl.triggers.is_empty()
            || !ctl.ext_triggers.is_empty()
        {
            return Ok(None);
        }
        let table = self.table(&self.page_rec(st))?;
        let table_object = table.object as usize;
        let field_ok = field.on_validate.is_none()
            && field.on_lookup.is_none()
            && field.ext_before_validate.is_empty()
            && field.ext_after_validate.is_empty()
            && engine.program.objects[table_object]
                .table
                .as_ref()
                .is_some_and(|x| x.extensions.is_empty())
            && !engine.events.any_subscriber_of(table_object);
        let editable_false = engine.program.objects[related.borrow().object as usize]
            .properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("Editable"))
            .is_some_and(|(_, v)| v.trim().eq_ignore_ascii_case("false"));
        if !field_ok || page_type(related) != Some(ir::PageType::List) || !editable_false {
            return Ok(None);
        }
        let plain = self.page_code_is(
            related,
            &PinnedCode {
                triggers: &["onqueryclosepage", "onclosepage"],
                control_triggers: &[],
                properties: &["editable"],
                action_props: None,
                part_props: None,
                table_triggers: &[],
                action_groups: false,
            },
        )?;
        let shape = if matches!(
            origin,
            RelationOrigin::List | RelationOrigin::ListView | RelationOrigin::Card
        ) {
            self.relation_page_shape(related)
        } else {
            None
        };
        let served = match (origin, shape) {
            (RelationOrigin::List | RelationOrigin::ListView, Some(shape)) => {
                let rec = self.page_rec(related);
                let rows = self.view_rows(&rec, usize::MAX)?;
                let start = Self::lookup_start_of(holds_value, start, &rows);
                let reads = Self::relation_reads_for(shape, start, rows.len());
                // A List opened with OpenView is measured over the plain page, blank or holding the middle row of three
                // (corpus-pr2059:"CEM Lookup Tests" `ListFieldOpenView_*`, `ListFieldOpenViewHolds_*`).
                let view_ok = plain && matches!(start, LookupStart::Blank | LookupStart::HeldRow { index: 1, of: 3 });
                match (origin, reads) {
                    (RelationOrigin::ListView, _) => view_ok.then_some(origin),
                    (_, Some(reads)) => {
                        related.borrow_mut().relation_reads = reads;
                        Some(if plain { origin } else { RelationOrigin::ListCode })
                    }
                    (_, None) => None,
                }
            }
            // A Card whose lookup page has code: the cells with OnOpenPage and an action (A) and with OnAfterGetRecord and
            // OnAfterGetCurrRecord (D) over three rows, blank or holding the middle row for D (corpus-pr2059:"CEM Lookup Trigger Tests"
            // :499-643 `CardFieldGetRecord_*`, `CardFieldActionOnOpen_*`).
            (RelationOrigin::Card, Some(shape)) if !plain => {
                let rec = self.page_rec(related);
                let rows = self.view_rows(&rec, usize::MAX)?;
                let start = Self::lookup_start_of(holds_value, start, &rows);
                let measured = rows.len() == 3
                    && shape.card_ok
                    && match start {
                        LookupStart::Blank => true,
                        LookupStart::HeldRow { index: 1, of: 3 } => shape.rows == RowCode::Own,
                        _ => false,
                    };
                measured.then_some(origin)
            }
            _ if plain => Some(origin),
            _ => None,
        };
        if matches!(
            served,
            Some(RelationOrigin::List | RelationOrigin::ListCode | RelationOrigin::ListView)
        ) || (served == Some(RelationOrigin::Card) && !plain)
        {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::RelationLookupCloseList);
        }
        Ok(served)
    }

    /// Whether the lookup leaves out its own run of the lookup page's OnOpenPage before the open (`lookup_pre_open`): from a
    /// List opened with OpenEdit the page runs OnOpenPage once (assumption relation-lookup-close-list: corpus PR 2059,
    /// CemLookupPageCodeTests.al ListFieldActionOnOpen_Lookup_HandlerReturns_NoError `O-codesA; Q-codesA LookupOK;`), from a
    /// Card twice (corpus:"LT Y80 LK Tests"/Y80_LK_Card_HoldsBlank `open();open();`).
    pub(super) fn relation_open_runs_once(related: &St) -> bool {
        matches!(
            related.borrow().relation_origin,
            Some(RelationOrigin::List | RelationOrigin::ListCode)
        )
    }

    /// The pinned place of the relation's list page `st` while the handler stays inside the pinned calls: none, or `GoToKey`
    /// first, then nothing, `OK().Invoke()`, `Cancel().Invoke()` or `Close()` (corpus:"CEM Lookup Tests" `CemCodesModal` modes 0, 1, 2,
    /// 3, 11, 12, 13); from a List opened with OpenView without `GoToKey` (modes 0, 1, 2, 3 of corpus PR 2059
    /// `ListFieldOpenView_*`). After any other call the lookup closes and writes as before.
    pub(super) fn pinned_origin(st: &St) -> Option<RelationOrigin> {
        use PageMethod::{Cancel, Close, GoToKey, Invoke, OK};
        use TestCall::{Other, Page};
        let origin = {
            let s = st.borrow();
            if s.lookup_kind != LookupKind::Relation {
                return None;
            }
            s.relation_origin?
        };
        let calls = Self::test_calls(st)?;
        let (moved, rest) = match calls.as_slice() {
            [Page(GoToKey), rest @ ..] => (true, rest),
            all => (false, all),
        };
        let moved_measured = matches!(
            (moved, origin),
            (false, _)
                | (
                    true,
                    RelationOrigin::Card
                        | RelationOrigin::DocumentListPart
                        | RelationOrigin::List
                        | RelationOrigin::ListCode
                )
        );
        (moved_measured
            && matches!(
                rest,
                [] | [Page(Close)]
                    | [Page(OK)]
                    | [Page(OK), Other(Invoke)]
                    | [Page(Cancel)]
                    | [Page(Cancel), Other(Invoke)]
            ))
        .then_some(origin)
    }

    /// OnQueryClosePage of the relation's list page `st` refused the close: the cells measure a veto from a List (OpenEdit or
    /// OpenView) only (corpus-pr2059:"CEM Lookup Tests" `ListField_Lookup_Handler*_Veto*`, `ListFieldOpenView_Lookup_HandlerReturns_Veto*`), so
    /// the lookup from a Card or a ListPart is refused.
    pub(super) fn refuse_relation_close_veto(&self, st: &St) -> Result<(), Signal> {
        if !matches!(
            Self::pinned_origin(st),
            None | Some(RelationOrigin::List | RelationOrigin::ListCode | RelationOrigin::ListView)
        ) {
            return unsupported("OnQueryClosePage of a TableRelation lookup page refused the close (not pinned)");
        }
        Ok(())
    }

    /// `close_with` asks the relation's list page `st` to close: notes what asked (`via_action`: an action the handler
    /// invoked, `test_close`: `TestPage.Close()`, else the platform after the handler returned).
    pub(super) fn note_relation_close(&self, st: &St, requested: &str, test_close: bool, via_action: bool) {
        if Self::pinned_origin(st).is_none() {
            return;
        }
        let asked = match (via_action, test_close) {
            (true, _) if matches!(requested, "OK" | "LookupOK") => RelationClose::Ok,
            (true, _) => RelationClose::Cancel,
            (false, true) => RelationClose::TestClose,
            (false, false) => RelationClose::Platform,
        };
        // The platform asks again after OnQueryClosePage refused the close of OK or Cancel: the page then closes as that action
        // asked (corpus-pr2059:"CEM Lookup Tests":2395+ `ListField_Lookup_HandlerOkFirstRow_VetoOnce` `value=C1 | Q-codes LookupOK;
        // Q-codes LookupOK; C-codes;`, `_HandlerCancel_VetoOnce` `value= | Q-codes LookupOK; Q-codes LookupOK; C-codes;`).
        let kept = st.borrow().relation_close;
        let again = asked == RelationClose::Platform && matches!(kept, Some(RelationClose::Ok | RelationClose::Cancel));
        if !again {
            st.borrow_mut().relation_close = Some(asked);
        }
    }

    /// The `Action` the relation's list page reports from a ListPart or a List field: LookupOK for every close, OK, Cancel,
    /// Close() and the platform's, also after a handler error (corpus:"CEM Lookup Tests" ListPartField_Lookup_HandlerReturns_NoError,
    /// _HandlerCancel_NoError, _HandlerClose_NoError `Q-codes LookupOK;`; corpus PR 2059, CemLookupTests.al
    /// ListField_Lookup_HandlerReturns_NoError, _HandlerCancel_NoError, _HandlerClose_NoError, _HandlerError_NoError,
    /// ListFieldOpenView_Lookup_HandlerReturns, _HandlerCancel, _HandlerClose `Q-codes LookupOK;`). From a Card field the lookup
    /// mapping of `close_action` applies (corpus:"CEM Lookup Tests"/CardField_Lookup_HandlerReturns_NoError,
    /// corpus:"CEM Lookup Tests"/CardField_Lookup_HandlerClose_NoError `Q-codes LookupCancel;`). `None`: not such a page.
    pub(super) fn relation_close_action(&self, st: &St) -> Option<&'static str> {
        matches!(
            Self::pinned_origin(st),
            Some(
                RelationOrigin::DocumentListPart
                    | RelationOrigin::List
                    | RelationOrigin::ListCode
                    | RelationOrigin::ListView
            )
        )
        .then_some("LookupOK")
    }

    /// Whether the error paths of this module serve an error the handler raised, out of the relation's list page `st`, from a
    /// pinned place whose cells raise errors: a Card, a ListPart and a List opened with OpenEdit (corpus:"CEM Lookup Tests"
    /// `*_HandlerError_*`; corpus-pr2059:"CEM Lookup Tests" `ListField_Lookup_Handler*_HandlerError_*`, `_Handler{Ok,Cancel,Close}ThenError`),
    /// and a List opened with OpenView (`ListFieldOpenView_Lookup_HandlerError`, `_Handler{Ok,Cancel,Close}ThenError`: `CEM handler
    /// error`, `TestWrapped:Dialog`, `Q-codes LookupOK; C-codes;`).
    /// From a List whose lookup page has more code, cells raise the handler's error after OK, Cancel or Close() only
    /// (CemLookupPageCodeTests.al `ListFieldActionOnOpen_Lookup_Handler{Ok,Cancel,Close}ThenError`); an error before the close was
    /// asked or after the handler returned is refused.
    pub(super) fn relation_errors_served(&self, st: &St) -> Result<bool, Signal> {
        match Self::pinned_origin(st) {
            Some(
                RelationOrigin::Card
                | RelationOrigin::DocumentListPart
                | RelationOrigin::List
                | RelationOrigin::ListView,
            ) => Ok(true),
            Some(RelationOrigin::ListCode) => match st.borrow().relation_close {
                Some(RelationClose::Ok | RelationClose::Cancel | RelationClose::TestClose) => Ok(true),
                Some(RelationClose::Platform) | None => unsupported(LIST_CODE_ERROR_REFUSED),
            },
            None => Ok(false),
        }
    }

    /// Whether the error paths serve an error out of the close itself (OnQueryClosePage, OnClosePage, an extension's or a
    /// subscriber's): where `relation_errors_served` does, and from a List whose lookup page has more code only after the handler
    /// returned or invoked OK (CemLookupPageCodeTests.al `*_Lookup_HandlerReturns_*Error`, `*_Lookup_HandlerOkFirstRow_*Error`).
    /// From a List opened with OpenView no cell raises one (corpus-pr2059:"CEM Lookup Tests" `ListFieldOpenView_*`): refused, as the page already
    /// reported its close action.
    pub(super) fn relation_close_errors_served(&self, st: &St) -> Result<bool, Signal> {
        match Self::pinned_origin(st) {
            Some(RelationOrigin::ListCode) => {
                use PageMethod::{Invoke, OK};
                use TestCall::{Other, Page};
                let how = st.borrow().relation_close;
                let calls = Self::test_calls(st).unwrap_or_default();
                match (how, calls.as_slice()) {
                    (Some(RelationClose::Platform), [])
                    | (Some(RelationClose::Ok), [Page(OK)] | [Page(OK), Other(Invoke)]) => Ok(true),
                    _ => unsupported(LIST_CODE_ERROR_REFUSED),
                }
            }
            Some(RelationOrigin::ListView) if st.borrow().relation_close.is_some() => unsupported(
                "an error while a TableRelation lookup page closes, from a List opened with OpenView (not measured)",
            ),
            _ => self.relation_errors_served(st),
        }
    }

    /// A `TestPage.Close()` in the handler of the relation's list page, from a List opened with OpenEdit, that the page's
    /// OnQueryClosePage refused: the lookup comes back without an error, asked once, and writes nothing (corpus-pr2059:"CEM Lookup Tests"
    /// `ListField_Lookup_HandlerClose_VetoAlways`, `_VetoOnce` `value= | Q-codes LookupOK;`). The page counts as
    /// closed with the action None. `None`: another page (the caller raises as before).
    pub(super) fn relation_vetoed_test_close(&mut self, st: &St) -> Option<Value> {
        if !matches!(
            Self::pinned_origin(st),
            Some(RelationOrigin::List | RelationOrigin::ListCode)
        ) {
            return None;
        }
        self.mark_closed(st);
        st.borrow_mut().result = Some("None".into());
        let members: std::sync::Arc<[String]> = al_builtins::value::ACTION_MEMBERS
            .iter()
            .map(|m| m.to_string())
            .collect();
        let none = al_builtins::value::ACTION_MEMBERS
            .iter()
            .position(|m| *m == "None")
            .unwrap_or(0) as i32;
        Some(Value::Option(none, members))
    }

    /// A `TestPage.Close()` in the handler of the relation's list page from a pinned place: the lookup comes back without an
    /// error (CemLookupTests.al:124 CardField_Lookup_HandlerClose_NoError and ListPartField_Lookup_HandlerClose_NoError
    /// `end|text` CEM_NO_ERROR); what it writes is `relation_pick_written`. `false` for every other page (refused by the caller).
    pub(super) fn relation_closed_in_handler(&self, st: &St) -> bool {
        Self::pinned_origin(st).is_some()
    }

    /// Whether the lookup writes the row the relation's list page stands on into the control, for a page from a pinned place;
    /// `None` for every other page (the caller writes on LookupOK only, as before). The page must have closed cleanly.
    /// - From a Card field: every close but Cancel writes, also Close() and the platform's close after the handler returned,
    ///   although the page reports LookupCancel (corpus:"CEM Lookup Tests"/CardField_Lookup_HandlerReturns_NoError HandlerReturns `value=C1`, corpus:"CEM Lookup Tests"/CardField_Lookup_HandlerClose_NoError HandlerClose `value=C1`,
    ///   corpus:"CEM Lookup Tests"/CardField_Lookup_HandlerPicksC2Returns_NoError HandlerPicksC2Returns `value=C2`, corpus:"CEM Lookup Tests"/CardField_Lookup_HandlerPicksC2Close_NoError HandlerPicksC2Close `value=C2`, corpus:"CEM Lookup Tests"/CardField_Lookup_HandlerCancel_NoError HandlerCancel `value=`).
    /// - From a ListPart or a List field only OK writes (ListPartField_Lookup_HandlerOkFirstRow_NoError `value=C1`,
    ///   _HandlerPicksC2Ok `value=C2`; _HandlerReturns, _HandlerCancel, _HandlerClose `value=`; corpus PR 2059
    ///   ListField_Lookup_*, ListFieldOpenView_Lookup_* and CemLookupPageCodeTests.al `*_NoError` of the same names).
    /// - OK on a new row of the List (`origin_page` not inserted yet) is refused: BC writes the value and stores no row
    ///   (corpus PR 2059, CemLookupTests.al ListFieldNewRow_Lookup_HandlerOkFirstRow_NoError `value=C1 ... (1 rows)`), the
    ///   runner's write inserts the row.
    pub(super) fn relation_pick_written(
        &self,
        origin_page: &St,
        related: &St,
        outcome: &Value,
    ) -> Result<Option<bool>, Signal> {
        let Some(origin) = Self::pinned_origin(related) else {
            return Ok(None);
        };
        let s = related.borrow();
        // A page whose OnQueryClosePage refused every ask reports None and writes nothing (corpus-pr2059:"CEM Lookup Tests":2315+
        // `ListField_Lookup_HandlerOkFirstRow_VetoAlways` `value= | Q-codes LookupOK; Q-codes LookupOK;`).
        let closed = matches!(outcome, Value::Option(n, m) if m.get(*n as usize).is_some_and(|a| a == "LookupOK" || a == "LookupCancel"))
            && !s.open;
        let Some(how) = s.relation_close else {
            return Ok(None);
        };
        let written = closed
            && match origin {
                RelationOrigin::Card => how != RelationClose::Cancel,
                RelationOrigin::DocumentListPart
                | RelationOrigin::List
                | RelationOrigin::ListCode
                | RelationOrigin::ListView => how == RelationClose::Ok,
            };
        if written && matches!(origin, RelationOrigin::List | RelationOrigin::ListCode) && origin_page.borrow().draft {
            return unsupported(
                "a TableRelation lookup picked with OK on a new row of a List: BC writes the value without storing the row (not served)",
            );
        }
        Ok(Some(written))
    }

    /// The handler of the relation's list page raised an error and left it open: the platform asks the close with the action of
    /// a handler that returned, OnQueryClosePage and OnClosePage run, and the lookup raises the handler's error
    /// (corpus:"CEM Lookup Tests"/CardField_Lookup_HandlerError_NoError `Q-codes LookupCancel; C-codes;`,
    /// ListPartField_Lookup_HandlerError_NoError `Q-codes LookupOK; C-codes;`). An OnQueryClosePage that shows an unhandled message
    /// stops the close there, and the handler's error still comes out (corpus:"CEM Lookup Tests"/CardField_Lookup_HandlerError_QueryCloseError
    /// `Q-codes LookupCancel;`). An error of OnClosePage then is refused by `close_with`.
    pub(super) fn close_relation_lookup_after_handler_error(&mut self, st: &St) -> Result<(), Signal> {
        // The handler's error is that unhandled message, raised by the close OK or Cancel asked in the handler: the close is
        // not asked again (corpus:"CEM Lookup Tests"/CardField_Lookup_HandlerOkFirstRow_QueryCloseError `Q-codes LookupOK;`, corpus:"CEM Lookup Tests"/CardField_Lookup_HandlerCancel_QueryCloseError _HandlerCancel_).
        if st.borrow().close.error() {
            self.mark_closed(st);
            return Ok(());
        }
        let a = self.unattended_action(st);
        match self.close_with(st, a, false, false) {
            Ok(_) if !st.borrow().open => Ok(()),
            // OnClosePage failed and the page closed (`relation_close_page_error`): the handler's error still comes out
            // (ListPartField_Lookup_HandlerError_ClosePageError `Q-codes LookupOK; C-codes;` `TestWrapped:Dialog`).
            Err(Signal::Error(_)) if !st.borrow().open => Ok(()),
            Err(Signal::Error(_)) if st.borrow().close.error() => {
                self.mark_closed(st);
                Ok(())
            }
            Ok(_) | Err(Signal::Error(_)) => unsupported(
                "a relation lookup page left open by a ModalPageHandler that raised an error, whose close then failed or was refused (not pinned)",
            ),
            Err(e) => Err(e),
        }
    }

    /// What an error out of the relation's list page does to the lookup, for a page from a pinned place; for every other page
    /// the error goes on as it was.
    /// - The platform's close after the handler returned, stopped by an OnQueryClosePage that shows an unhandled message, or
    ///   failed in OnClosePage (CardField_Lookup_HandlerReturns_ClosePageError, _HandlerReturns_ClosePageConfirmUnhandled,
    ///   ListPartField_Lookup_HandlerReturns_ClosePageError `value= | Q-codes ...; C-codes;`): the
    ///   lookup comes back without an error and writes nothing (corpus:"CEM Lookup Tests"/CardField_Lookup_HandlerReturns_QueryCloseError
    ///   `value= | Q-codes LookupCancel;` CEM_NO_ERROR, corpus:"CEM Lookup Tests"/CardField_Lookup_HandlerPicksC2Returns_QueryCloseError _HandlerPicksC2Returns_QueryCloseError,
    ///   ListPartField_Lookup_HandlerReturns_QueryCloseError). Whether that message becomes the last error is not pinned: the
    ///   last error refuses to be read until the next error replaces it.
    /// - Every other error comes out wrapped: an AL error of the handler with the code `TestWrapped:Dialog` (corpus:"CEM Lookup Tests"/CardField_Lookup_HandlerError_NoError
    ///   CardField_Lookup_HandlerError_NoError), the unhandled message of OnQueryClosePage after OK, Cancel or Close() with
    ///   `TestWrapped:MissingUIHandler` (corpus:"CEM Lookup Tests"/CardField_Lookup_HandlerOkFirstRow_QueryCloseError, corpus:"CEM Lookup Tests"/CardField_Lookup_HandlerCancel_QueryCloseError, corpus:"CEM Lookup Tests"/CardField_Lookup_HandlerClose_QueryCloseError); a code already
    ///   wrapped stays (OnClosePage at Close(), CardField_Lookup_HandlerClose_ClosePageError `TestWrapped`). Another code has no
    ///   pinned wrapped form: it becomes the unpinned mark.
    pub(super) fn relation_lookup_error(&mut self, related: &St, e: Signal) -> Result<Value, Signal> {
        let how = related.borrow().relation_close;
        // An error out of the close itself is served where the cells raise one (CemLookupPageCodeTests.al `*_QueryCloseError`,
        // `*_ClosePageError`, `*_ExtClosePageError`, `*_SubscriberClosePageError`); the handler's own error where its cells do.
        let close_error = matches!(&e, Signal::Error(x)
            if (x.code == "TestWrapped" && x.message.starts_with(CLOSING_ERRORS))
                || (x.code == "MissingUIHandler" && related.borrow().close.error()));
        let served = if close_error {
            self.relation_close_errors_served(related)?
        } else {
            self.relation_errors_served(related)?
        };
        let (true, Signal::Error(mut e)) = (served, e.clone()) else {
            return Err(e);
        };
        let close_page_error = e.code == "TestWrapped" && e.message.starts_with(CLOSING_ERRORS);
        let query_message = e.code == "MissingUIHandler" && related.borrow().close.error();
        if how == Some(RelationClose::Platform) && (query_message || close_page_error) {
            self.mark_closed(related);
            // What the last error is then is not pinned: every pin raises its own error right after the lookup. Measured on
            // the runner before this rule (PR 7816 review round 2): the message of OnQueryClosePage, or the error before the
            // lookup after an error of OnClosePage; neither is BC's, so the last error refuses to be read.
            self.last_error = al_builtins::native::unpinned_error();
            return Ok(Value::Null);
        }
        e.code = match e.code.as_str() {
            "Dialog" | "MissingUIHandler" => format!("TestWrapped:{}", e.code),
            c if c.starts_with("TestWrapped") => c.to_string(),
            _ => return Err(Signal::Error(Box::new(al_builtins::native::unpinned_error()))),
        };
        Err(Signal::Error(e))
    }

    /// An error of OnClosePage `r` when an action or the platform closes the relation's list page from a pinned place: the page
    /// closes, and the error comes out wrapped as at `TestPage.Close()`, for an AL error and for a Confirm no handler took
    /// (corpus:"CEM Lookup Tests"/CardField_Lookup_HandlerOkFirstRow_ClosePageError `One or more errors occurred while closing the
    /// page.\\CEM close page error` `TestWrapped`, CardField_Lookup_HandlerOkFirstRow_ClosePageConfirmUnhandled `...page.\\Unhandled
    /// UI: Confirm CEM close confirm?`, ListPartField_Lookup_HandlerCancel_ClosePageError). From a List whose lookup page has
    /// subscribers, an error of an OnClosePageEvent subscriber the same (corpus PR 2059, CemLookupPageCodeTests.al
    /// ListFieldSubscriber_Lookup_HandlerOkFirstRow_SubscriberClosePageError). `None` for every other page and error.
    pub(super) fn relation_close_page_error(&mut self, st: &St, r: &Result<Option<Value>, Signal>) -> Option<Signal> {
        let Err(Signal::Error(e)) = r else {
            return None;
        };
        match self.relation_close_errors_served(st) {
            Ok(true) => {}
            Ok(false) => return None,
            Err(refused) => return Some(refused),
        }
        if !matches!(e.code.as_str(), "Dialog" | "MissingUIHandler") {
            return None;
        }
        // A lookup page with more code: its cells raise an AL error only (CemLookupPageCodeTests.al `*_ClosePageError`).
        if e.code != "Dialog" && Self::pinned_origin(st) == Some(RelationOrigin::ListCode) {
            return Some(Signal::unsupported(LIST_CODE_ERROR_REFUSED));
        }
        self.mark_closed(st);
        Some(closing_error(&e.message))
    }
}
