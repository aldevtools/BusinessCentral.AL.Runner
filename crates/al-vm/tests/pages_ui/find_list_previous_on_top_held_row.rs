//! `Previous` on the top row a list or part holds after its open read stepped back from a full first window over 20 rows above it
//! (al-runner issue 10338; open corpus PR, corpus:"LT PnF Find List Moves" writer WD, measured on a local BC of every supported
//! major; assumption list-previous-on-top-held-row-steps-up). The objects are those of `find_list_first_above_held_rows`.
//!
//! Previous on the top row held answers false and leaves the cursor there, but steps up as First does from that row: it reads the
//! row unless the page read it last, then OnNextRecord(-1) and the read of each row until that answers 0. Previous, Next and First
//! over the rows then held read nothing, and Previous on the first row answers false and reads nothing. Close then reads the row
//! the cursor stands on, unless it stands on the first row. After a step back that reached the first row, Previous there answers
//! false and reads nothing, and after a read-on Close then reads that row. A page that read rows again since, or holds an unsaved
//! row, refuses at Close.

use super::find_list_first_above_held_rows::{SRC, quiet, read_on, step_up_from_top};
use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::{Built, text};

const MORE: &str = r##"
page 50115 "Wide Day List Closing"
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

page 50116 "Wide Day List Editable"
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

codeunit 50121 T2
{
    var
        Log: Codeunit "Wide Day Log";
        Walker: Codeunit "Wide Day Walker";

    procedure Walk(LastDayNo: Integer; StartDayNo: Integer; Steps: Text): Text
    var
        List: TestPage "Wide Day List";
        Observed: Text;
        Moved: Boolean;
        i: Integer;
    begin
        Walker.SetDays(LastDayNo, StartDayNo);
        Log.Take();
        List.OpenView();
        Log.Take();
        for i := 1 to StrLen(Steps) do begin
            case Steps[i] of
                'F':
                    Moved := List.First();
                'N':
                    Moved := List.Next();
                'P':
                    Moved := List.Previous();
                'L':
                    Moved := List.Last();
            end;
            Observed += Format(Steps[i]) + '=' + Format(Moved) + '|' + List."Day No.".Value() + '|' + Log.Take() + ' ';
        end;
        List.Close();
        exit(Observed + 'close=' + Log.Take());
    end;

    procedure PartWalk(Steps: Text): Text
    var
        HostRow: Record "Wide Day Host";
        Host: TestPage "Wide Day Host";
        Observed: Text;
        Moved: Boolean;
        i: Integer;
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
        for i := 1 to StrLen(Steps) do begin
            if Steps[i] = 'N' then
                Moved := Host.Lines.Next()
            else
                Moved := Host.Lines.Previous();
            Observed += Format(Steps[i]) + '=' + Format(Moved) + '|' + Host.Lines."Day No.".Value() + '|' + Log.Take() + ' ';
        end;
        Host.Close();
        exit(Observed + 'close=' + Log.Take());
    end;

    procedure ClosingListPrevious(Steps: Integer): Text
    var
        List: TestPage "Wide Day List Closing";
        Observed: Text;
        i: Integer;
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        Log.Take();
        for i := 1 to Steps do
            Observed += Format(List.Previous()) + ',';
        List.Close();
        exit(Observed + 'close=' + Log.Take());
    end;

    procedure SetValueAfterTheStepUp(): Text
    var
        List: TestPage "Wide Day List Editable";
        i: Integer;
    begin
        Walker.SetDays(60, 30);
        List.OpenEdit();
        for i := 1 to 21 do
            List.Previous();
        List."Day No.".SetValue(77);
        List.Close();
        exit(Log.Take());
    end;

    procedure PartHostPreviousAfterTheStepUp(StartDayNo: Integer): Text
    var
        HostRow: Record "Wide Day Host";
        Host: TestPage "Wide Day Host";
        Observed: Text;
        i: Integer;
    begin
        Walker.SetDays(60, StartDayNo);
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        Host.Trap();
        Page.Run(Page::"Wide Day Host", HostRow);
        for i := 1 to 21 do
            Host.Lines.Previous();
        Log.Take();
        Observed := Format(Host.Previous()) + '|' + Log.Take() + '|' + Host.Lines."Day No.".Value() + '|';
        Host.Close();
        exit(Observed + 'close=' + Log.Take());
    end;
}
"##;

fn built() -> Built {
    Built::from_source(&format!("{SRC}{MORE}"))
}

fn call(b: &mut Built, routine: &str, args: Vec<Value>) -> Result<Value, Signal> {
    let (oi, ri) = b.routine_in("T2", routine);
    b.call(oi, ri, args).map(|(v, _)| v)
}

