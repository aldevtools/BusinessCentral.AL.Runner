//! `TestPage.Close()` on a list with OnFindRecord, OnNextRecord and OnAfterGetRecord but no OnAfterGetCurrRecord whose open
//! read stepped back from a full first window over the rows above it, when the page read no row since the open: no move, or
//! Next and Previous over the rows held (al-runner issue 10494; corpus PR 2046, merged as 29a28cb5,
//! corpus-pr2046:"LT CR Close Read After Open", measured by its CI on BC 27.5, 28.5 and 29.0; assumption
//! list-close-reads-cursor-row-after-open). The objects are those of `find_list_first_above_held_rows`, the probe's day list
//! over days 1 to 60.
//!
//! Close reads the row the cursor stands on, unless it stands on the top row held (corpus PR 2070, open). A list opened on its
//! first row holds no rows above and reads nothing. Every other shape keeps main's behavior (another route, close code, a
//! part, OK).

use super::find_list_first_above_held_rows::SRC;
use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::{Built, text};

const MORE: &str = r##"
page 50117 "Wide Day List Edit"
{
    PageType = List;
    SourceTable = "Wide Day Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Walker.Find(Rec, Pos, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Walker.Next(Rec, Pos, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Read(Rec, Pos);
    end;

    var
        Walker: Codeunit "Wide Day Walker";
        Pos: Date;
}

page 50118 "Wide Day List On Close"
{
    PageType = List;
    SourceTable = "Wide Day Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Walker.Find(Rec, Pos, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Walker.Next(Rec, Pos, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Read(Rec, Pos);
    end;

    trigger OnClosePage()
    begin
        Log.Add('closed');
    end;

    var
        Walker: Codeunit "Wide Day Walker";
        Log: Codeunit "Wide Day Log";
        Pos: Date;
}

page 50119 "Wide Day Close List"
{
    PageType = List;
    SourceTable = "Wide Day Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Walker.Find(Rec, Pos, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Walker.Next(Rec, Pos, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Read(Rec, Pos);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('C');
    end;

    var
        Walker: Codeunit "Wide Day Walker";
        Log: Codeunit "Wide Day Log";
        Pos: Date;
}

page 50120 "Wide Day Target"
{
    PageType = Card;
    UsageCategory = None;

    trigger OnOpenPage()
    begin
        Log.Add('T');
    end;

    var
        Log: Codeunit "Wide Day Log";
}

