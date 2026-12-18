//! The one table of the combinations a TableRelation lookup from a List (or from a Card with a lookup page that has code)
//! serves with the paths of assumption relation-lookup-close-list: each row is a measured (lookup page shape, origin, related
//! rows, start of the lookup) with the handler modes, vetoes and errors its cells of corpus PR 2059 at c8978ca9 and of corpus
//! PR 2114 at a6555b4a57 show. A combination is served only when its row says so, by equality; every other combination takes the
//! path the runner had before (`cell_for` at the open, `Cell::serves*` at the close, the veto and the errors).
//! Owner of: the row data and its readers. The page shape facts are `relation_lookup_page.rs` (`relation_page_shape`), the
//! close and its write-back `relation_lookup_close.rs`.
//!
//! Handler modes (`mode_of`, from the calls the lookup page saw): the handler returns (`R`), invokes OK or Cancel, or calls
//! Close(), or calls GoToKey first, to the first or the second row of the page's window, and then returns, invokes OK or calls
//! Close(). A handler that raises an error is a column of the row (`handler_error`, `then_error`).
//! Cells: CemLookupTests.al = LT, CemLookupPageCodeTests.al = PT, CemLookupPageTriggerTests.al = TT, each at corpus PR 2059
//! c8978ca9; CemLookupBarePageTests.al = BT, BM and BD (codeunit 99737 "CEM Lookup Bare Draft Tests") at corpus PR 2114 (a6555b4a57); MG, ME and MC = CemLookupMatrixGotoTests.al, CemLookupMatrixErrorTests.al and CemLookupMatrixChangeTests.al (codeunits 99747, 99748, 99749), NR = CemLookupMatrixNewRowTests.al (codeunit 99754), MR = CemLookupMatrixReadTests.al (codeunit 99757), RM = CemLookupMatrixReadMatrixTests.al (codeunit 99758, corpus PR 2114 at fb94c0a18).

use super::pinned_shape::TestCall;
use super::relation_lookup_draft::OriginInsert;
use super::relation_lookup_page::LookupStart;
use al_builtins::page_op::PageMethod;

/// A set of handler modes, one bit per mode.
pub(crate) type Modes = u32;
const R: Modes = 1;
const OK: Modes = 2;
const CANCEL: Modes = 4;
const CLOSE: Modes = 8;
const GR0: Modes = 16;
const GR1: Modes = 32;
const GO0: Modes = 64;
pub(super) const GO1: Modes = 128;
const GC0: Modes = 256;
const GC1: Modes = 512;
/// GoToKey to a key outside the page window (the page raises its own TestRowNotFound).
pub(super) const MISS: Modes = 1024;
/// GoToKey to the first or the second row, then Cancel invoked (corpus-pr2114:"CEM Lookup Matrix Goto Tests" `*_GoTo{First,Second}Cancel`).
const GX0: Modes = 2048;
const GX1: Modes = 4096;
/// Two GoToKey calls to the first or to the second row, no read, then the handler returns (or raises, or OnQueryClosePage refuses):
/// corpus-pr2114:"CEM Lookup Read Matrix Tests" `ListField_Lookup_Rows2HandlerGoToC{1,2}Twice_{Error,Returns_Veto}_NoError`.
const TW0: Modes = 8192;
const TW1: Modes = 16384;
/// Two GoToKey calls (any pair of C1, C2 and a missing key) then a return (`PR`), OK (`PO`); two calls to one row then Close()
/// (`PC`) or Cancel invoked (`PX`): corpus-pr2114:"CEM Lookup Read Matrix Tests" `ListField_Lookup_Rows2HandlerGoTo*ThenGoTo*_{Ok,Returns}_NoError`,
/// `*GoToC{1,2}Twice_{Ok,Close,Cancel}_NoError`. Only the normal completion is measured: none of them is in an error, veto or
/// write-before-error set, whatever a single GoToKey does there.
pub(super) const PR: Modes = 32768;
pub(super) const PO: Modes = 65536;
const PC: Modes = 131072;
const PX: Modes = 262144;
const NONE: Modes = 0;
/// The four modes without GoToKey.
const BASIC: Modes = R | OK | CANCEL | CLOSE;
/// GoToKey to the second row, then return, OK or Close().
const GOTO_SECOND: Modes = GR1 | GO1 | GC1;
/// GoToKey to the first row, then return, OK or Close().
const GOTO_FIRST: Modes = GR0 | GO0 | GC0;
/// Every GoToKey to a row of a three-row page, then return, OK, Cancel or Close().
const ALL_GOTO: Modes = GOTO_FIRST | GOTO_SECOND | GX0 | GX1;

/// The lookup page shapes whose code the cells measure (fixtures: CemLookupTests.al "CEM Codes", CemLookupPageCodeFixtures.al).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum CodePage {
    /// OnQueryClosePage and OnClosePage only ("CEM Codes").
    Plain,
    /// No trigger, action or variable, with a CardPageID ("CEM Codes N": a page like Base App's Customer Lookup, issue 10499).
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
    /// A field of a List the test opened with OpenNew, on the new row it opens on (corpus-pr2114:"CEM Lookup Bare Draft Tests"
    /// `ListFieldBareNewRowOpenNew_*`).
    NewList,
}

