//! The read `TestPage.Close()` makes of the row the cursor stands on, on a list whose open read stepped back from a full first
//! window over the rows above it (`PageState::window_held_above`, `held_above.rs`) and that read no row since the open: no
//! move, or only Next and Previous over the rows it holds, which read nothing (al-runner issue 10494). Entry point:
//! `cursor_row_read_at_test_close` (by `close_with`, before the close triggers run). The read Close makes after Previous on
//! the top row held is `rows_held_above_read_at_close` in `held_above.rs`.
//!
//! Measured (corpus PR 2046, merged as 29a28cb5 and not yet pinned, the cells of corpus-pr2046:"LT CR Close Read After Open",
//! by its CI on BC 27.5, 28.5 and 29.0; assumption list-close-reads-cursor-row-after-open): a list served by
//! OnFindRecord, OnNextRecord and OnAfterGetRecord over days 1 to 60, opened by OpenView on day 30 (the step back stops at a
//! window of 20 rows above), day 21 (it stops at day 1) or day 15 (it reaches day 1 first), reads the row the cursor stands on
//! at Close: `R30;`, `R21;`, `R15;` with no move, `R31;` after Next, `R29;` after Previous, `R30;` after Next and Previous.
//! More moves over the rows held are hops of those moves: each reads nothing. On the top row held Close reads nothing, after a
//! step back that stopped at a window of rows above and after one that reached the first row of the view (corpus PR 2070,
//! open, the cells of corpus-pr2070:"LT CR Close Read After Open": day 30 and day 21 with 20 Previous, day 30 with 20
//! Previous, Next and Previous, day 15 with 14 Previous), and so does a list opened on its first row, which holds no rows
//! above (corpus-pr2046:"LT CR Close Read After Open"/CR_DayList_OpensOnDayOne_NoMove_Close, _NextAndPrevious_Close). The same
//! probe measures the list made editable and the list its OnOpenPage positions: Close reads the cursor row there too. On the
//! list with its own OnQueryClosePage and OnClosePage the read comes before both
//! (corpus-pr2038:"LT PnF Find List Moves"/WD_DayCloseList_NoMove_Close, `R30;Q;C;`).
//!
//! The pages of those cells, line for line (`pinned_body.rs`, review of al-runner PR 10507, rounds 2 and 3): the page with
//! its globals, its source table, and the bodies of the code Close runs or the page ran on its own (OnAfterGetRecord, the
//! close triggers, OnOpenPage) with every procedure they call, each with its signature, in a walker and a log declared as the
//! cells' (a `Text` log: one with a bound can raise where the cells' appends). Each name stands for one object: the page's log
//! and the walker's are the one log of the cells, not two of one name in two namespaces (round 4). OnFindRecord and OnNextRecord do not run at
//! Close (the cells' `close` logs hold no `F` or `N`): their lines are pinned, the walker's Find and Next they call are not.
//! The test's calls since the open are only Next, Previous and value reads, each answered Yes, with no write by the test
//! between two calls, for any number of calls (`Session::test_calls_since_open_only`); an action, a SetValue, a RunObject
//! target or any other call keeps the earlier behavior.
//!
//! The close list also runs over the walker of corpus:"TP FL Wide Day Walker" as corpus PR 2155 changed it (merged on corpus master,
//! not yet in the pin; PnF06FindListMoves.al of 49f798a02, walker :7631 to 7839, the cell WD_DayCloseList_NoMove_Close
//! :3275): its Read calls ErrorIfAt first, which the pinned body (`WIDE_CALLEES`, by
//! what it does: exit unless the trigger global equals Which, then count) leaves a no-op while the walker's trigger global is
//! empty (`error_unarmed`). The same cell over the next walker of the corpus, corpus PR 2185 (merged as 72917b68a; in 0c7dc97e66, not
//! yet pinned; PnF06FindListMoves.al:8250 to 8256, the cell :3274), whose ErrorIfAt also has the kind 13 branch `Row.Get(-7)`: `R30;Q;C;`
//! (`WIDE_GET_WALKER`). After a `SetErrorAt` the close read is not measured: Close keeps reading nothing.
//!
//! Every other shape keeps reading nothing at Close, as before: another route (OpenEdit, a part, Page.Run), another close
//! action, another page, table or body (a displayed FlowField, a control expression, a page extension, an event subscriber,
//! another trigger or close trigger), a descending view, a page that read rows since the open (a read-on, First, a trigger),
//! and a cursor row in no row held.