page 50121 "Wide Day List Run"
{
    PageType = List;
    SourceTable = "Wide Day Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(OpenTarget)
            {
                ApplicationArea = All;
                RunObject = page "Wide Day Target";
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Walker.Find(Rec, Pos, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Walker.Next(Rec, Pos, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Read(Rec, Pos);
    end;

    var
        Walker: Codeunit "Wide Day Walker";
        Pos: Date;
}

page 50122 "Wide Day List XRec"
{
    PageType = List;
    SourceTable = "Wide Day Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Walker.Find(Rec, Pos, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Walker.Next(Rec, Pos, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Read(Rec, Pos);
        Log.Add('x' + Format(xRec."Day No."));
    end;

    var
        Walker: Codeunit "Wide Day Walker";
        Log: Codeunit "Wide Day Log";
        Pos: Date;
}

page 50123 "Wide Day List Expr"
{
    PageType = List;
    SourceTable = "Wide Day Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Day No."; Rec."Day No.") { ApplicationArea = All; }
                field(Marker; Marker()) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Walker.Find(Rec, Pos, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Walker.Next(Rec, Pos, Steps));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Read(Rec, Pos);
    end;

    local procedure Marker(): Text
    begin
        Log.Add('X');
        exit('x');
    end;

    var
        Walker: Codeunit "Wide Day Walker";
        Log: Codeunit "Wide Day Log";
        Pos: Date;
}

codeunit 50125 T3
{
    var
        Log: Codeunit "Wide Day Log";
        Walker: Codeunit "Wide Day Walker";
        Observed: Text;

    // Opens the list on day StartDayNo of 60 by OpenView, moves by Steps (N: Next, P: Previous), then closes it: the day before
    // the close and what the close read.
    procedure ListClose(StartDayNo: Integer; Steps: Text): Text
    var
        List: TestPage "Wide Day List";
        i: Integer;
    begin
        Walker.SetDays(60, StartDayNo);
        List.OpenView();
        for i := 1 to StrLen(Steps) do
            if Steps[i] = 'N' then
                List.Next()
            else
                List.Previous();
        Log.Take();
        Observed := List."Day No.".Value();
        List.Close();
        exit(Observed + '|' + Log.Take());
    end;

    procedure ListOk(StartDayNo: Integer): Text
    var
        List: TestPage "Wide Day List";
    begin
        Walker.SetDays(60, StartDayNo);
        List.OpenView();
        Log.Take();
        List.OK().Invoke();
        exit(Log.Take());
    end;

    procedure EditListClose(StartDayNo: Integer): Text
    var
        List: TestPage "Wide Day List Edit";
    begin
        Walker.SetDays(60, StartDayNo);
        List.OpenEdit();
        Log.Take();
        List.Close();
        exit(Log.Take());
    end;

    procedure OnCloseListClose(StartDayNo: Integer): Text
    var
        List: TestPage "Wide Day List On Close";
    begin
        Walker.SetDays(60, StartDayNo);
        List.OpenView();
        Log.Take();
        List.Close();
        exit(Log.Take());
    end;

    // The close list over the walker of corpus PR 2155, 49f798a02 (its Read calls ErrorIfAt first), no error armed.
    procedure Err13WalkerCloseListClose(StartDayNo: Integer): Text
    var
        List: TestPage "Wide Day Err13 Close List";
        ErrWalker: Codeunit "Wide Day Err13 Walker";
    begin
        ErrWalker.SetDays(60, StartDayNo);
        List.OpenView();
        ErrWalker.Take();
        List.Close();
        exit(ErrWalker.Take());
    end;

    procedure ErrWalkerCloseListClose(StartDayNo: Integer): Text
    begin
        exit(ErrWalkerClose(StartDayNo, ''));
    end;

    // The same with an error armed (not reached) before the open.
    procedure ErrWalkerArmedCloseListClose(StartDayNo: Integer): Text
    begin
        exit(ErrWalkerClose(StartDayNo, 'R'));
    end;

    local procedure ErrWalkerClose(StartDayNo: Integer; Armed: Text): Text
    var
        List: TestPage "Wide Day Err Close List";
        ErrWalker: Codeunit "Wide Day Err Walker";
    begin
        ErrWalker.SetDays(60, StartDayNo);
        if Armed <> '' then
            ErrWalker.SetErrorAt(Armed, 99);
        List.OpenView();
        ErrWalker.Take();
        List.Close();
        exit(ErrWalker.Take());
    end;

    procedure CloseListClose(StartDayNo: Integer): Text
    var
        List: TestPage "Wide Day Close List";
    begin
        Walker.SetDays(60, StartDayNo);
        List.OpenView();
        Log.Take();
        List.Close();
        exit(Log.Take());
    end;

    // The action opens the target behind TestPage.Trap; the test closes it. The log of the Invoke and the target's Close, then
    // the log of the list's Close.
    procedure RunObjectClose(StartDayNo: Integer): Text
    var
        List: TestPage "Wide Day List Run";
        Target: TestPage "Wide Day Target";
        Invoked: Text;
    begin
        Walker.SetDays(60, StartDayNo);
        List.OpenView();
        Log.Take();
        Target.Trap();
        List.OpenTarget.Invoke();
        Target.Close();
        Invoked := Log.Take();
        List.Close();
        exit(Invoked + '|' + Log.Take());
    end;

    procedure XRecListClose(StartDayNo: Integer): Text
    var
        List: TestPage "Wide Day List XRec";
    begin
        Walker.SetDays(60, StartDayNo);
        List.OpenView();
        Log.Take();
        List.Close();
        exit(Log.Take());
    end;

    procedure ExprListClose(StartDayNo: Integer): Text
    var
        List: TestPage "Wide Day List Expr";
    begin
        Walker.SetDays(60, StartDayNo);
        List.OpenView();
        Log.Take();
        List.Close();
        exit(Log.Take());
    end;

    // The day list over a walker whose log is a Text[1024] (review of PR 10507, round 3): opens on day StartDayNo, drains the
    // log, fills it to its bound when Full, then closes. What the log holds after the close: its length when Full.
    procedure ShortLogClose(StartDayNo: Integer; Full: Boolean): Text
    var
        List: TestPage "Wide Day Short List";
        ShortLog: Codeunit "Wide Day Short Log";
        ShortWalker: Codeunit "Wide Day Short Walker";
    begin
        ShortWalker.SetDays(60, StartDayNo);
        List.OpenView();
        ShortLog.Take();
        if Full then
            ShortLog.Add(PadStr('', 1023, 'x'));
        List.Close();
        if Full then
            exit(Format(StrLen(ShortLog.Take())));
        exit(ShortLog.Take());
    end;

    // The close list whose own log is the log of namespace Split, of the same name as the walker's (review of PR 10507, round
    // 4): the walker's log, then the page's, after the close.
    procedure SplitCloseListClose(StartDayNo: Integer): Text
    var
        List: TestPage "Wide Day Split Close List";
        PageLog: Codeunit Split."Wide Day Log";
    begin
        Walker.SetDays(60, StartDayNo);
        List.OpenView();
        Log.Take();
        PageLog.Take();
        List.Close();
        exit(Log.Take() + '|' + PageLog.Take());
    end;

    // A call on the list that is no move and no value read: Editable.
    procedure EditableClose(StartDayNo: Integer): Text
    var
        List: TestPage "Wide Day List";
    begin
        Walker.SetDays(60, StartDayNo);
        List.OpenView();
        Log.Take();
        if List.Editable() then;
        List.Close();
        exit(Log.Take());
    end;

    procedure PartClose(): Text
    var
        HostRow: Record "Wide Day Host";
        Host: TestPage "Wide Day Host";
    begin
        Walker.SetDays(60, 30);
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        HostRow.SetRange(Code, 'A');
        Host.Trap();
        Page.Run(Page::"Wide Day Host", HostRow);
        Log.Take();
        Host.Close();
        exit(Log.Take());
    end;
}
"##;

fn built() -> Built {
    let (split_log, split_list) = split_log_objects();
    let split = al_testkit::AppSource {
        id: "split".into(),
        name: "split".into(),
        dependencies: vec![],
        files: vec![("split.al".into(), split_log)],
    };
    let mut main = al_testkit::app(&format!(
        "{SRC}{MORE}{}{split_list}{}{}",
        short_log_objects(),
        err_walker_objects(),
        err13_walker_objects()
    ));
    main.dependencies = vec!["split".into()];
    Built::new(al_testkit::compile_apps(vec![split, main]))
}

/// A log of the same name as `SRC`'s in namespace Split of another app, and the close list over the walker of `SRC` whose own
/// log is that one.
fn split_log_objects() -> (String, String) {
    let log = object_of("codeunit 50110 \"Wide Day Log\"").replace("50110 \"Wide Day Log\"", "50128 \"Wide Day Log\"");
    let from = MORE.find("page 50119 \"Wide Day Close List\"").expect("close list");
    let to = from + MORE[from..].find("\n}\n").expect("close list") + 3;
    let list = MORE[from..to]
        .replace("50119 \"Wide Day Close List\"", "50126 \"Wide Day Split Close List\"")
        .replace("Log: Codeunit \"Wide Day Log\"", "Log: Codeunit Split.\"Wide Day Log\"");
    assert!(list.contains("Split.\"Wide Day Log\""));
    (format!("namespace Split;\n\n{log}"), format!("\n{list}"))
}

/// The walker as corpus PR 2155 changed it (merged, not yet in the pin) (corpus:"TP FL Wide Day Walker", PnF06FindListMoves.al of corpus master 49f798a02, :7631): its Read calls
/// ErrorIfAt first, it has the globals of SetNoRows, SetEffect and SetErrorAt, and the close list over it. Its own log and a
/// `Take` stand in for the log the cells share.
fn err_walker_objects() -> String {
    let walker = object_of("codeunit 50111 \"Wide Day Walker\"")
        .replace("50111 \"Wide Day Walker\"", "50130 \"Wide Day Err Walker\"")
        .replace(
            "        StartDayNo: Integer;\n",
            "        StartDayNo: Integer;\n        NoRows: Boolean;\n        EffectKind: Integer;\n        ErrorTrigger: Text;\n        ErrorNth: Integer;\n        ErrorCalls: Integer;\n        ErrorKind: Integer;\n",
        )
        .replace(
            "        Pos := Row.Day;\n        Log.Add('R'",
            "        ErrorIfAt('R', DayNo(Row.Day));\n        Pos := Row.Day;\n        Log.Add('R'",
        );
    assert!(walker.contains("ErrorKind: Integer;") && walker.contains("ErrorIfAt('R'"));
    let list = &MORE[MORE.find("page 50119 \"Wide Day Close List\"").expect("close list")..];
    let list = &list[..list.find("\n}\n").expect("close list") + 3];
    let list = list
        .replace("50119 \"Wide Day Close List\"", "50131 \"Wide Day Err Close List\"")
        .replace("Codeunit \"Wide Day Walker\"", "Codeunit \"Wide Day Err Walker\"");
    let walker = walker.trim_end().trim_end_matches('}').to_string()
        + r#"
    procedure Take(): Text
    begin
        exit(Log.Take());
    end;

    procedure SetErrorAt(NewErrorTrigger: Text; NewErrorNth: Integer)
    begin
        ErrorTrigger := NewErrorTrigger;
        ErrorNth := NewErrorNth;
        ErrorCalls := 0;
        ErrorKind := 0;
    end;

    procedure ErrorIfAt(Which: Text; Day: Integer)
    var
        Row: Record "Wide Day Err Row";
    begin
        if Which <> ErrorTrigger then
            exit;
        ErrorCalls += 1;
        if ErrorCalls <> ErrorNth then
            exit;
        ErrorTrigger := '';
        Row.Init();
        Row.Id := 7;
        case ErrorKind of
            12:
                Row.TestField(Name);
            14:
                Row.FieldError(Name, 'is wrong');
        end;
        Error('WD %1 error on day %2', Which, Day);
    end;
}
"#;
    format!(
        "\ntable 50132 \"Wide Day Err Row\"\n{{\n    fields\n    {{\n        field(1; Id; Integer) {{ }}\n        field(2; Name; Text[30]) {{ }}\n    }}\n\n    keys\n    {{\n        key(PK; Id) {{ Clustered = true; }}\n    }}\n}}\n\n{walker}\n{list}"
    )
}

/// `err_walker_objects` with the walker of the corpus change after PR 2155 (corpus PR 2185, 72917b68a; the pin 0c7dc97e66, not yet
/// pinned; PnF06FindListMoves.al:8250 to 8256): ErrorIfAt has the kind 13 branch, `Row.Get(-7)`. Other ids and names.
fn err13_walker_objects() -> String {
    let objects = err_walker_objects()
        .replace("50130", "50133")
        .replace("50131", "50134")
        .replace("50132", "50135")
        .replace("Wide Day Err ", "Wide Day Err13 ")
        .replace(
            "            14:\n",
            "            13:\n                Row.Get(-7);\n            14:\n",
        );
    assert!(objects.contains("Row.Get(-7);") && objects.contains("Err13 Walker"));
    objects
}

/// The object of `SRC` that starts with `head`, to its closing brace.
fn object_of(head: &str) -> &'static str {
    let from = SRC.find(head).expect(head);
    let to = from + SRC[from..].find("\n}\n").expect(head) + 3;
    &SRC[from..to]
}