/// What a GoToKey does on a lookup page of a List after the handler changed, inserted or deleted a related row.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum GotoAfterChange {
    /// The earlier GoToKey, which reads the table (the plain page: its open is the earlier path's).
    Earlier,
    /// The move goes to the row the window kept at the open (corpus-pr2114:"CEM Lookup Bare More Tests"
    /// `ListField_Lookup_HandlerPicksC2Ok_Row*`, `ListFieldHolds_Lookup_HandlerPicksC2Ok_Row*`; "CEM Lookup Bare Draft Tests"
    /// `ListField_Lookup_Rows2HandlerPicksC2Ok_Row*`, `ListFieldOpenView_Lookup_Rows{2,3}HandlerPicksC2Ok_Row*`: the same over two
    /// and three rows, from OpenEdit and OpenView; a deleted row that was not held fails the validation of the field).
    Snapshot,
    /// As `Snapshot`, measured for a GoToKey and then OK only (page D, corpus-pr2114:"CEM Lookup Matrix Change Tests"
    /// `ListFieldMxD_Lookup_D{First,Second}{Modifies,Deletes}{Before,After}GoTo{First,Second}Ok`): after a related row changed, a
    /// close in another mode, or after a change of the third row or an insert, refuses (`Cell::refuses_changed_table`,
    /// `relation_changes_first_two_only`).
    SnapshotOk,
    /// No cell measures it: the move refuses when the table is no longer the window.
    Refuse,
}

/// The most related rows a cell has; a table with more has no row (`relation_origin` reads one more to see it).
pub(super) const MAX_ROWS: usize = 4;

/// One measured combination.
#[derive(Debug)]
pub(crate) struct Cell {
    pub(super) page: CodePage,
    pub(super) origin: CellOrigin,
    /// The rows of the related table.
    pub(super) rows: usize,
    pub(super) start: LookupStart,
    /// The control sits on the new row of the List (`TestPage.New()`, the key typed, the row not stored): the confirmed value goes
    /// into that draft row and the page stores the row later (`relation_lookup_draft.rs`).
    pub(super) draft: bool,
    /// The handler modes served.
    pub(super) modes: Modes,
    /// The modes with an OnQueryClosePage that refuses the close (always, or once).
    pub(super) veto: Modes,
    /// The modes (OK, Cancel, Close()) after which the handler raises an error.
    pub(super) then_error: Modes,
    /// The modes with an AL error out of OnQueryClosePage (shown as a message).
    pub(super) query_error: Modes,
    /// The modes with an AL error out of OnClosePage, an extension's or a subscriber's OnClosePage.
    pub(super) close_error: Modes,
    /// The modes with a Confirm in OnClosePage that no handler took.
    pub(super) confirm_error: Modes,
    /// The modes in which the handler raises an error before it asks for any close (no call, or a GoToKey to a missing key).
    pub(super) handler_error: Modes,
    /// For a cell with `draft`: the OnInsertRecord bodies of the origin List the cell measured (`relation_draft_origin_code_is`).
    pub(super) insert: &'static [OriginInsert],
    /// What a GoToKey does after the handler changed a related row.
    pub(super) goto: GotoAfterChange,
    /// The modes in which an error of the handler after OK leaves the row in the field (BT `*HandlerOkThenError_Error` `fieldAfter`;
    /// the plain page after GoToKey C2 and OK: corpus-pr2114:"CEM Lookup Matrix Read Tests" `*GoToC2OkThenError_Error` `fieldAfter` C2).
    pub(super) writes_before_error: Modes,
    /// The modes in which the handler ends with the error of a read after GoToKey (`TestFieldNotFound`, `relation_lookup_error`).
    pub(super) read_error: Modes,
    /// The page opens as the earlier path opens it (no OnOpenPage, no row trigger): a handler mode the row does not have keeps the
    /// earlier path, which answers the whole lookup; a page that opens the cells' way refuses at the close. Where the first ask is
    /// not the earlier path's either (a new row, `draft`), an error or a veto the row lacks in a mode of the row refuses
    /// (`first_ask_is_the_cells`).
    pub(super) main_open: bool,
}

const fn cell(page: CodePage, origin: CellOrigin, rows: usize, start: LookupStart, modes: Modes) -> Cell {
    Cell {
        page,
        origin,
        rows,
        start,
        draft: false,
        modes,
        veto: NONE,
        then_error: NONE,
        query_error: NONE,
        close_error: NONE,
        confirm_error: NONE,
        handler_error: NONE,
        insert: &[],
        goto: if matches!(page, CodePage::Plain) {
            GotoAfterChange::Earlier
        } else {
            GotoAfterChange::Refuse
        },
        writes_before_error: NONE,
        read_error: NONE,
        main_open: matches!(page, CodePage::Bare),
    }
}

