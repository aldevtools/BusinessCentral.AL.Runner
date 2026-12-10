//! The one table of the combinations a TableRelation lookup from a List (or from a Card with a lookup page that has code)
//! serves with the paths of assumption relation-lookup-close-list: each row is a measured (lookup page shape, origin, related
//! rows, start of the lookup) with the handler modes, vetoes and errors its cells of corpus PR 2059 at c8978ca9 show. A
//! combination is served only when its row says so, by equality; every other combination takes the path the runner had before
//! (`cell_for` at the open, `Cell::serves*` at the close, the veto and the errors).
//! Owner of: the row data and its readers. The page shape facts are `relation_lookup_page.rs` (`relation_page_shape`), the
//! close and its write-back `relation_lookup_close.rs`.
//!
//! Handler modes (`mode_of`, from the calls the lookup page saw): the handler returns (`R`), invokes OK or Cancel, or calls
//! Close(), or calls GoToKey first, to the first or the second row of the page's window, and then returns, invokes OK or calls
//! Close(). A handler that raises an error is a column of the row (`handler_error`, `then_error`).
//! Cells: CemLookupTests.al = LT, CemLookupPageCodeTests.al = PT, CemLookupPageTriggerTests.al = TT, each at corpus PR 2059
//! c8978ca9.

use super::pinned_shape::TestCall;
use super::relation_lookup_page::LookupStart;
use al_builtins::page_op::PageMethod;

/// A set of handler modes, one bit per mode.
pub(crate) type Modes = u16;
const R: Modes = 1;
const OK: Modes = 2;
const CANCEL: Modes = 4;
const CLOSE: Modes = 8;
const GR0: Modes = 16;
const GR1: Modes = 32;
const GO0: Modes = 64;
const GO1: Modes = 128;
const GC0: Modes = 256;
const GC1: Modes = 512;
const NONE: Modes = 0;
/// The four modes without GoToKey.
const BASIC: Modes = R | OK | CANCEL | CLOSE;
/// GoToKey to the second row, then return, OK or Close().
const GOTO_SECOND: Modes = GR1 | GO1 | GC1;
/// GoToKey to the first row, then return, OK or Close().
const GOTO_FIRST: Modes = GR0 | GO0 | GC0;

/// The lookup page shapes whose code the cells measure (fixtures: CemLookupTests.al "CEM Codes", CemLookupPageCodeFixtures.al).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum CodePage {
    /// OnQueryClosePage and OnClosePage only ("CEM Codes").
    Plain,
    /// No trigger at all (a page like Base App's Customer Lookup, issue 10499): the reporter's repro measures it, no corpus cell (row `Bare`).
    Bare,
    /// An action and OnOpenPage ("CEM Codes A").
    A,
    /// A page extension with OnOpenPage and OnClosePage ("CEM Codes B").
    B,
    /// An event subscriber with OnOpenPageEvent and OnClosePageEvent ("CEM Codes C").
    C,
    /// OnAfterGetRecord and OnAfterGetCurrRecord on the page ("CEM Codes D").
    D,
    /// OnOpenPage with a filter in group 2 ("CEM Codes E").
    E,
    /// OnOpenPage with FindLast ("CEM Codes F").
    F,
    /// The two row triggers in a page extension ("CEM Codes G").
    G,
    /// The two row triggers as event subscribers ("CEM Codes H").
    H,
    /// Two page extensions of one app ("CEM Codes I").
    I,
    /// "CEM Codes A" with CardPageID ("CEM Codes K").
    K,
}

/// Where the looked-up control sits, for a row of the table.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum CellOrigin {
    /// A field of a List the test opened with OpenEdit.
    List,
    /// A field of a List the test opened with OpenView.
    View,
    /// A field of a Card the test opened.
    Card,
}

/// One measured combination.
#[derive(Debug)]
pub(crate) struct Cell {
    pub(super) page: CodePage,
    pub(super) origin: CellOrigin,
    /// The rows of the related table.
    pub(super) rows: usize,
    pub(super) start: LookupStart,
    /// The handler modes served.
    pub(super) modes: Modes,
    /// The modes with an OnQueryClosePage that refuses the close (always, or once).
    pub(super) veto: Modes,
    /// The modes (OK, Cancel, Close()) after which the handler raises an error.
    pub(super) then_error: Modes,
    /// The modes with an AL error out of OnQueryClosePage, OnClosePage, an extension's or a subscriber's OnClosePage.
    pub(super) close_error: Modes,
    /// The modes with a Confirm in OnClosePage that no handler took.
    pub(super) confirm_error: Modes,
    /// The handler raises an error before it asks for any close.
    pub(super) handler_error: bool,
}

const fn cell(page: CodePage, origin: CellOrigin, rows: usize, start: LookupStart, modes: Modes) -> Cell {
    Cell {
        page,
        origin,
        rows,
        start,
        modes,
        veto: NONE,
        then_error: NONE,
        close_error: NONE,
        confirm_error: NONE,
        handler_error: false,
    }
}