/// The log of `SRC` with its entries in a Text[1024], the walker over it and the day list over that walker.
fn short_log_objects() -> String {
    let log = object_of("codeunit 50110 \"Wide Day Log\"")
        .replace("50110 \"Wide Day Log\"", "50126 \"Wide Day Short Log\"")
        .replace("Entries: Text;", "Entries: Text[1024];");
    let walker = object_of("codeunit 50111 \"Wide Day Walker\"")
        .replace("50111 \"Wide Day Walker\"", "50127 \"Wide Day Short Walker\"")
        .replace("Codeunit \"Wide Day Log\"", "Codeunit \"Wide Day Short Log\"");
    let list = object_of("page 50112 \"Wide Day List\"")
        .replace("50112 \"Wide Day List\"", "50124 \"Wide Day Short List\"")
        .replace("Codeunit \"Wide Day Walker\"", "Codeunit \"Wide Day Short Walker\"");
    assert!(log.contains("Text[1024]") && walker.contains("Short Log") && list.contains("Short Walker"));
    format!("\n{log}\n{walker}\n{list}")
}

fn call(b: &mut Built, routine: &str, args: Vec<Value>) -> Result<Value, Signal> {
    let (oi, ri) = b.routine_in("T3", routine);
    b.call(oi, ri, args).map(|(v, _)| v)
}

