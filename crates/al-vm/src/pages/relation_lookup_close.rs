//! How the list page a TableRelation lookup (`LookupKind::Relation`) opened closes, and what the lookup writes back, by
//! where the looked-up control is (al-runner issue 7479; corpus:"CEM Lookup Tests", codeunit 99524). Pinned for a field of a
//! top-level Card and of a ListPart on a Document; assumed for a field of a List the test opened with OpenEdit or OpenView, and
//! for a Card over a lookup page with code (relation-lookup-close-list, corpus PR 2059), only in the combinations of the table
//! `relation_lookup_cells.rs` (`relation_origin` finds the row, `pinned_origin` checks the handler's calls against it).
//! Served there: the action the page reports (`relation_close_action`), `TestPage.Close()` in the handler, the write-back
//! (`relation_pick_written`), the close after a handler error, the errors that come out wrapped or are swallowed after the
//! platform close, and OnClosePage errors at a close by an action or the platform; the error paths and the veto only where the
//! row has cells for them (`relation_errors_served`, `refuse_relation_close_veto`). Every other place and combination keeps
//! the earlier closes (only `LookupOK` writes, `TestPage.Close()` in the handler is refused). Entry points: `relation_origin`,
//! `note_relation_close` (by `close_with`), `relation_close_action` (by `close_action`), `relation_pick_written`,
//! `relation_lookup_error` (by `lookup_through_page`), `relation_close_page_error` (by `close_with`), `relation_errors_served`
//! (by `page_close` and `close_modal_after_handler_error`), `close_relation_lookup_after_handler_error`,
//! `relation_open_runs_once` (by `lookup_pre_open`). The new row of a List is `relation_lookup_draft.rs`.

use super::pinned_shape::{PinnedCode, TestCall};
use super::relation_lookup_cells::{Cell, CellOrigin, CloseError, MAX_ROWS, MISS, Modes, cell_for, has, mode_of};
use super::*;
use al_builtins::page_op::PageMethod;

/// The refusal of an error out of the close that no cell of the row has.
const CLOSE_ERROR_NOT_MEASURED: &str = "an error out of the close of a TableRelation lookup from a List in a handler mode or of a kind no cell has (not measured)";