const BLANK: LookupStart = LookupStart::Blank;
const MIDDLE_OF_3: LookupStart = LookupStart::HeldRow { index: 1, of: 3 };
const NO_ROW_OF_3: LookupStart = LookupStart::HeldNoRow { of: 3 };
const SECOND_OF_2: LookupStart = LookupStart::HeldRow { index: 1, of: 2 };

use CellOrigin::{Card, List, View};
use CodePage::{A, B, Bare, C, D, E, F, G, H, I, K, Plain};

/// The table. Rows not listed keep the path the runner had.
const CELLS: &[Cell] = &[
    // LT ListField_Lookup_Handler{Returns,OkFirstRow,Cancel,Close,PicksC2Ok,PicksC2Returns,PicksC2Close}_NoError, `_Error_NoError`,
    // `_Veto{Always,Once}` (Returns, OkFirstRow, Cancel, Close), `_{Ok,Cancel,Close}ThenError`, `_QueryCloseError` and
    // `_ClosePageError` (every mode), `_ClosePageConfirmUnhandled` (Returns, OkFirstRow, Close, PicksC2Ok).
    Cell {
        veto: BASIC,
        then_error: OK | CANCEL | CLOSE,
        close_error: BASIC | GOTO_SECOND,
        confirm_error: R | OK | CLOSE | GO1,
        handler_error: true,
        ..cell(Plain, List, 2, BLANK, BASIC | GOTO_SECOND)
    },
    // LT ListFieldHolds_Lookup_Handler{Returns,OkFirstRow,Cancel,Close,PicksC2*,PicksC1*}_NoError (C2 of three).
    cell(Plain, List, 3, MIDDLE_OF_3, BASIC | GOTO_SECOND | GOTO_FIRST),
    // LT ListFieldHoldsNoRow_Lookup_Handler{OkFirstRow,Returns}_NoError (C9).
    cell(Plain, List, 3, NO_ROW_OF_3, R | OK),
    // LT ListFieldOpenView_Lookup_Handler{Returns,OkFirstRow,Cancel,Close,PicksC2Ok}, `_Error`, `_{Ok,Cancel,Close}ThenError`,
    // `_HandlerReturns_Veto{Always,Once}`.
    Cell {
        veto: R,
        then_error: OK | CANCEL | CLOSE,
        handler_error: true,
        ..cell(Plain, View, 2, BLANK, BASIC | GO1)
    },
    // LT ListFieldOpenViewHolds_Lookup_Handler{Returns,OkFirstRow,Cancel,Close}.
    cell(Plain, View, 3, MIDDLE_OF_3, BASIC),
    // PT ListFieldActionOnOpen_Lookup_Handler{Returns,OkFirstRow,Cancel,Close,PicksC2Ok}_NoError (two rows), `_Veto*` (Returns,
    // OkFirstRow), `_{Ok,Cancel,Close}ThenError`, `_QueryCloseError`, `_ClosePageError` (Returns, OkFirstRow).
    Cell {
        veto: R | OK,
        then_error: OK | CANCEL | CLOSE,
        close_error: R | OK,
        ..cell(A, List, 2, BLANK, BASIC | GO1)
    },
    // PT ListFieldActionOnOpenHolds_Lookup_Handler{Returns,OkFirstRow,Cancel,Close,PicksA1Ok}_NoError (A2 of two).
    cell(A, List, 2, SECOND_OF_2, BASIC | GO0),
    // PT ListFieldPageExt_Lookup_Handler{Returns,OkFirstRow,Cancel,Close,PicksC2Ok}_NoError, `_ExtClosePageError`, `_ClosePageError`.
    Cell {
        close_error: R | OK,
        ..cell(B, List, 2, BLANK, BASIC | GO1)
    },
    // PT ListFieldSubscriber_Lookup_Handler{Returns,OkFirstRow,Cancel,Close,PicksC2Ok}_NoError, `_SubscriberClosePageError`,
    // `_ClosePageError`.
    Cell {
        close_error: R | OK,
        ..cell(C, List, 2, BLANK, BASIC | GO1)
    },
    // TT ListFieldGetRecord_Lookup_Handler{Returns,OkFirstRow,Cancel,Close,PicksSecond*,PicksFirstOk,PicksFirstReturns}_NoError.
    cell(D, List, 3, BLANK, BASIC | GOTO_SECOND | GR0 | GO0),
    // TT ListFieldGetRecord_Lookup_HoldsMiddleHandler{Returns,OkFirstRow,PicksSecondReturns,PicksFirstReturns,PicksFirstOk}_NoError.
    cell(D, List, 3, MIDDLE_OF_3, R | OK | GR1 | GR0 | GO0),
    // TT ListFieldGetRecord_Lookup_HoldsNoRowHandler{Returns,OkFirstRow,PicksSecondReturns}_NoError.
    cell(D, List, 3, NO_ROW_OF_3, R | OK | GR1),
    // TT ListFieldOpenPageFilter_* and ListFieldOpenPageFindLast_*: Returns, OkFirstRow, PicksSecondOk.
    // The filter leaves two rows in the window: the second row of the table is its position 0.
    cell(E, List, 3, BLANK, R | OK | GO0),
    cell(F, List, 3, BLANK, R | OK | GO1),
    // TT ListFieldExtGetRecord_* and ListFieldSubscriberGetRecord_*: Returns, OkFirstRow, PicksSecondOk.
    cell(G, List, 3, BLANK, R | OK | GO1),
    cell(H, List, 3, BLANK, R | OK | GO1),
    // TT ListFieldTwoExtensions_*: Returns, OkFirstRow.
    cell(I, List, 3, BLANK, R | OK),
    // TT ListFieldCardPageId_*: Returns, OkFirstRow, Close, PicksSecondOk.
    cell(K, List, 3, BLANK, R | OK | CLOSE | GO1),
    // No cell: a page without a trigger (issue 10499, Base App's Customer Lookup). The modes where the earlier path answers as the
    // plain page's cells do (return, OK, Cancel) are served for two or three related rows; Close() and GoToKey then Close() (the
    // earlier path refuses them) wait for the probe. Assumption, probe wanted.
    cell(Bare, List, 2, BLANK, R | OK | CANCEL),
    cell(Bare, List, 3, BLANK, R | OK | CANCEL),
    // TT CardFieldActionOnOpen_Lookup_Handler{Returns,OkFirstRow,Cancel}_NoError.
    cell(A, Card, 3, BLANK, R | OK | CANCEL),
    // TT CardFieldGetRecord_Lookup_Handler{Returns,OkFirstRow,Cancel,Close}_NoError and the HoldsMiddle ones (Returns, OkFirstRow,
    // Cancel).
    cell(D, Card, 3, BLANK, BASIC),
    cell(D, Card, 3, MIDDLE_OF_3, R | OK | CANCEL),
];