fn try_close(b: &mut Built, start_day: i32, steps: &str) -> Result<Value, Signal> {
    let args = vec![Value::Integer(start_day), Value::Text(steps.to_string().into())];
    call(b, "ListClose", args)
}

/// What Close read, after `day|`, and whether it ran through the assumption.
fn close(b: &mut Built, start_day: i32, steps: &str) -> (String, bool) {
    assumptions::clear_hits();
    let got = text(try_close(b, start_day, steps));
    let hit = assumptions::take_hits().contains(&Assumption::ListCloseReadsCursorRowAfterOpen);
    (got, hit)
}

fn on_day(b: &mut Built, routine: &str, start_day: i32) -> String {
    text(call(b, routine, vec![Value::Integer(start_day)]))
}

// The probe's cells: Close reads the row the cursor stands on after an open that stepped back over the rows above it (day 30 and
// day 21 stop at a window of 20 rows above, day 15 reaches day 1 first), with no move and after Next, Previous, and both; a list
// opened on day 1 holds no rows above and reads nothing (the cells of corpus-pr2046:"LT CR Close Read After Open").
#[test]
fn close_reads_the_cursor_row_after_an_open_that_stepped_back() {
    let mut b = built();
    for (start, steps, want) in [
        (30, "", "30|R30;"),
        (21, "", "21|R21;"),
        (15, "", "15|R15;"),
        (30, "N", "31|R31;"),
        (30, "P", "29|R29;"),
        (30, "NP", "30|R30;"),
    ] {
        assert_eq!(
            close(&mut b, start, steps),
            (want.to_string(), true),
            "day {start} {steps}"
        );
    }
    for steps in ["", "NP"] {
        assert_eq!(close(&mut b, 1, steps), ("1|".to_string(), false), "day 1 {steps}");
    }
}