/// A page of the matrix of corpus-pr2114:"CEM Lookup Matrix Error Tests" (pages A to K from a List opened with OpenEdit, the field
/// blank): the handler's error before any call, after OK, Cancel or Close(); OnQueryClosePage and OnClosePage errors and the
/// unhandled Confirm when the handler returns or invokes OK; the row an error after OK leaves in the field.
const fn matrix(page: CodePage, rows: usize, modes: Modes, handler_error: Modes) -> Cell {
    Cell {
        then_error: THEN_ERROR,
        query_error: R | OK,
        close_error: R | OK,
        confirm_error: R | OK,
        handler_error,
        writes_before_error: ANY_OK,
        ..cell(page, CellOrigin::List, rows, LookupStart::Blank, modes)
    }
}

const BLANK: LookupStart = LookupStart::Blank;
const MIDDLE_OF_3: LookupStart = LookupStart::HeldRow { index: 1, of: 3 };
const NO_ROW_OF_3: LookupStart = LookupStart::HeldNoRow { of: 3 };
const SECOND_OF_2: LookupStart = LookupStart::HeldRow { index: 1, of: 2 };
/// The modes of the cells of a page with no trigger: the platform's reports do not depend on the related rows.
const BARE: Modes = BASIC;
/// The errors the handler raises after OK, Cancel or Close().
const THEN_ERROR: Modes = OK | CANCEL | CLOSE;
/// The modes in which the handler invoked OK, with or without a GoToKey first.
const ANY_OK: Modes = OK | GO0 | GO1;

use CellOrigin::{Card, List, NewList, View};
use CodePage::{A, B, Bare, C, D, E, F, G, H, I, K, Plain};