use super::pinned_body::{
    Names, callee_declarations_are, callees_with_calls_or_trace_are, declaration_lines, page_is, routine_text, table_is,
};
use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// The calls of the cells: Next, Previous and value reads since the open, then the running Close.
const CALLS: &[TestCall] = &[
    TestCall::Page(PageMethod::Next),
    TestCall::Page(PageMethod::Previous),
    TestCall::Read,
    TestCall::Page(PageMethod::Close),
];

const FIND: &str = "trigger onfindrecord: begin exit(Walker.Find(Rec, Pos, Which)); end";
const NEXT: &str = "trigger onnextrecord: begin exit(Walker.Next(Rec, Pos, Steps)); end";
const READ: &str = "trigger onaftergetrecord: begin Walker.Read(Rec, Pos); end";

/// corpus-pr2046:page:"LT CR Day List", a copy of page:"TP FL Wide Day List" (`«T»` the table).
const DAY_LIST: &[&str] = &[
    "PageType = List",
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "Editable = false",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "UsageCategory = None",
    "repeater Rows in - {}",
    "field Day No. in Rows = Day No. {applicationarea=All}",
    FIND,
    NEXT,
    READ,
];

/// corpus-pr2070:page:"LT CR Editable Day List": the day list without `Editable = false`.
const EDITABLE_DAY_LIST: &[&str] = &[
    "PageType = List",
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "UsageCategory = None",
    "repeater Rows in - {}",
    "field Day No. in Rows = Day No. {applicationarea=All}",
    FIND,
    NEXT,
    READ,
];

/// corpus-pr2070:page:"LT CR Open Day List": the day list its OnOpenPage positions on day 30 (2030-01-30).
const OPEN_DAY_LIST: &[&str] = &[
    "PageType = List",
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "Editable = false",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "UsageCategory = None",
    "repeater Rows in - {}",
    "field Day No. in Rows = Day No. {applicationarea=All}",
    "trigger onopenpage: begin Pos := date#741107; Log.Add('O'); end",
    FIND,
    NEXT,
    READ,
];

/// corpus-pr2038:page:"TP FL Wide Day Close List": the day list with its own OnQueryClosePage and OnClosePage.
const CLOSE_DAY_LIST: &[&str] = &[
    "PageType = List",
    "SourceTable = \"«T»\"",
    "SourceTableTemporary = true",
    "Editable = false",
    "InsertAllowed = false",
    "DeleteAllowed = false",
    "UsageCategory = None",
    "repeater Rows in - {}",
    "field Day No. in Rows = Day No. {applicationarea=All}",
    FIND,
    NEXT,
    READ,
    "trigger onqueryclosepage: begin Log.Add('Q'); exit(true); exit(true); end",
    "trigger onclosepage: begin Log.Add('C'); end",
];

/// The globals of the day list and the editable one: the walker and the page's own position.
const LIST_GLOBALS: &[&str] = &["var Walker: Codeunit \"«W»\"", "var Pos: Date"];

/// The globals of the list its OnOpenPage positions and of the close list: the walker, the log and the page's own position.
const LOGGING_LIST_GLOBALS: &[&str] = &[
    "var Walker: Codeunit \"«W»\"",
    "var Log: Codeunit \"«L»\"",
    "var Pos: Date",
];

/// The procedures, signatures and objects the code a page runs on its own reads as (`callees_with_calls_are`,
/// `callee_declarations_are`).
struct Code {
    callees: &'static [&'static str],
    signatures: &'static [&'static str],
    objects: &'static [&'static [&'static str]],
    /// The walker's ErrorIfAt exits only while its trigger global (`«V»`) is empty (`error_unarmed`).
    arming: bool,
}

/// The walker and log of corpus-pr2046:"LT CR Day Walker".
const CELLS: Code = Code {
    callees: CALLEES,
    signatures: SIGNATURES,
    objects: &[WALKER, LOG],
    arming: false,
};