// Next and Previous over the rows held read nothing, however many: the cursor row is read at Close as after one move.
#[test]
fn close_reads_the_cursor_row_after_more_moves_over_the_rows_held() {
    let mut b = built();
    for (start, steps, want) in [
        (30, "NN", "32|R32;"),
        (30, "PPP", "27|R27;"),
        (15, "N", "16|R16;"),
        (15, "PPPP", "11|R11;"),
    ] {
        assert_eq!(
            close(&mut b, start, steps),
            (want.to_string(), true),
            "day {start} {steps}"
        );
    }
}

// On the top row held Close reads nothing: after a step back that reached the first row of the view (day 15, 14 Previous) and
// after one that stopped at a window of rows above (day 30 and day 21, 20 Previous; day 30, 20 Previous, Next and Previous)
// (corpus-pr2070:"LT CR Close Read After Open"/CR_DayList_OpensOnDayThirty_TwentyPrevious_Close, and its
// _OpensOnDayTwentyOne_TwentyPrevious_Close, _OpensOnDayThirty_TwentyPrevious_NextAndPrevious_Close and
// _OpensOnDayFifteen_FourteenPrevious_Close: `close` empty). The same as main: a clean pass, not through the assumption.
#[test]
fn close_on_the_top_row_held_reads_nothing() {
    let mut b = built();
    for (start, steps, want) in [
        (15, "P".repeat(14), "1|"),
        (30, "P".repeat(20), "10|"),
        (21, "P".repeat(20), "1|"),
        (30, format!("{}NP", "P".repeat(20)), "10|"),
    ] {
        assert_eq!(
            close(&mut b, start, &steps),
            (want.to_string(), false),
            "day {start} {steps}"
        );
    }
}