/// The table. Rows not listed keep the path the runner had. Cells of corpus PR 2059 (c8978ca9): LT = CemLookupTests.al, PT =
/// CemLookupPageCodeTests.al, TT = CemLookupPageTriggerTests.al; of corpus PR 2114 (a6555b4a57): BT = CemLookupBarePageTests.al
/// codeunit 99735 "CEM Lookup Bare Tests", BM = codeunit 99736 "CEM Lookup Bare More Tests", BD = codeunit 99737 "CEM Lookup Bare
/// Draft Tests", NR = CemLookupMatrixNewRowTests.al codeunit 99754 "CEM Lookup Matrix NewRow Tests".
const CELLS: &[Cell] = &[
    // LT ListField_Lookup_Handler{Returns,OkFirstRow,Cancel,Close,PicksC2Ok,PicksC2Returns,PicksC2Close}_NoError, `_Error_NoError`,
    // `_Veto{Always,Once}` (Returns, OkFirstRow, Cancel, Close), `_{Ok,Cancel,Close}ThenError`, `_QueryCloseError` and
    // `_ClosePageError` (every mode), `_ClosePageConfirmUnhandled` (Returns, OkFirstRow, Close, PicksC2Ok).
    // BD ListField_Lookup_Rows2HandlerPicksC2Ok_Row{Changed,Deleted,Inserted,FirstRowDeleted}: the handler changes the code table
    // before GoToKey and OK (`Snapshot`). A GoToKey then a return or Close() after such a change is not measured: it is served as
    // a chain (the GoToKey step is the changed one, the return and Close() read nothing from the table), named in the entry text.
    // MR (CemLookupMatrixReadTests.al, codeunit 99757) and RM (CemLookupMatrixReadMatrixTests.al, codeunit 99758, 2114 at fb94c0a18):
    // the reads (`reads_raise`), GoToKey to the first row and to the second row ended four ways, the pairs of GoToKey calls
    // (`repeats_goto`), the errors of the handler after GoToKey and OK, of OnQueryClosePage, OnClosePage and a Confirm after GoToKey and Cancel.
    Cell {
        veto: BASIC | TW0 | TW1,
        then_error: THEN_ERROR | GO1,
        query_error: BASIC | GOTO_SECOND | GX1,
        close_error: BASIC | GOTO_SECOND | GX1,
        confirm_error: R | OK | CLOSE | GO1 | GX1,
        handler_error: R | TW0 | TW1,
        read_error: GR0 | GR1,
        writes_before_error: GO1,
        goto: GotoAfterChange::Snapshot,
        ..cell(Plain, List, 2, BLANK, BASIC | ALL_GOTO | TW0 | TW1 | PR | PO | PC | PX)
    },
    // BM ListField_Lookup_HandlerPicksC2Ok_{RowChanged,RowDeleted,RowInserted,FirstRowDeleted}: three rows (C3 added), blank, the
    // handler changes the code table, then GoToKey C2 and OK. NR ListField_Lookup_Rows3HandlerPicksC2{Ok,Returns,Close}_NoError:
    // the same with the table unchanged, OK writes C2, a return, Cancel or Close() leaves the field blank.
    Cell {
        goto: GotoAfterChange::Snapshot,
        main_open: true,
        ..cell(Plain, List, 3, BLANK, BASIC | ALL_GOTO)
    },
    // LT ListFieldHolds_Lookup_Handler{Returns,OkFirstRow,Cancel,Close,PicksC2*,PicksC1*}_NoError (C2 of three); BM
    // ListFieldHolds_Lookup_HandlerPicksC2Ok_{RowChanged,RowDeleted,RowInserted,FirstRowDeleted}.
    Cell {
        goto: GotoAfterChange::Snapshot,
        ..cell(Plain, List, 3, MIDDLE_OF_3, BASIC | GOTO_SECOND | GOTO_FIRST)
    },
    // LT ListFieldHoldsNoRow_Lookup_Handler{OkFirstRow,Returns}_NoError (C9).
    cell(Plain, List, 3, NO_ROW_OF_3, R | OK),
    // LT ListFieldOpenView_Lookup_Handler{Returns,OkFirstRow,Cancel,Close,PicksC2Ok}, `_Error`, `_{Ok,Cancel,Close}ThenError`,
    // `_HandlerReturns_Veto{Always,Once}`; BD ListFieldOpenView_Lookup_Rows2HandlerPicksC2Ok_Row* (the table changed first).
    Cell {
        veto: R,
        then_error: THEN_ERROR,
        query_error: R | OK,
        handler_error: R,
        read_error: GR1,
        goto: GotoAfterChange::Snapshot,
        ..cell(Plain, View, 2, BLANK, BASIC | ALL_GOTO)
    },
    // BM ListFieldOpenView_Lookup_Handler{Returns,OkFirstRow}_{QueryCloseError (with and without a MessageHandler),
    // ClosePageError,ClosePageConfirmUnhandled}: three rows (C3 added), blank; BD ListFieldOpenView_Lookup_Rows3HandlerPicksC2Ok_Row*
    // (GoToKey to the second row and OK after the table changed); NR ListFieldOpenView_Lookup_Rows{2,3}HandlerPicksC2{Ok,Returns,
    // Close}_NoError (the table unchanged).
    Cell {
        then_error: GO1,
        query_error: R | OK | GO1,
        close_error: R | OK | GO1,
        confirm_error: R | OK | GO1,
        read_error: GR0 | GR1,
        writes_before_error: GO1,
        goto: GotoAfterChange::Snapshot,
        ..cell(Plain, View, 3, BLANK, BASIC | ALL_GOTO)
    },
    // LT ListFieldOpenViewHolds_Lookup_Handler{Returns,OkFirstRow,Cancel,Close}.
    cell(Plain, View, 3, MIDDLE_OF_3, BASIC),
    // PT ListFieldActionOnOpen_Lookup_Handler{Returns,OkFirstRow,Cancel,Close,PicksC2Ok}_NoError (two rows), `_Veto*` (Returns,
    // OkFirstRow), `_{Ok,Cancel,Close}ThenError`, `_QueryCloseError`, `_ClosePageError` (Returns, OkFirstRow); BM
    // ListFieldPageA_Lookup_HandlerError_Error.
    // Matrix (corpus-pr2114:"CEM Lookup Matrix Goto Tests" `ListFieldMxA_*`, "CEM Lookup Matrix Error Tests" `ListFieldMxA_*`): every
    // GoToKey with a return, OK, Cancel and Close(), the errors of the handler and of the close.
    Cell {
        veto: R | OK,
        ..matrix(A, 2, BASIC | ALL_GOTO, R)
    },
    // PT ListFieldActionOnOpenHolds_Lookup_Handler{Returns,OkFirstRow,Cancel,Close,PicksA1Ok}_NoError (A2 of two).
    cell(A, List, 2, SECOND_OF_2, BASIC | GO0),
    // PT ListFieldPageExt_Lookup_Handler{Returns,OkFirstRow,Cancel,Close,PicksC2Ok}_NoError, `_ExtClosePageError`, `_ClosePageError`;
    // BM ListFieldPageB_Lookup_HandlerError_Error.
    matrix(B, 2, BASIC | ALL_GOTO, R),
    // PT ListFieldSubscriber_Lookup_Handler{Returns,OkFirstRow,Cancel,Close,PicksC2Ok}_NoError, `_SubscriberClosePageError`,
    // `_ClosePageError`; BM ListFieldPageC_Lookup_HandlerError_Error.
    matrix(C, 2, BASIC | ALL_GOTO, R),
    // TT ListFieldGetRecord_Lookup_Handler{Returns,OkFirstRow,Cancel,Close,PicksSecond*,PicksFirstOk,PicksFirstReturns}_NoError;
    // BM ListFieldGetRecord_Lookup_Handler{Returns,OkFirstRow}_QueryCloseError, `_HandlerGoToKeyMissing{,Ok}_Error`.
    // Matrix: the same, and the handler changing the code table before or after the GoToKey (corpus-pr2114:"CEM Lookup Matrix Change Tests"
    // `ListFieldMxD_Lookup_D{First,Second}{Modifies,Deletes}{Before,After}GoTo{First,Second}Ok`: the move and the pick
    // are the row the window kept, a deleted picked row fails the validation of the field).
    Cell {
        goto: GotoAfterChange::SnapshotOk,
        ..matrix(D, 3, BASIC | ALL_GOTO | MISS, R | MISS)
    },
    // TT ListFieldGetRecord_Lookup_HoldsMiddleHandler{Returns,OkFirstRow,PicksSecondReturns,PicksFirstReturns,PicksFirstOk}_NoError;
    // BT ListFieldGetRecord_Lookup_HoldsMiddleHandler{Cancel,Close,PicksSecondOk,PicksSecondClose}_NoError.
    cell(D, List, 3, MIDDLE_OF_3, BASIC | GR1 | GO1 | GC1 | GR0 | GO0),
    // TT ListFieldGetRecord_Lookup_HoldsNoRowHandler{Returns,OkFirstRow,PicksSecondReturns}_NoError.
    cell(D, List, 3, NO_ROW_OF_3, R | OK | GR1),
    // TT ListFieldOpenPageFilter_* and ListFieldOpenPageFindLast_*: Returns, OkFirstRow, PicksSecondOk; BM
    // ListFieldPage{E,F}_Lookup_Handler{Cancel,Close,Error}. The filter leaves two rows in the window: the second row of the
    // table is its position 0.
    // Matrix: GoToKey to the first row of the table, filtered out of the window, is the page's own TestRowNotFound in every mode
    // (`ListFieldMxE_Lookup_GoToFirst*`); E2 is the window's position 0.
    matrix(E, 3, BASIC | GR0 | GO0 | GC0 | GX0 | MISS, R | MISS),
    matrix(F, 3, BASIC | ALL_GOTO, R),
    // TT ListFieldExtGetRecord_* and ListFieldSubscriberGetRecord_*: Returns, OkFirstRow, PicksSecondOk.
    matrix(G, 3, BASIC | ALL_GOTO, R),
    matrix(H, 3, BASIC | ALL_GOTO, R),
    // TT ListFieldTwoExtensions_*: Returns, OkFirstRow; BM ListFieldPageI_Lookup_Handler{Cancel,Close,Error}.
    matrix(I, 3, BASIC | ALL_GOTO, R),
    // TT ListFieldCardPageId_*: Returns, OkFirstRow, Close, PicksSecondOk; BM ListFieldPageK_Lookup_Handler{Cancel,Error}.
    matrix(K, 3, BASIC | ALL_GOTO, R),
    // BT ListFieldBare_Lookup_Rows{0..4}Handler*: a page with no trigger and a CardPageID, the field blank. No row: returns,
    // Cancel, Close() (OK and GoToKey raise the page's own TestActionNotFound and TestRowNotFound); one row: those and OK on the
    // first row; two to four rows: GoToKey to the second row then OK; three rows: GoToKey to the second row then return or Close(),
    // to the first row then OK, a handler error before any call and after OK, Cancel and Close().
    cell(Bare, List, 0, BLANK, R | CANCEL | CLOSE),
    cell(Bare, List, 1, BLANK, BARE),
    cell(Bare, List, 2, BLANK, BARE | GO1),
    Cell {
        then_error: THEN_ERROR,
        handler_error: R,
        writes_before_error: ANY_OK,
        ..cell(Bare, List, 3, BLANK, BARE | GOTO_SECOND | GO0)
    },
    cell(Bare, List, 4, BLANK, BARE | GO1),
    // BT ListFieldBare_Lookup_HoldsMiddle* (N2 of three: the same, GoToKey to the second row is the row held) and HoldsNoRow*
    // (N9: Returns, OK, Cancel, Close(), GoToKey to the second row then OK).
    Cell {
        then_error: THEN_ERROR,
        handler_error: R,
        writes_before_error: ANY_OK,
        ..cell(Bare, List, 3, MIDDLE_OF_3, BARE | GO1 | GO0)
    },
    cell(Bare, List, 3, NO_ROW_OF_3, BARE | GO1),
    // LT ListFieldNewRow_Lookup_Handler{OkFirstRow,Close}_NoError and corpus-pr2114:"CEM Lookup Bare Draft Tests"
    // ListFieldNewRowEnd_Lookup_Handler{Returns,Cancel,OkFirstRow,Close}_Closed, ListFieldNewRowErr_* (the plain page over two rows,
    // the new row's key typed): R OK C X; an error before any call or after OK, Cancel or Close(); an AL error of OnQueryClosePage
    // after a return, OK, Cancel or Close(); a Confirm of OnClosePage no handler takes, after a return, OK, Cancel or Close(); an AL error of
    // OnClosePage after a return, OK, Cancel or Close(); a veto in every mode (NR `ListFieldNewRow{QueryCloseError,ClosePageError,
    // ClosePageConfirmUnhandled,VetoAlways,VetoOnce}_*`, `ListFieldNewRowErr_HandlerCancelThenError_Error`). A mode outside the row
    // keeps the earlier path (`main_open`); an error the row lacks, in a mode of the row, refuses (`first_ask_is_the_cells`).
    Cell {
        draft: true,
        main_open: true,
        veto: BASIC,
        then_error: OK | CANCEL | CLOSE,
        query_error: R | OK | CANCEL | CLOSE,
        close_error: R | OK | CANCEL | CLOSE,
        confirm_error: R | OK | CANCEL | CLOSE,
        handler_error: R,
        writes_before_error: ANY_OK,
        insert: &[OriginInsert::Log],
        ..cell(Plain, List, 2, BLANK, BASIC)
    },
    // BT ListFieldBareNewRow_Lookup_Rows3Handler{Returns,OkFirstRow,Cancel,Close,PicksSecondOk}_NoError (three rows, the new row's
    // key typed). Rows0HandlerOkFirstRow_NoError is the page's own TestActionNotFound: the earlier path. NR
    // ListFieldBareNewRow_Lookup_Rows3Handler{Error,OkThenError,CancelThenError,CloseThenError}_Error: an error before any call
    // and after OK, Cancel or Close().
    Cell {
        draft: true,
        then_error: THEN_ERROR,
        handler_error: R,
        writes_before_error: ANY_OK,
        insert: &[OriginInsert::LogRef, OriginInsert::SetsName, OriginInsert::Switch],
        ..cell(Bare, List, 3, BLANK, BARE | GO1)
    },
    // BT ListFieldBareNewRow* from a List opened with OpenNew, no `New()` (corpus-pr2114:"CEM Lookup Bare Draft Tests"
    // `ListFieldBareNewRowOpenNew_Lookup_Rows3Handler{OkFirstRow,Cancel}_NoError`): OK and Cancel.
    Cell {
        draft: true,
        insert: &[OriginInsert::LogRef],
        ..cell(Bare, NewList, 3, BLANK, OK | CANCEL)
    },
    // TT CardFieldActionOnOpen_Lookup_Handler{Returns,OkFirstRow,Cancel}_NoError; BM CardFieldPageA_Lookup_Handler{Returns,
    // OkFirstRow}_Veto{Always,Once} are answered as the earlier path does (`refuse_relation_close_veto`).
    cell(A, Card, 3, BLANK, R | OK | CANCEL),
    // BM CardFieldPageA_Lookup_Handler{Returns,OkFirstRow}_Veto{Always,Once}: page A over two rows.
    cell(A, Card, 2, BLANK, R | OK),
    // TT CardFieldGetRecord_Lookup_Handler{Returns,OkFirstRow,Cancel,Close}_NoError and the HoldsMiddle ones (Returns, OkFirstRow,
    // Cancel); BM CardFieldPageD_Lookup_Handler{Returns,OkFirstRow}_Veto{Always,Once}, as the Card A.
    cell(D, Card, 3, BLANK, BASIC),
    cell(D, Card, 3, MIDDLE_OF_3, R | OK | CANCEL),
];