/// The walker of corpus:"TP FL Wide Day Walker" since corpus PR 2155, the one the close list of the cell of
/// corpus-pr2155:"LT PnF Find List Moves"/WD_DayCloseList_NoMove_Close runs over (PnF06FindListMoves.al of 49f798a02, :7631 to 7839).
const WIDE_WALKER: Code = Code {
    callees: WIDE_CALLEES,
    signatures: WIDE_SIGNATURES,
    objects: &[WIDE_WALKER_GLOBALS, LOG],
    arming: true,
};

/// `WIDE_WALKER` with the walker of corpus PR 2185 (`WIDE_GET_CALLEES`; in 0c7dc97e66, not yet pinned).
const WIDE_GET_WALKER: Code = Code {
    callees: WIDE_GET_CALLEES,
    signatures: WIDE_SIGNATURES,
    objects: &[WIDE_WALKER_GLOBALS, LOG],
    arming: true,
};

/// Each page of the cells with its globals (`declaration_lines`) and its code. The close list over the wide walker is the one
/// page with it: the cell is the test itself, and no other page was measured over that walker.
const PAGES: &[(&[&str], &[&str], &Code)] = &[
    (DAY_LIST, LIST_GLOBALS, &CELLS),
    (EDITABLE_DAY_LIST, LIST_GLOBALS, &CELLS),
    (OPEN_DAY_LIST, LOGGING_LIST_GLOBALS, &CELLS),
    (CLOSE_DAY_LIST, LOGGING_LIST_GLOBALS, &CELLS),
    (CLOSE_DAY_LIST, LOGGING_LIST_GLOBALS, &WIDE_WALKER),
    (CLOSE_DAY_LIST, LOGGING_LIST_GLOBALS, &WIDE_GET_WALKER),
];

/// The source table of every cell: table:"LT SF Day Row" of testpage/PnF06FindListMoves.al.
const DAY_ROW: &[&str] = &[
    "TableType = Temporary",
    "field 1 \"Day\": Date",
    "field 2 \"Day No.\": Integer",
    "key \"Day\" {Clustered=true}",
];

/// The procedures the cells' OnAfterGetRecord, close triggers and OnOpenPage call: the walker's Read and DayNo
/// (corpus-pr2046:"LT CR Day Walker", a copy of "TP FL Wide Day Walker"; `«W»`) and the log's Add (`«L»`).
const CALLEES: &[&str] = &[
    "\"«W»\".Read: begin Pos := Row.\"Day\"; Log.Add(('R' + Format(DayNo(Row.\"Day\")))); end",
    "\"«W»\".DayNo: begin if (Day = date#0) then begin exit(0); end; exit((Day - date#741077)); end",
    "\"«L»\".Add: begin Entries := (Entries + (Entry + ';')); end",
];

/// How `CALLEES` are declared: their signatures, and the properties and globals of the walker and of the log (a `Text` log,
/// with no bound to reach; review of al-runner PR 10507, round 3).
const SIGNATURES: &[&str] = &[
    "\"«W»\".Read(var Row: Record \"«T»\" temporary; var Pos: Date)",
    "\"«W»\".DayNo(Day: Date): Integer",
    "\"«L»\".Add(Entry: Text)",
];
const WALKER: &[&str] = &[
    "SingleInstance = true",
    "var Log: Codeunit \"«L»\"",
    "var LastDayNo: Integer",
    "var StartDayNo: Integer",
];
const LOG: &[&str] = &["SingleInstance = true", "var Entries: Text"];

/// The global of the wide walker that arms an error (`SetErrorAt`).
const WIDE_TRIGGER: &str = "ErrorTrigger";

/// The walker's ErrorIfAt with `$raising` the branches of its `case «K» of` (`«K»` the error kind). The walker of corpus PR 2155 raises
/// the kinds 12 and 14; the walker of corpus PR 2185 (0c7dc97e66, not yet pinned) also kind 13, a Get of a row that does not exist
/// (testpage/PnF06FindListMoves.al:8250 to 8256, the cell WD_DayCloseList_NoMove_Close :3274 over it). Armed only: with the trigger global
/// empty, both exit before the case.
macro_rules! wide_error_if_at {
    ($raising:literal) => {
        concat!("\"«W»\".ErrorIfAt: var Row: Record \"«R»\"; begin if (Which <> ErrorTrigger) then begin exit; end; «C» := («C» + 1); if («C» <> «N») then begin exit; end; ErrorTrigger := ''; Row.Init(); Row.\"Id\" := 7; ", $raising, " Error('WD %1 error on day %2', Which, Day); end")
    };
}