// Shapes the probe does not measure keep main's behavior: a read-on since the open (BC reads the cursor row then too, which is not
// modeled), OK, OpenEdit, a list with OnClosePage, the part of a host.
#[test]
fn unmeasured_shapes_keep_mains_behavior() {
    let mut b = built();
    assert_eq!(close(&mut b, 30, &"N".repeat(19)), ("49|".to_string(), false));
    assumptions::clear_hits();
    assert_eq!(on_day(&mut b, "ListOk", 30), "");
    assert_eq!(on_day(&mut b, "EditListClose", 30), "");
    assert_eq!(on_day(&mut b, "OnCloseListClose", 30), "closed;");
    assert_eq!(text(call(&mut b, "PartClose", vec![])), "");
    assert!(!assumptions::take_hits().contains(&Assumption::ListCloseReadsCursorRowAfterOpen));
}

// The list with its own OnQueryClosePage and OnClosePage reads the cursor row before both
// (corpus-pr2038:"LT PnF Find List Moves"/WD_DayCloseList_NoMove_Close, `R30;Q;C;`).
#[test]
fn close_reads_the_cursor_row_before_the_close_triggers() {
    let mut b = built();
    assumptions::clear_hits();
    assert_eq!(on_day(&mut b, "CloseListClose", 30), "R30;Q;C;");
    assert!(assumptions::take_hits().contains(&Assumption::ListCloseReadsCursorRowAfterOpen));
}

// Calls and bodies the cells do not have keep main's Close, which reads nothing (review of PR 10507, round 2): a RunObject
// action whose target opens and closes, an OnAfterGetRecord that reads xRec, a control bound to an expression that logs.
#[test]
fn unmeasured_calls_and_bodies_keep_mains_close() {
    let mut b = built();
    assumptions::clear_hits();
    assert_eq!(on_day(&mut b, "RunObjectClose", 30), "T;|");
    assert_eq!(on_day(&mut b, "XRecListClose", 30), "");
    assert_eq!(on_day(&mut b, "ExprListClose", 30), "");
    assert!(!assumptions::take_hits().contains(&Assumption::ListCloseReadsCursorRowAfterOpen));
}

// The count of moves is no shape (CLAUDE.md rule 3; review of PR 10507, round 3): Close reads the cursor row after 15 and after
// 16 Next and Previous pairs, more calls than the page's call list keeps.
#[test]
fn close_reads_the_cursor_row_after_more_calls_than_are_kept() {
    let mut b = built();
    for pairs in [15, 16] {
        assert_eq!(
            close(&mut b, 30, &"NP".repeat(pairs)),
            ("30|R30;".to_string(), true),
            "{pairs} pairs"
        );
    }
}