/// The row of the table for a lookup page of shape `page`, from `origin`, over `rows` related rows, started as `start`.
pub(super) fn cell_for(
    page: CodePage,
    origin: CellOrigin,
    rows: usize,
    start: LookupStart,
    draft: bool,
) -> Option<&'static Cell> {
    CELLS
        .iter()
        .find(|c| c.page == page && c.origin == origin && c.rows == rows && c.start == start && c.draft == draft)
}

/// The mode of the handler's calls `calls` on the lookup page, `goto` the window position of the last row a GoToKey hit (`None`:
/// no GoToKey hit; a missing key leaves the page where it was on the plain page). `plain`: the cell is the plain page over a blank
/// field (`Cell::is_plain_blank_view`), where reads raise TestFieldNotFound and change nothing (`Cell::reads_raise`), so the calls
/// may hold them; `many`: the cell measured every pair of GoToKey calls (`Cell::repeats_goto`), else one call. `None` for every
/// sequence no cell makes (a Close() or Cancel after a missing key, calls after a GoToKey to a missing key on another page).
pub(super) fn mode_of(
    calls: &[TestCall],
    goto: Option<usize>,
    plain: bool,
    many: bool,
    hits: &[usize],
) -> Option<Modes> {
    use PageMethod::{Cancel, Close, GoToKey, Invoke, OK as Ok};
    use TestCall::{Other, Page, Read};
    let (row, rest, missed) = if plain {
        let (mut rest, mut gotos, mut read) = (calls, 0usize, false);
        loop {
            match rest {
                [Read, after @ ..] => (rest, read) = (after, true),
                [Page(GoToKey), after @ ..] => (rest, gotos) = (after, gotos + 1),
                _ => break,
            }
        }
        // The cells measured one GoToKey (every plain cell, reads between and after) and two (`Cell::repeats_goto`) with no read: a
        // pair has the modes of its own (`PR`, `PO`, `PC`, `PX`, `TW0`, `TW1`), never those of one GoToKey, so what is measured after
        // one move (an error after OK, an uncaught read) is not served after two. Three or more calls are no cell.
        if gotos > 2 || (gotos == 2 && (!many || read)) {
            return None;
        }
        if gotos == 2 {
            let same_row = hits.len() == 2 && hits[0] == hits[1];
            return match (rest, goto, same_row) {
                ([] | [Page(Ok)] | [Page(Cancel)], Some(i @ 0..=1), true) => Some(if i == 0 { TW0 } else { TW1 }),
                ([] | [Page(Ok)] | [Page(Cancel)], _, _) => Some(PR),
                ([Page(Ok), Other(Invoke)], _, _) => Some(PO),
                ([Page(Close)], _, true) => Some(PC),
                ([Page(Cancel), Other(Invoke)], _, true) => Some(PX),
                _ => None,
            };
        }
        match (gotos, goto) {
            (0, _) => (None, rest, false),
            (_, Some(i)) if i < 2 => (Some(i), rest, false),
            // The one GoToKey missed: the page stays on the first row.
            (_, None) if many => (None, rest, true),
            _ => return None,
        }
    } else {
        match calls {
            [Page(GoToKey)] if goto.is_none() => return Some(MISS),
            [Page(GoToKey), tail @ ..] => (Some(goto.filter(|i| *i < 2)?), tail, false),
            all => (None, all, false),
        }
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
        [Page(Close)] if !missed => Some(by_row(CLOSE, GC0, GC1)),
        [Page(Cancel), Other(Invoke)] if !missed => Some(by_row(CANCEL, GX0, GX1)),
        _ => None,
    }
}