/// `CALLEES` over the wide walker: its Read calls ErrorIfAt first, which exits unless `SetErrorAt` armed the trigger: the walker's
/// global `ErrorTrigger` (`WIDE_TRIGGER`, pinned by `WIDE_WALKER_GLOBALS`), which the walker's instance must hold empty
/// (`error_unarmed`); otherwise ErrorIfAt only counts.
const WIDE_CALLEES: &[&str] = &[
    wide_error_if_at!(
        "case «K» of 12: begin Row.TestField(field#1); end; 14: begin Row.FieldErrorComputed(field#1, 'is wrong'); end; end;"
    ),
    "\"«W»\".Read: begin ErrorIfAt('R', DayNo(Row.\"Day\")); Pos := Row.\"Day\"; Log.Add(('R' + Format(DayNo(Row.\"Day\")))); end",
    "\"«W»\".DayNo: begin if (Day = date#0) then begin exit(0); end; exit((Day - date#741077)); end",
    "\"«L»\".Add: begin Entries := (Entries + (Entry + ';')); end",
];

/// `WIDE_CALLEES` over the walker of corpus PR 2185 (0c7dc97e66, not yet pinned): ErrorIfAt with kind 13, `Row.Get(-7)`.
const WIDE_GET_CALLEES: &[&str] = &[
    wide_error_if_at!(
        "case «K» of 12: begin Row.TestField(field#1); end; 13: begin Row.Get((- 7)); end; 14: begin Row.FieldErrorComputed(field#1, 'is wrong'); end; end;"
    ),
    WIDE_CALLEES[1],
    WIDE_CALLEES[2],
    WIDE_CALLEES[3],
];
const WIDE_SIGNATURES: &[&str] = &[
    "\"«W»\".Read(var Row: Record \"«T»\" temporary; var Pos: Date)",
    "\"«W»\".ErrorIfAt(Which: Text; Day: Integer)",
    "\"«W»\".DayNo(Day: Date): Integer",
    "\"«L»\".Add(Entry: Text)",
];
const WIDE_WALKER_GLOBALS: &[&str] = &[
    "SingleInstance = true",
    "var Log: Codeunit \"«L»\"",
    "var LastDayNo: Integer",
    "var StartDayNo: Integer",
    "var NoRows: Boolean",
    "var EffectKind: Integer",
    "var ErrorTrigger: Text",
    "var ErrorNth: Integer",
    "var ErrorCalls: Integer",
    "var ErrorKind: Integer",
];