fn try_walk(b: &mut Built, last_day: i32, start_day: i32, steps: &str) -> Result<Value, Signal> {
    let args = vec![
        Value::Integer(last_day),
        Value::Integer(start_day),
        Value::Text(steps.to_string().into()),
    ];
    call(b, "Walk", args)
}

fn walk(b: &mut Built, last_day: i32, start_day: i32, steps: &str) -> String {
    text(try_walk(b, last_day, start_day, steps))
}

fn part_walk(b: &mut Built, steps: &str) -> String {
    text(call(b, "PartWalk", vec![Value::Text(steps.to_string().into())]))
}

fn closing_list(b: &mut Built, steps: i32) -> Result<Value, Signal> {
    call(b, "ClosingListPrevious", vec![Value::Integer(steps)])
}

fn previous(count: usize) -> String {
    "P".repeat(count)
}

// The 20 Previous from day 30 to day 10, the top row held, each reading nothing.
fn to_the_top() -> String {
    quiet('P', 29, 10)
}

// The issue's shape: 20 Previous, then Previous on day 10 answers No, steps up and stays; Close reads day 10
// (WD_DayList_TwentyPrevious_ThenPreviousFromTheTopRowHeld_Close; the part, WD_DayHost_Trap_PartTwentyPrevious_..._Close).
#[test]
fn previous_on_the_top_row_held_answers_false_steps_up_and_close_reads_the_cursor_row() {
    let mut b = built();
    assumptions::clear_hits();
    let want = format!("{}P=No|10|{} close=R10;", to_the_top(), step_up_from_top(10));
    assert_eq!(walk(&mut b, 60, 30, &previous(21)), want);
    assert!(assumptions::take_hits().contains(&Assumption::ListPreviousOnTopHeldRowStepsUp));
    assert_eq!(part_walk(&mut b, &previous(21)), want);
}

// After the step-up the rows held start at day 1: Previous, Next and First over them read nothing, Previous on day 1 answers No and
// reads nothing, and Close reads the cursor row unless it stands on day 1 (WD_DayList_TwentyPrevious_ThenPreviousFromTheTopRowHeld
// `PPNP` close `R9;`, _ThenPreviousAndFirst, _ThenPreviousToDayOne; the part, WD_DayHost_Trap_PartTwentyPrevious_...).
#[test]
fn moves_after_the_step_up_read_nothing_and_close_reads_the_cursor_row_unless_on_day_one() {
    let mut b = built();
    let up = format!("{}P=No|10|{} ", to_the_top(), step_up_from_top(10));
    let want = format!("{up}P=Yes|9| N=Yes|10| P=Yes|9| close=R9;");
    assert_eq!(walk(&mut b, 60, 30, &format!("{}PNP", previous(21))), want);
    assert_eq!(part_walk(&mut b, &format!("{}PNP", previous(21))), want);
    let want = format!("{up}F=Yes|1| close=");
    assert_eq!(walk(&mut b, 60, 30, &format!("{}F", previous(21))), want);
    let want = format!("{up}{}P=No|1| close=", quiet('P', 9, 1));
    assert_eq!(walk(&mut b, 60, 30, &previous(31)), want);
}

// One row above the top row held (opened on day 22): the step-up reads it; no row above (day 21): it asks OnNextRecord(-1) once,
// and Previous then answers No and reads nothing; Close reads nothing on day 1. After an open whose step back reached day 1 (day
// 15), Previous on day 1 answers No and reads nothing (WD_DayList_OpensOnDayTwentyTwo_..., _TwentyOne_..., _Fifteen_...).
#[test]
fn the_step_up_over_one_row_and_no_row_and_previous_after_a_step_back_to_the_first_row() {
    let mut b = built();
    let want = format!("{}P=No|2|{} P=Yes|1| close=", quiet('P', 21, 2), step_up_from_top(2));
    assert_eq!(walk(&mut b, 60, 22, &previous(22)), want);
    let want = format!("{}P=No|1|N(-1)=0:1; P=No|1| close=", quiet('P', 20, 1));
    assert_eq!(walk(&mut b, 60, 21, &previous(22)), want);
    let want = format!("{}P=No|1| P=No|1| close=", quiet('P', 14, 1));
    assert_eq!(walk(&mut b, 60, 15, &previous(16)), want);
}