/// Whether mode `mode` (one bit) is in `set`.
pub(super) fn has(set: Modes, mode: Modes) -> bool {
    set & mode != 0
}

/// What an error out of the close is.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum CloseError {
    /// OnQueryClosePage raised an AL error (shown as a message).
    Query,
    /// OnClosePage, an extension's or a subscriber's raised an AL error.
    ClosePage,
    /// OnClosePage asked a Confirm that no handler took.
    Confirm,
}

impl Cell {
    /// The page runs no code at its open (the plain page and the page without trigger), so its open is the earlier path's.
    pub(super) fn opens_as_earlier(&self) -> bool {
        matches!(self.page, CodePage::Plain | CodePage::Bare)
    }

    /// An error the handler raises before it asks for a close (`asked_close` false: the handler made no call, or a GoToKey to a
    /// missing key), or after OK, Cancel or Close(), is measured for `mode`.
    pub(super) fn serves_handler_error(&self, mode: Modes, asked_close: bool) -> bool {
        has(
            if asked_close {
                self.then_error
            } else {
                self.handler_error
            },
            mode,
        )
    }

    /// A read of a field of the plain lookup page over a blank field from OpenEdit or OpenView raises TestFieldNotFound (the text of
    /// the error is not read), without a GoToKey, after GoToKey to the first and to the second row, whichever field, every end
    /// (corpus-pr2114:"CEM Lookup Read Matrix Tests" `ListField{,OpenView}_Lookup_Rows{2,3}HandlerRead{Code,Description}
    /// {NoGoTo,GoToC1,GoToC2}_{Returns,Ok,Cancel,Close}_NoError`; "CEM Lookup Matrix Edge Tests"; "CEM Lookup Matrix Read Tests").
    pub(super) fn is_plain_blank_view(&self) -> bool {
        self.page == CodePage::Plain
            && matches!(self.origin, CellOrigin::List | CellOrigin::View)
            && self.start == BLANK
            && self.goto == GotoAfterChange::Snapshot
    }