/// The row of the table for a lookup page of shape `page`, from `origin`, over `rows` related rows, started as `start`.
pub(super) fn cell_for(page: CodePage, origin: CellOrigin, rows: usize, start: LookupStart) -> Option<&'static Cell> {
    CELLS
        .iter()
        .find(|c| c.page == page && c.origin == origin && c.rows == rows && c.start == start)
}

/// The mode of the handler's calls `calls` on the lookup page, when `goto` is the window position of the row GoToKey moved to.
/// `None` for every sequence no cell makes (GoToKey with Cancel, calls after Close(), a third row).
pub(super) fn mode_of(calls: &[TestCall], goto: Option<usize>) -> Option<Modes> {
    use PageMethod::{Cancel, Close, GoToKey, Invoke, OK as Ok};
    use TestCall::{Other, Page};
    let (row, rest) = match calls {
        [Page(GoToKey), rest @ ..] => (Some(goto.filter(|i| *i < 2)?), rest),
        all => (None, all),
    };
    let by_row = |plain: Modes, first: Modes, second: Modes| match row {
        None => plain,
        Some(0) => first,
        _ => second,
    };
    match rest {
        [] => Some(by_row(R, GR0, GR1)),
        // The action of the page without Invoke is a handler that returns.
        [Page(Ok)] | [Page(Cancel)] => Some(by_row(R, GR0, GR1)),
        [Page(Ok), Other(Invoke)] => Some(by_row(OK, GO0, GO1)),
        [Page(Close)] => Some(by_row(CLOSE, GC0, GC1)),
        [Page(Cancel), Other(Invoke)] if row.is_none() => Some(CANCEL),
        _ => None,
    }
}

/// Whether mode `mode` (one bit) is in `set`.
pub(super) fn has(set: Modes, mode: Modes) -> bool {
    set & mode != 0
}

impl Cell {
    /// An error the handler raises before it asks for a close (`asked_close` false: the handler made no call before it), or
    /// after OK, Cancel or Close(), is measured for `mode`.
    pub(super) fn serves_handler_error(&self, mode: Modes, asked_close: bool) -> bool {
        if asked_close {
            has(self.then_error, mode)
        } else {
            self.handler_error && mode == R
        }
    }

    /// An error out of the close is measured for `mode` (`confirm`: the Confirm of OnClosePage that no handler took).
    pub(super) fn serves_close_error(&self, mode: Modes, confirm: bool) -> bool {
        has(if confirm { self.confirm_error } else { self.close_error }, mode)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use TestCall::{Other, Page};

    /// The action of the page without `Invoke` is a handler that returns; with it, the OK or Cancel mode.
    #[test]
    fn an_action_without_invoke_is_a_return() {
        use PageMethod::{Cancel, GoToKey, Invoke, OK as Ok};
        assert_eq!(mode_of(&[Page(Ok)], None), Some(R));
        assert_eq!(mode_of(&[Page(Cancel)], None), Some(R));
        assert_eq!(mode_of(&[Page(Ok), Other(Invoke)], None), Some(OK));
        assert_eq!(mode_of(&[Page(Cancel), Other(Invoke)], None), Some(CANCEL));
        assert_eq!(mode_of(&[Page(GoToKey), Page(Ok)], Some(1)), Some(GR1));
        assert_eq!(mode_of(&[Page(GoToKey), Page(Ok), Other(Invoke)], Some(1)), Some(GO1));
        assert_eq!(mode_of(&[Page(GoToKey), Page(Cancel), Other(Invoke)], Some(1)), None);
    }
}