// After a read-on the page last read another row: Previous on the top row held reads it first, and so does First there
// (WD_DayList_NineteenNext_ThirtyNinePrevious_ThenPreviousFromTheTopRowHeld `R10;N(-1)=-1:9;...`, close `R11;` after Next;
// WD_DayList_NineteenNext_ThirtyNinePrevious_ThenFirstFromTheTopRowHeld).
#[test]
fn after_a_read_on_previous_and_first_on_the_top_row_held_read_it_first() {
    let mut b = built();
    let back = format!(
        "{}N=Yes|49|{} {}",
        quiet('N', 31, 48),
        read_on(49, 60),
        quiet('P', 48, 10)
    );
    let steps = format!("{}{}", "N".repeat(19), previous(39));
    let want = format!("{back}P=No|10|R10;{} N=Yes|11| close=R11;", step_up_from_top(10));
    let got = walk(&mut b, 60, 30, &format!("{steps}PN"));
    assert_eq!(got, want);
    let want = format!("{back}F=Yes|1|R10;{} close=", step_up_from_top(10));
    assert_eq!(walk(&mut b, 60, 30, &format!("{steps}F")), want);
}

// With no row above (opened on day 21), the step-up leaves the cursor on day 1: First there answers Yes and reads nothing, also
// after one more Previous, and Close reads nothing (WD_DayList_OpensOnDayTwentyOne_TwentyPrevious_ThenPreviousAndFirst_NoRowAbove,
// _ThenPreviousTwiceAndFirst_NoRowAbove).
#[test]
fn first_after_the_step_up_over_no_row_stays_on_day_one_and_reads_nothing() {
    let mut b = built();
    let up = format!("{}P=No|1|N(-1)=0:1; ", quiet('P', 20, 1));
    assert_eq!(
        walk(&mut b, 60, 21, &format!("{}F", previous(21))),
        format!("{up}F=Yes|1| close=")
    );
    assert_eq!(
        walk(&mut b, 60, 21, &format!("{}F", previous(22))),
        format!("{up}P=No|1| F=Yes|1| close=")
    );
}

// After an open whose step back reached day 1 (day 15), 19 Next read on below the rows held and 33 Previous go back to day 1
// reading nothing; Previous there answers No and reads nothing, twice, but Close then reads day 1: the page read day 54 last
// (WD_DayList_OpensOnDayFifteen_NineteenNext_ThirtyThreePrevious_ThenPreviousTwice `PNo:1[],PNo:1[],`, close `R1;`).
#[test]
fn after_a_read_on_previous_on_the_first_row_reads_nothing_and_close_reads_it() {
    let mut b = built();
    let steps = format!("{}{}PP", "N".repeat(19), previous(33));
    let want = format!(
        "{}N=Yes|34|{} {}P=No|1| P=No|1| close=R1;",
        quiet('N', 16, 33),
        read_on(34, 60),
        quiet('P', 33, 1)
    );
    assert_eq!(walk(&mut b, 60, 15, &steps), want);
}

// A page that holds an unsaved row after the step-up, or read rows again since (the host moved and its OnAfterGetRecord refilled
// the part), is not in a measured state: Close refuses rather than read a row the step-up left.
#[test]
fn close_after_the_step_up_refuses_with_an_unsaved_row_or_after_rows_read_again() {
    let mut b = built();
    let r = call(&mut b, "SetValueAfterTheStepUp", vec![]);
    assert!(
        matches!(&r, Err(Signal::Unsupported(m)) if m.contains("top row held, with an unsaved row")),
        "{r:?}"
    );
    for start_day in [21, 30] {
        let r = call(
            &mut b,
            "PartHostPreviousAfterTheStepUp",
            vec![Value::Integer(start_day)],
        );
        assert!(
            matches!(&r, Err(Signal::Unsupported(m)) if m.contains("top row held, which read rows again since")),
            "day {start_day}: {r:?}"
        );
    }
}

// Not measured after the step-up: Next onto the last row held (a read-on) and Last. Refused. On a list with its own OnClosePage,
// Close reads the cursor row before the trigger runs (al-runner issue 10469, WD_DayCloseList_TwentyPrevious_
// ThenPreviousFromTheTopRowHeld_Close `R10;Q;C;`; `held_above_close_code` holds the other close code).
#[test]
fn unmeasured_moves_after_the_step_up_are_refused_and_close_reads_before_the_close_trigger() {
    let mut b = built();
    for steps in [
        format!("{}{}", previous(21), "N".repeat(39)),
        format!("{}L", previous(21)),
    ] {
        let r = try_walk(&mut b, 60, 30, &steps);
        assert!(matches!(r, Err(Signal::Unsupported(_))), "{steps}: {r:?}");
    }
    let want = format!("{}No,close={}R10;closed;", "Yes,".repeat(20), step_up_from_top(10));
    assert_eq!(text(closing_list(&mut b, 21)), want);
    assert_eq!(text(closing_list(&mut b, 20)), "Yes,".repeat(20) + "close=closed;");
}