    /// A Cancel in `mode` after the handler modified C2 before its GoToKey to C2 is measured on every plain cell over a blank field
    /// (corpus-pr2114:"CEM Lookup Matrix Read Tests" `ListField_Lookup_Rows2HandlerModifyC2GoToC2_Cancel_NoError`; "CEM Lookup
    /// Matrix Read Matrix Tests" `*Rows{2,3}HandlerModifyC2GoToC2_Cancel_NoError`: the field blank, asked once with LookupOK).
    pub(super) fn cancel_after_modified_c2_measured(&self, mode: Modes) -> bool {
        self.is_plain_blank_view() && has(GX1, mode)
    }

    /// The cell measured every pair of GoToKey calls (to C1, to C2, to a key that is no row) ended with a return or OK, a single
    /// missing key, and two calls to one row ended four ways (OpenEdit over two rows,
    /// corpus-pr2114:"CEM Lookup Read Matrix Tests" `ListField_Lookup_Rows2HandlerGoTo{C1,C2,Miss}ThenGoTo{C1,C2,Miss}_{Ok,Returns}_NoError`,
    /// `*GoToC{1,2}Twice_*`): the page stands on the last row hit, on the first row when none hit.
    pub(super) fn repeats_goto(&self) -> bool {
        self.is_plain_blank_view() && self.origin == CellOrigin::List && self.rows == 2
    }