/// The start of the text of an error out of OnClosePage (`page_close`, corpus:"LT CC Page Leads"/TriggerError_OnQueryClosePage, corpus:"LT CC Page Leads"/TriggerError_OnClosePage).
pub(crate) const CLOSING_ERRORS: &str = "One or more errors occurred while closing the page.";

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
    /// CemLookupTests.al `ListField_*`, `ListFieldNewRow_*`, page CEM List; its lookup pages are the shapes of
    /// `relation_lookup_cells.rs`).
    List,
    /// A field of a List the test opened with OpenView (assumption relation-lookup-close-list: corpus PR 2059, CemLookupTests.al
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
    ///   subscriber; a List's own triggers are OnModifyRecord, OnInsertRecord, OnQueryClosePage and OnClosePage at most, and its
    ///   table's OnInsert and OnModify at most (CemFixtures.al "CEM List", "CEM Row");
    /// - the control: a field of Rec declared by the page, with no trigger; its table field has no OnValidate or OnLookup
    ///   trigger, and the table no extension and no subscriber;
    /// - the lookup page: a List with `Editable = false`. From a Card or ListPart with the plain page: whose only code is its
    ///   OnQueryClosePage and OnClosePage, whose controls are a repeater and fields of Rec without triggers (no action, no
    ///   part), with no extension and no subscriber, over a table that runs no code (`page_code_is`). From a List, or a Card
    ///   over a page with code: a shape of `relation_page_shape` with a row of the table of cells for the origin, the related
    ///   rows (at most four are read) and the start of the lookup (`cell_for`).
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
        let opened_new = host.is_none() && opened_by_test(st, PageMode::New);
        let origin = match host {
            None => match page_type(st) {
                Some(ir::PageType::Card) if opened_by_test(st, PageMode::Edit) => Some(RelationOrigin::Card),
                Some(ir::PageType::List) if opened_by_test(st, PageMode::Edit) || opened_new => {
                    Some(RelationOrigin::List)
                }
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
        // The new row of a List has cells of its own (`relation_lookup_draft.rs`), for a row whose key was typed and is not stored.
        let new_row = origin == RelationOrigin::List && st.borrow().draft;
        if opened_new && !new_row || new_row && !self.relation_new_row_typed(st)? {
            return Ok(None);
        }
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
        let from_list = matches!(origin, RelationOrigin::List | RelationOrigin::ListView);
        if from_list && !self.list_origin_code_ok(st, table_object) {
            return Ok(None);
        }
        let plain = !from_list
            && self.page_code_is(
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
        let served = match origin {
            RelationOrigin::DocumentListPart => plain.then_some(origin),
            RelationOrigin::Card if plain => Some(origin),
            _ => {
                let cell_origin = match origin {
                    RelationOrigin::List if opened_new => CellOrigin::NewList,
                    RelationOrigin::List => CellOrigin::List,
                    RelationOrigin::ListView => CellOrigin::View,
                    _ => CellOrigin::Card,
                };
                // The shape first: a page that is no shape reads no related row.
                match self.relation_page_shape(related) {
                    None => None,
                    Some(page) => {
                        let rec = self.page_rec(related);
                        // One row more than a cell has: a larger table has no row.
                        let rows = self.view_rows(&rec, MAX_ROWS + 1)?;
                        let start = Self::lookup_start_of(holds_value, start, &rows);
                        let cell = cell_for(page, cell_origin, rows.len(), start, new_row)
                            .filter(|c| !c.draft || self.relation_draft_origin_code_is(st, table_object, c));
                        cell.map(|cell| {
                            let mut r = related.borrow_mut();
                            // A Card reads the row again at the close (TT CardFieldGetRecord_*); only a List defers the reads.
                            if matches!(cell_origin, CellOrigin::List | CellOrigin::NewList) {
                                r.relation_reads = Self::reads_of(cell.page, start);
                            }
                            r.relation_cell = Some(cell);
                            origin
                        })
                    }
                }
            }
        };
        if served.is_some() && related.borrow().relation_cell.is_some() {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::RelationLookupCloseList);
        }
        Ok(served)
    }

    /// The origin List's own code is only what the cells' List has: its triggers OnModifyRecord, OnInsertRecord,
    /// OnQueryClosePage and OnClosePage, and its table's OnInsert and OnModify (CemFixtures.al "CEM List", "CEM Row"; the cells
    /// of corpus PR 2059 never run them in a lookup; the cells of a new row run OnInsertRecord and the table's OnInsert at a Cancel,
    /// and compare their bodies, `relation_draft_origin_code_is`).
    fn list_origin_code_ok(&self, st: &St, table: usize) -> bool {
        let engine = self.engine();
        let page_ok = page_of(&engine, st).triggers.iter().all(|(n, _)| {
            matches!(
                n.as_str(),
                "onmodifyrecord" | "oninsertrecord" | "onqueryclosepage" | "onclosepage"
            )
        });
        let table_ok = engine.program.objects[table].routines.iter().all(|r| {
            !r.is_trigger
                || r.field.is_none() && matches!(r.name.to_ascii_lowercase().as_str(), "oninsert" | "onmodify")
        });
        page_ok && table_ok
    }

    /// Whether the lookup leaves out its own run of the lookup page's OnOpenPage before the open (`lookup_pre_open`): from a
    /// List opened with OpenEdit the page runs OnOpenPage once (assumption relation-lookup-close-list: corpus PR 2059,
    /// CemLookupPageCodeTests.al ListFieldActionOnOpen_Lookup_HandlerReturns_NoError `O-codesA; Q-codesA LookupOK;`), from a
    /// Card twice (corpus:"LT Y80 LK Tests"/Y80_LK_Card_HoldsBlank `open();open();`).
    pub(super) fn relation_open_runs_once(related: &St) -> bool {
        related.borrow().relation_origin == Some(RelationOrigin::List)
    }

    /// The pinned place of the relation's list page `st` while the handler stays inside the pinned calls. A page with a row of the
    /// table of cells (`relation_cell`): the handler's calls are a mode of the row (`mode_of`). The earlier pins (a Card, a ListPart): none, or `GoToKey`
    /// first, then nothing, `OK().Invoke()`, `Cancel().Invoke()` or `Close()` (corpus:"CEM Lookup Tests" `CemCodesModal` modes 0,
    /// 1, 2, 3, 11, 12, 13). After any other call the lookup closes and writes as before.
    pub(super) fn pinned_origin(st: &St) -> Option<RelationOrigin> {
        Self::served_mode(st).map(|(origin, _)| origin)
    }

    /// `pinned_origin` and, for a page with a row of the table of cells, the handler's mode.
    pub(super) fn served_mode(st: &St) -> Option<(RelationOrigin, Option<(&'static Cell, Modes)>)> {
        use PageMethod::{Cancel, Close, GoToKey, Invoke, OK};
        use TestCall::{Other, Page};
        let (origin, cell, goto) = {
            let s = st.borrow();
            if s.lookup_kind != LookupKind::Relation {
                return None;
            }
            (s.relation_origin?, s.relation_cell, s.relation_goto)
        };
        let twice_same = matches!(st.borrow().relation_hits.as_slice(), [a, b] if a == b);
        let calls = Self::test_calls(st)?;
        if let Some(cell) = cell {
            let mode = mode_of(
                &calls,
                goto,
                cell.is_plain_blank_view(),
                cell.repeats_goto(),
                twice_same,
            )?;
            // A GoToKey to a missing key is measured as the error the page raises, which ends the handler.
            if mode == MISS && !st.borrow().relation_handler_error {
                return None;
            }
            return has(cell.modes, mode).then_some((origin, Some((cell, mode))));
        }
        let rest = match calls.as_slice() {
            [Page(GoToKey), rest @ ..] => rest,
            all => all,
        };
        matches!(
            rest,
            [] | [Page(Close)]
                | [Page(OK)]
                | [Page(OK), Other(Invoke)]
                | [Page(Cancel)]
                | [Page(Cancel), Other(Invoke)]
        )
        .then_some((origin, None))
    }

    /// OnQueryClosePage of the relation's list page `st` refused the close: the cells measure a veto in the modes of the row's
    /// `veto` set (corpus-pr2059:"CEM Lookup Tests" `ListField_Lookup_Handler*_Veto*`, `ListFieldOpenView_Lookup_HandlerReturns_Veto*`,
    /// CemLookupPageCodeTests.al `ListFieldActionOnOpen_Lookup_Handler*_Veto*`). In another mode of a row it is refused: the
    /// first ask already reported LookupOK, as every cell does, so the earlier paths cannot answer the rest; a Card or a
    /// ListPart is refused too (no cell).
    pub(super) fn refuse_relation_close_veto(&self, st: &St) -> Result<(), Signal> {
        match Self::served_mode(st) {
            None => Ok(()),
            Some((_, None)) => {
                unsupported("OnQueryClosePage of a TableRelation lookup page refused the close (not pinned)")
            }
            // A Card's first ask and close are the earlier path's: a veto stays the earlier path's too
            // (corpus-pr2114:"CEM Lookup Bare More Tests" `CardFieldPageA_Lookup_Handler{Returns,OkFirstRow}_Veto{Always,Once}`, `CardFieldPageD_*`: the earlier
            // path answers them; a mode no cell has keeps it, as before the cells).
            Some((_, Some((cell, _)))) if cell.origin == CellOrigin::Card => Ok(()),
            Some((_, Some((cell, mode)))) => {
                if !has(cell.veto, mode) {
                    return unsupported(
                        "OnQueryClosePage of a TableRelation lookup page refused the close in a handler mode no cell measures with a veto (not measured)",
                    );
                }
                st.borrow_mut().relation_vetoed = true;
                Ok(())
            }
        }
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
            Some(RelationOrigin::DocumentListPart | RelationOrigin::List | RelationOrigin::ListView)
        )
        .then_some("LookupOK")
    }

    /// Whether the error paths of this module serve an error the handler raised, out of the relation's list page `st`, from a
    /// pinned place whose cells raise errors: a Card and a ListPart with the plain page (corpus:"CEM Lookup Tests" `*_HandlerError_*`),
    /// and a page with a row of the table of cells for the handler's mode (`Cell::serves_handler_error`: corpus PR 2059 "CEM
    /// Lookup Tests" `ListField_Lookup_Handler*_HandlerError_*`, `_Handler{Ok,Cancel,Close}ThenError`, `ListFieldOpenView_*`,
    /// CemLookupPageCodeTests.al `ListFieldActionOnOpen_Lookup_Handler{Ok,Cancel,Close}ThenError`). After a veto the error is
    /// refused (no cell raises one there).
    pub(super) fn relation_errors_served(&self, st: &St) -> Result<bool, Signal> {
        let Some((_, cell)) = Self::served_mode(st) else {
            return Ok(false);
        };
        let Some((cell, mode)) = cell else {
            return Ok(true);
        };
        if st.borrow().relation_vetoed {
            return unsupported(
                "an error of the handler of a TableRelation lookup whose page's OnQueryClosePage refused the close (not measured)",
            );
        }
        let how = st.borrow().relation_close;
        // The platform asks for the close after a handler that raised before any call too (`close_relation_lookup_after_handler_error`).
        Ok(cell.serves_handler_error(
            mode,
            matches!(
                how,
                Some(RelationClose::Ok | RelationClose::Cancel | RelationClose::TestClose)
            ),
        ))
    }

    /// Whether the error paths serve an error out of the close itself (OnQueryClosePage, OnClosePage, an extension's or a
    /// subscriber's; `confirm`: the Confirm of OnClosePage that no handler took): where `relation_errors_served` does for the
    /// earlier pins, and for a row of the table of cells in the modes of its `close_error` and `confirm_error` sets
    /// (CemLookupPageCodeTests.al `*_Lookup_HandlerReturns_*Error`, `*_Lookup_HandlerOkFirstRow_*Error`; corpus PR 2059 "CEM Lookup
    /// Tests" `ListField_Lookup_Handler*_QueryCloseError`, `_ClosePageError`, `_ClosePageConfirmUnhandled`).
    pub(super) fn relation_close_errors_served(&self, st: &St, error: CloseError) -> Result<bool, Signal> {
        match Self::served_mode(st) {
            None => Ok(false),
            Some((_, None)) => Ok(true),
            Some((_, Some((cell, mode)))) => Ok(!st.borrow().relation_vetoed && cell.serves_close_error(mode, error)),
        }
    }

    /// Whether `st` is a lookup page with a row of the table of cells from a List or OpenView whose open ran the cells' way, so a
    /// handler mode, an error or a close the row does not have is refused (a Card, and a row whose page opens as the earlier path
    /// does, `Cell::main_open`, keep the earlier path).
    pub(super) fn open_is_the_cells(st: &St) -> bool {
        let s = st.borrow();
        matches!(s.relation_origin, Some(RelationOrigin::List | RelationOrigin::ListView))
            && s.relation_cell.is_some_and(|c| !c.main_open)
    }

    /// Whether the first ask of the lookup (LookupOK, the store at Cancel) already ran the cells' way, so an error or a veto the
    /// row lacks is refused: `open_is_the_cells`, and a lookup from a new row (`Cell::draft`) in a handler mode of its row, whose
    /// page opens as the earlier path does (`Cell::main_open`) but whose first ask is not the earlier path's.
    pub(super) fn first_ask_is_the_cells(st: &St) -> bool {
        Self::open_is_the_cells(st)
            || (st.borrow().relation_cell.is_some_and(|c| c.draft) && Self::pinned_origin(st).is_some())
    }

    /// A `TestPage.Close()` in the handler of the relation's list page, from a List opened with OpenEdit, that the page's
    /// OnQueryClosePage refused: the lookup comes back without an error, asked once, and writes nothing (corpus-pr2059:"CEM Lookup Tests"
    /// `ListField_Lookup_HandlerClose_VetoAlways`, `_VetoOnce` `value= | Q-codes LookupOK;`). The page counts as
    /// closed with the action None. `None`: another page (the caller raises as before).
    pub(super) fn relation_vetoed_test_close(&mut self, st: &St) -> Option<Value> {
        if Self::pinned_origin(st) != Some(RelationOrigin::List) {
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
    /// - A lookup from a new row of a List with a cell of its own (`Cell::draft`) assigns the value to the draft row and stores no
    ///   row (corpus PR 2059, CemLookupTests.al ListFieldNewRow_Lookup_HandlerOkFirstRow_NoError `value=C1 ... (1 rows)`); that
    ///   write and the store at Cancel are `relation_lookup_draft.rs`.
    pub(super) fn relation_pick_written(&self, related: &St, outcome: &Value) -> Result<Option<bool>, Signal> {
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
                RelationOrigin::DocumentListPart | RelationOrigin::List | RelationOrigin::ListView => {
                    how == RelationClose::Ok
                }
            };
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

    /// Whether `picked` is the value `held` the control holds, for a lookup from a List with a row of the cells.
    pub(super) fn relation_pick_is_held(related: &St, held: &Value, picked: &Value) -> bool {
        let from_list = matches!(
            related.borrow().relation_origin,
            Some(RelationOrigin::List | RelationOrigin::ListView)
        ) && related.borrow().relation_cell.is_some();
        from_list && Self::same_values(std::slice::from_ref(held), std::slice::from_ref(picked))
    }

    /// Whether the lookup writes the row of the relation's list page `st` although the handler raised an error after OK: the
    /// row of the cells says so for the handler's mode (`Cell::writes_before_error`).
    pub(super) fn relation_writes_before_error(st: &St) -> bool {
        st.borrow().relation_close == Some(RelationClose::Ok)
            && matches!(Self::served_mode(st), Some((_, Some((cell, mode)))) if has(cell.writes_before_error, mode))
    }

    /// Whether `e` came out of the close of the relation's list page `related` (OnClosePage, or the message of OnQueryClosePage
    /// nobody handled), not out of the handler.
    pub(super) fn relation_error_is_from_close(related: &St, e: &Signal) -> bool {
        matches!(e, Signal::Error(x)
            if (x.code == "TestWrapped" && x.message.starts_with(CLOSING_ERRORS))
                || (x.code == "MissingUIHandler" && related.borrow().close.error()))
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
        let close_error = Self::relation_error_is_from_close(related, &e);
        // The error of a read after GoToKey that the handler did not catch ends the lookup as it is, not wrapped
        // (corpus-pr2114:"CEM Lookup Matrix Read Tests" `*GoToC2ReadDescriptionUncaught_Ok_Error`, `*GoToC1ReadCodeUncaught_Ok_Error`: `TestFieldNotFound`).
        if matches!(&e, Signal::Error(x) if x.code == "TestFieldNotFound")
            && related.borrow().relation_read_raised
            && Self::first_ask_is_the_cells(related)
        {
            let measured =
                matches!(Self::served_mode(related), Some((_, Some((cell, mode)))) if has(cell.read_error, mode));
            return if measured {
                Err(e)
            } else {
                unsupported(
                    "an error of a TableRelation lookup from a List in a handler mode or of a kind no cell has (not measured)",
                )
            };
        }
        let served = if close_error {
            // The message of an OnQueryClosePage error nobody handled, or the wrapped error of OnClosePage.
            let kind = if matches!(&e, Signal::Error(x) if x.code == "MissingUIHandler") {
                CloseError::Query
            } else {
                CloseError::ClosePage
            };
            self.relation_close_errors_served(related, kind)?
        } else {
            self.relation_errors_served(related)?
        };
        // An error that the row does not have: an AL error of the handler or out of the close, and for a page that opens the cells'
        // way (OnOpenPage once, deferred reads) every error, its open being no longer the earlier path's.
        let refusable = match &e {
            Signal::Error(x) => {
                close_error
                    || x.code == "Dialog"
                    || related.borrow().relation_cell.is_some_and(|c| !c.opens_as_earlier())
            }
            _ => false,
        };
        if !served && refusable && Self::first_ask_is_the_cells(related) {
            return unsupported(
                "an error of a TableRelation lookup from a List in a handler mode or of a kind no cell has (not measured)",
            );
        }
        let (true, Signal::Error(mut e)) = (served, e.clone()) else {
            return Err(e);
        };
        // The page's own miss of a GoToKey (corpus-pr2114:"CEM Lookup Bare More Tests"
        // `ListFieldGetRecord_Lookup_HandlerGoToKeyMissing_Error` `TestRowNotFound`) comes out as it is.
        if e.code == "TestRowNotFound" {
            return Err(Signal::Error(e));
        }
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

    /// An error of OnQueryClosePage that a MessageHandler took, out of a close from a List or OpenView whose row has no such error:
    /// refused (an unhandled one is `relation_lookup_error`).
    pub(super) fn refuse_relation_query_error(&self, st: &St) -> Result<(), Signal> {
        if Self::first_ask_is_the_cells(st) && !self.relation_close_errors_served(st, CloseError::Query)? {
            return unsupported(CLOSE_ERROR_NOT_MEASURED);
        }
        Ok(())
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
        let kind = if e.code == "MissingUIHandler" {
            CloseError::Confirm
        } else {
            CloseError::ClosePage
        };
        match self.relation_close_errors_served(st, kind) {
            Ok(true) => {}
            Ok(false) if Self::first_ask_is_the_cells(st) => {
                return unsupported::<bool>(CLOSE_ERROR_NOT_MEASURED).err();
            }
            Ok(false) => return None,
            Err(refused) => return Some(refused),
        }
        if !matches!(e.code.as_str(), "Dialog" | "MissingUIHandler") {
            return None;
        }
        self.mark_closed(st);
        Some(closing_error(&e.message))
    }
}