// A call on the list that is no move and no value read keeps main's Close, though the page, its code and its rows are the cells'
// (review of PR 10507, round 3): the call history alone decides.
#[test]
fn a_call_that_is_no_move_keeps_mains_close() {
    let mut b = built();
    assumptions::clear_hits();
    assert_eq!(on_day(&mut b, "EditableClose", 30), "");
    assert!(!assumptions::take_hits().contains(&Assumption::ListCloseReadsCursorRowAfterOpen));
}

// A log whose entries are a Text[1024] is not the cells' log: Close keeps main's behavior and adds nothing, with room in the log
// and with the log full, where an Add would raise (review of PR 10507, round 3).
#[test]
fn a_bounded_log_keeps_mains_close() {
    let mut b = built();
    assumptions::clear_hits();
    let short =
        |b: &mut Built, full: bool| text(call(b, "ShortLogClose", vec![Value::Integer(30), Value::Boolean(full)]));
    assert_eq!(short(&mut b, false), "");
    assert_eq!(short(&mut b, true), "1024");
    assert!(!assumptions::take_hits().contains(&Assumption::ListCloseReadsCursorRowAfterOpen));
}

// The page's log and the walker's are two codeunits of one name in two namespaces, each its own SingleInstance: not the cells'
// one shared log (corpus-pr2038:"LT PnF Find List Moves"/WD_DayCloseList_NoMove_Close). Close keeps main's behavior: the
// walker's log stays empty and the page's holds the close triggers (review of PR 10507, round 4).
#[test]
fn a_page_log_apart_from_the_walkers_keeps_mains_close() {
    let mut b = built();
    assumptions::clear_hits();
    assert_eq!(on_day(&mut b, "SplitCloseListClose", 30), "|Q;C;");
    assert!(!assumptions::take_hits().contains(&Assumption::ListCloseReadsCursorRowAfterOpen));
}

// The walker of corpus PR 2155 (49f798a02) differs from the cells' walker of corpus PR 2046 by ErrorIfAt and its globals, and with no error
// armed (SetDays ends it) its Read reads what the old one did: Close reads the cursor row before the close triggers
// (corpus:"LT PnF Find List Moves"/WD_DayCloseList_NoMove_Close, PnF06FindListMoves.al of 49f798a02 :3275, `R30;Q;C;`).
#[test]
fn close_reads_the_cursor_row_over_the_walker_with_error_arming() {
    let mut b = built();
    assumptions::clear_hits();
    assert_eq!(on_day(&mut b, "ErrWalkerCloseListClose", 30), "R30;Q;C;");
    assert!(assumptions::take_hits().contains(&Assumption::ListCloseReadsCursorRowAfterOpen));
}

// The walker of corpus PR 2185 (72917b68a, in the pin 0c7dc97e66, not yet pinned) adds the kind 13 branch `Row.Get(-7)` to ErrorIfAt: with
// no error armed the same cell reads the same (PnF06FindListMoves.al:8250 to 8256, the cell :3274, `R30;Q;C;`).
#[test]
fn close_reads_the_cursor_row_over_the_walker_with_the_get_error_kind() {
    let mut b = built();
    assumptions::clear_hits();
    assert_eq!(on_day(&mut b, "Err13WalkerCloseListClose", 30), "R30;Q;C;");
    assert!(assumptions::take_hits().contains(&Assumption::ListCloseReadsCursorRowAfterOpen));
}

// Any error armed with SetErrorAt (here n = 99, which the close read would only count) keeps main's answer: no armed cell is
// measured (open cell for a probe writer), Close keeps reading nothing as on main.
#[test]
fn an_armed_walker_keeps_mains_close() {
    let mut b = built();
    assumptions::clear_hits();
    assert_eq!(on_day(&mut b, "ErrWalkerArmedCloseListClose", 30), "Q;C;");
    assert!(!assumptions::take_hits().contains(&Assumption::ListCloseReadsCursorRowAfterOpen));
}