    /// A close in `mode` after the handler changed a related row refuses: no cell measures the table changed in that mode. A Cancel
    /// after a GoToKey is measured with the table unchanged only (corpus-pr2114:"CEM Lookup Matrix NewRow Tests":1061-1112). The
    /// pair modes (`PR`, `PO`, `PC`, `PX`, `TW0`, `TW1`) are not here: a pair refuses any change from the open to the end
    /// (`relation_pair_change_check`).
    pub(super) fn refuses_changed_table(&self, mode: Modes) -> bool {
        match self.goto {
            GotoAfterChange::Snapshot => has(GX0 | GX1, mode),
            GotoAfterChange::Refuse => true,
            GotoAfterChange::SnapshotOk => !has(GO0 | GO1, mode),
            GotoAfterChange::Earlier => false,
        }
    }

    /// An error out of the close is measured for `mode`.
    pub(super) fn serves_close_error(&self, mode: Modes, error: CloseError) -> bool {
        has(
            match error {
                CloseError::Query => self.query_error,
                CloseError::ClosePage => self.close_error,
                CloseError::Confirm => self.confirm_error,
            },
            mode,
        )
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use TestCall::{Other, Page};

    /// The action of the page without `Invoke` is a handler that returns; with it, the OK or Cancel mode.
    #[test]
    fn an_action_without_invoke_is_a_return() {
        use PageMethod::{Cancel, Close, GoToKey, Invoke, OK as Ok};
        use TestCall::Read;
        assert_eq!(mode_of(&[Page(Ok)], None, false, false, &[]), Some(R));
        assert_eq!(mode_of(&[Page(Cancel)], None, false, false, &[]), Some(R));
        assert_eq!(mode_of(&[Page(Ok), Other(Invoke)], None, false, false, &[]), Some(OK));
        assert_eq!(
            mode_of(&[Page(Cancel), Other(Invoke)], None, false, false, &[]),
            Some(CANCEL)
        );
        assert_eq!(
            mode_of(&[Page(GoToKey), Page(Ok)], Some(1), false, false, &[]),
            Some(GR1)
        );
        assert_eq!(
            mode_of(&[Page(GoToKey), Page(Ok), Other(Invoke)], Some(1), false, false, &[]),
            Some(GO1)
        );
        assert_eq!(
            mode_of(
                &[Page(GoToKey), Page(Cancel), Other(Invoke)],
                Some(1),
                false,
                false,
                &[]
            ),
            Some(GX1)
        );
        // A GoToKey to a missing key is its own mode, and nothing may follow it.
        assert_eq!(mode_of(&[Page(GoToKey)], None, false, false, &[]), Some(MISS));
        // On the plain page reads and one GoToKey are part of the measured sequence; a second GoToKey only where the cell says so.
        let read = [Page(GoToKey), Read, Page(Ok), Other(Invoke)];
        assert_eq!(mode_of(&read, Some(1), true, false, &[]), Some(GO1));
        assert_eq!(mode_of(&read, Some(1), false, false, &[]), None);
        assert_eq!(mode_of(&read, Some(0), true, false, &[]), Some(GO0));
        assert_eq!(
            mode_of(&[Read, Page(Ok), Other(Invoke)], None, true, false, &[]),
            Some(OK)
        );
        assert_eq!(
            mode_of(&[Page(GoToKey), Read, Page(Close)], Some(1), true, false, &[]),
            Some(GC1)
        );
        let miss = [Page(GoToKey)];
        // Two calls have modes of their own: a read between them, an error after OK and the single-hit modes are no cell.
        let again = [Page(GoToKey), Read, Page(GoToKey)];
        assert_eq!(mode_of(&again, Some(1), true, true, &[1, 1]), None);
        let twice = [Page(GoToKey), Page(GoToKey)];
        assert_eq!(mode_of(&twice, Some(1), true, true, &[1, 1]), Some(TW1));
        assert_eq!(mode_of(&twice, Some(1), true, true, &[0, 1]), Some(PR));
        let pair_ok = [Page(GoToKey), Page(GoToKey), Page(Ok), Other(Invoke)];
        assert_eq!(mode_of(&pair_ok, Some(1), true, true, &[0, 1]), Some(PO));
        let close = [Page(GoToKey), Page(GoToKey), Page(Close)];
        assert_eq!(mode_of(&close, Some(1), true, true, &[1, 1]), Some(PC));
        assert_eq!(mode_of(&close, Some(1), true, true, &[0, 1]), None);
        assert_eq!(mode_of(&close, Some(1), true, true, &[1]), None);
        let three = [Page(GoToKey), Page(GoToKey), Page(GoToKey)];
        assert_eq!(mode_of(&three, Some(1), true, true, &[1, 1, 1]), None);
        assert_eq!(mode_of(&miss, None, true, true, &[]), Some(R));
        assert_eq!(mode_of(&miss, None, true, false, &[]), None);
        assert_eq!(mode_of(&[Page(GoToKey), Page(Close)], None, true, true, &[]), None);
    }
}