impl Session {
    /// `TestPage.Close()` (`test_close`) of `st`: reads the row the cursor stands on when the page is in a measured shape (the
    /// module header): `R30;`, `R21;`, `R15;`, `R31;`, `R29;`, `R30;` (corpus-pr2046:"LT CR Close Read After Open"
    /// CR_DayList_OpensOnDayThirty_NoMove_Close to _NextAndPrevious_Close). On the top row held it reads nothing, as before,
    /// whether the step back stopped above the first row of the view or reached it (corpus-pr2070:"LT CR Close Read After Open"
    /// CR_DayList_OpensOnDayThirty_TwentyPrevious_Close, _OpensOnDayTwentyOne_TwentyPrevious_Close,
    /// _OpensOnDayThirty_TwentyPrevious_NextAndPrevious_Close, _OpensOnDayFifteen_FourteenPrevious_Close: `close` empty).
    pub(in crate::pages) fn cursor_row_read_at_test_close(&mut self, st: &St, test_close: bool) -> Result<(), Signal> {
        let Some(held) = st.borrow().window_held_above else {
            return Ok(());
        };
        if !test_close || !self.read_nothing_since_open(st, held) || !self.measured_close_page(st)? {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        // On the top row held, and on a cursor row the client holds in no row (not measured), Close reads nothing, as before.
        let at = st.borrow().window.iter().position(|w| Self::same_key(&w.key, &key));
        let Some(at) = at.filter(|at| *at > 0) else {
            return Ok(());
        };
        assume(Assumption::ListCloseReadsCursorRowAfterOpen);
        self.read_held_row(st, at)
    }

    /// `st` read no row since its open read stepped back over the rows above it, and holds no unsaved row: no page trigger ran
    /// since (the moves over the rows held read nothing; a read-on, First and Previous on the top row held read rows), the rows
    /// the client holds are the ones that read took (no CurrPage.Update since), and the test called only Next, Previous and
    /// value reads since the open, then this Close (`test_calls_since_open_only`, kept for any number of calls).
    fn read_nothing_since_open(&self, st: &St, held: HeldAbove) -> bool {
        let s = st.borrow();
        s.triggers_run == held.triggers_at_open
            && !held.update_asked
            && held.previous_on_top_row.is_none()
            && !held.stepped_up
            && held.top_read_last
            && held.rows == s.window.len()
            && !s.stale
            && s.window.from_start
            && s.cursor == Cursor::Row
            && !s.draft
            && !s.dirty
            && Self::test_calls_since_open_only(st, CALLS)
    }

    /// `st` is the page of a cell, opened by the test's OpenView and still as it opened, with no parts, in an ascending view:
    /// one of `PAGES` line for line, globals too, with nothing subscribed to it, over `DAY_ROW`, and every procedure its
    /// triggers but OnFindRecord and OnNextRecord call reads as one of `CALLEES`, declared as `SIGNATURES` in a `WALKER` or a
    /// `LOG` (the module header).
    fn measured_close_page(&self, st: &St) -> Result<bool, Signal> {
        let shape = {
            let s = st.borrow();
            s.test_open_view() && s.still_as_opened() && s.parts.is_empty() && s.hidden_parts.is_empty()
        };
        let rec = self.page_rec(st);
        if !shape || !rec.borrow().ascending {
            return Ok(false);
        }
        let object = st.borrow().object as usize;
        let table = self.table(&rec)?.object as usize;
        let engine = self.engine();
        let globals = declaration_lines(&engine.program, object);
        let callees_of = |names: &mut Names| -> Option<Vec<_>> {
            let mut callees = Vec::new();
            for (trigger, r) in &page_of(&engine, st).triggers {
                if !matches!(trigger.as_str(), "onfindrecord" | "onnextrecord")
                    && routine_text(&engine.program, object, *r, &mut callees).is_none()
                {
                    return None;
                }
            }
            table_is(&engine, table, DAY_ROW, &mut Vec::new(), names).then_some(callees)
        };
        Ok(PAGES.iter().any(|(want, want_globals, code)| {
            let mut names = Names::default();
            page_is(&engine, object, want, &mut Vec::new(), &mut names)
                && globals.as_deref().is_some_and(|g| names.lines_are(g, want_globals))
                && callees_of(&mut names).is_some_and(|callees| {
                    callees_with_calls_or_trace_are(&engine, &[table], &callees, code.callees, &mut names)
                        && callee_declarations_are(
                            &engine,
                            object,
                            Some(&[table]),
                            &callees,
                            code.signatures,
                            code.objects,
                            &mut names,
                        )
                        && (!code.arming || self.error_unarmed(WIDE_TRIGGER))
                })
        }))
    }

    /// No SingleInstance codeunit the session holds has the global `trigger` (the walker's `ErrorTrigger`) other than empty: no
    /// `SetErrorAt` armed an error of the walker's procedures (`SetDays` ends it). The close read of a list armed so is not
    /// measured (assumption list-close-reads-cursor-row-after-open), it keeps reading nothing, as before.
    fn error_unarmed(&self, trigger: &str) -> bool {
        let program = &self.engine().program;
        self.singletons.iter().all(|(&object, inst)| {
            let at = program.objects[object]
                .globals
                .iter()
                .position(|g| g.name.eq_ignore_ascii_case(trigger));
            at.is_none_or(|i| matches!(inst.borrow().globals.get(i), Some(Value::Text(t)) if t.is_empty()))
        })
    }
}
