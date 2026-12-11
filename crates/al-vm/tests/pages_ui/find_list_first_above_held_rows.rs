//! `First` on a list or part with OnFindRecord, OnNextRecord and OnAfterGetRecord but no OnAfterGetCurrRecord whose open read
//! stepped back from a full first window over 20 rows above it and stopped there (al-runner issue 9957; open corpus PR,
//! corpus:"LT PnF Find List Moves" writer WD, measured on a local BC of the newest supported major; assumptions
//! list-first-above-held-rows and list-open-full-window-rows-before). The fixture is the probe's: rows on every day 1 to N,
//! the first read on a given day.
//!
//! The open read asks OnNextRecord(-1) no more once it holds 20 rows above. First reads the row the cursor stands on, reads the
//! top row it holds and steps up with OnNextRecord(-1), reading each row, until that answers 0; it then stands on the first row.
//! Close then reads nothing. Every move after First is refused: Close would then read the row the cursor stands on, which is not
//! modeled.

use al_builtins::assumptions::{self, Assumption};
use al_testkit::{Built, text};

pub(crate) const SRC: &str = r##"table 50110 "Wide Day Row"
{
    TableType = Temporary;

    fields
    {
        field(1; Day; Date) { }
        field(2; "Day No."; Integer) { }
    }

    keys
    {
        key(PK; Day) { Clustered = true; }
    }
}

table 50111 "Wide Day Host"
{
    fields
    {
        field(1; Code; Code[10]) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

codeunit 50110 "Wide Day Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Entries;
        Entries := '';
        exit(Result);
    end;
}

codeunit 50111 "Wide Day Walker"
{
    SingleInstance = true;

    var
        Log: Codeunit "Wide Day Log";
        LastDayNo: Integer;
        StartDayNo: Integer;

    procedure SetDays(NewLastDayNo: Integer; NewStartDayNo: Integer)
    begin
        LastDayNo := NewLastDayNo;
        StartDayNo := NewStartDayNo;
    end;

    procedure DayNo(Day: Date): Integer
    begin
        if Day = 0D then
            exit(0);
        exit(Day - 20291231D);
    end;

    local procedure FirstDay(): Date
    begin
        exit(20300101D);
    end;

    local procedure LastDay(): Date
    begin
        exit(20291231D + LastDayNo);
    end;

    local procedure StartDay(): Date
    begin
        exit(20291231D + StartDayNo);
    end;

    procedure Find(var Row: Record "Wide Day Row" temporary; var Pos: Date; Which: Text): Boolean
    var
        i: Integer;
        Found: Boolean;
    begin
        if Pos = 0D then
            Pos := StartDay();
        for i := 1 to StrLen(Which) do
            if not Found then
                case Which[i] of
                    '=':
                        Found := (Pos >= FirstDay()) and (Pos <= LastDay());
                    '>':
                        if Pos < LastDay() then begin
                            Pos := Pos + 1;
                            Found := true;
                        end;
                    '<':
                        if Pos > FirstDay() then begin
                            Pos := Pos - 1;
                            Found := true;
                        end;
                    '-':
                        begin
                            Pos := FirstDay();
                            Found := true;
                        end;
                    '+':
                        begin
                            Pos := LastDay();
                            Found := true;
                        end;
                end;
        if Found then
            Fill(Row, Pos);
        Log.Add('F(' + Which + ')=' + YesNo(Found) + ':' + Format(DayNo(Pos)));
        exit(Found);
    end;

    procedure Next(var Row: Record "Wide Day Row" temporary; var Pos: Date; Steps: Integer): Integer
    var
        Target: Date;
        Result: Integer;
    begin
        if Row.Day <> Pos then
            Pos := Row.Day;
        Target := Pos + Steps;
        if Target < FirstDay() then
            Target := FirstDay();
        if Target > LastDay() then
            Target := LastDay();
        Result := Target - Pos;
        if Result <> 0 then begin
            Pos := Target;
            Fill(Row, Pos);
        end;
        Log.Add('N(' + Format(Steps) + ')=' + Format(Result) + ':' + Format(DayNo(Pos)));
        exit(Result);
    end;

    procedure Read(var Row: Record "Wide Day Row" temporary; var Pos: Date)
    begin
        Pos := Row.Day;
        Log.Add('R' + Format(DayNo(Row.Day)));
    end;

    procedure LogRefill(HostCode: Code[10]; Pos: Date)
    begin
        Log.Add('U(' + HostCode + '):' + Format(DayNo(Pos)));
    end;

    local procedure Fill(var Row: Record "Wide Day Row" temporary; Day: Date)
    begin
        if not Row.Get(Day) then begin
            Row.Init();
            Row.Day := Day;
            Row."Day No." := DayNo(Day);
            Row.Insert();
        end;
    end;

    local procedure YesNo(Value: Boolean): Text
    begin
        if Value then
            exit('Y');
        exit('N');
    end;
}

page 50112 "Wide Day List"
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

    var
        Walker: Codeunit "Wide Day Walker";
        Pos: Date;
}

page 50113 "Wide Day Part"
{
    PageType = ListPart;
    SourceTable = "Wide Day Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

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

    procedure Refill(HostCode: Code[10])
    begin
        Walker.LogRefill(HostCode, Pos);
        Rec.DeleteAll();
        CurrPage.Update(false);
    end;
}

page 50114 "Wide Day Host"
{
    PageType = ListPlus;
    SourceTable = "Wide Day Host";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Code; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "Wide Day Part")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(Rec.Code);
    end;
}

codeunit 50120 T
{
    var
        Log: Codeunit "Wide Day Log";
        Walker: Codeunit "Wide Day Walker";

    procedure ListOpen(): Text
    var
        List: TestPage "Wide Day List";
        Observed: Text;
    begin
        Walker.SetDays(60, 30);
        Log.Take();
        List.OpenView();
        Observed := List."Day No.".Value() + '|' + Log.Take();
        List.Close();
        exit(Observed);
    end;

    procedure ListFirst(): Text
    begin
        exit(Moves(60, 30, 'F'));
    end;

    procedure ListNextFirst(): Text
    begin
        exit(Moves(60, 30, 'NF'));
    end;

    procedure ListPreviousFirst(): Text
    begin
        exit(Moves(60, 30, 'PF'));
    end;

    procedure ListFirstNextPrevious(): Text
    begin
        exit(Moves(60, 30, 'FNP'));
    end;

    procedure ListFirstNext(): Text
    begin
        exit(Moves(60, 30, 'FN'));
    end;

    procedure List100First(): Text
    begin
        exit(Moves(100, 60, 'F'));
    end;

    procedure List1000First(): Text
    begin
        exit(Moves(1000, 600, 'F'));
    end;

    procedure List1001First(): Text
    begin
        exit(Moves(1001, 601, 'F'));
    end;

    procedure ListLast(): Text
    begin
        exit(Moves(60, 30, 'L'));
    end;

    procedure ListFirstLast(): Text
    begin
        exit(Moves(60, 30, 'FL'));
    end;

    procedure ListFirstFirst(): Text
    begin
        exit(Moves(60, 30, 'FF'));
    end;

    procedure ListTwentyPreviousThenFirst(): Text
    begin
        exit(Moves(60, 30, 'PPPPPPPPPPPPPPPPPPPPF'));
    end;

    procedure ListNineteenPreviousThenFirst(): Text
    begin
        exit(Moves(60, 30, 'PPPPPPPPPPPPPPPPPPPF'));
    end;

    procedure ListNineteenNextThenFirst(): Text
    begin
        exit(Moves(60, 30, 'NNNNNNNNNNNNNNNNNNNF'));
    end;

    procedure ListTwentyOneNextOfSixty(): Text
    begin
        exit(Moves(60, 30, 'NNNNNNNNNNNNNNNNNNNNN'));
    end;

    procedure ListTwentyOneNextOfHundred(): Text
    begin
        exit(Moves(100, 30, 'NNNNNNNNNNNNNNNNNNNNN'));
    end;

    procedure ListThirtyOneNextOfSixty(): Text
    begin
        exit(Moves(60, 30, 'NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN'));
    end;

    procedure ListFortyNextOfHundred(): Text
    begin
        exit(Moves(100, 30, 'NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN'));
    end;

    procedure ListTwentyNextThenFirst(): Text
    begin
        exit(Moves(60, 30, 'NNNNNNNNNNNNNNNNNNNNF'));
    end;

    procedure ListTwentyFiveNextThenFirst(): Text
    begin
        exit(Moves(60, 30, 'NNNNNNNNNNNNNNNNNNNNNNNNNF'));
    end;

    procedure ListOpenEditTwentyOneNext(): Text
    var
        List: TestPage "Wide Day List";
        Observed: Text;
        i: Integer;
    begin
        Walker.SetDays(60, 30);
        Log.Take();
        List.OpenEdit();
        Log.Take();
        for i := 1 to 21 do
            Observed += 'N=' + Format(List.Next()) + '|' + List."Day No.".Value() + '|' + Log.Take() + ' ';
        List.Close();
        exit(Observed + 'close=' + Log.Take());
    end;

    procedure ListOpenOnDay21First(): Text
    begin
        exit(Moves(60, 21, 'F'));
    end;

    procedure ListOpenOnDay22First(): Text
    begin
        exit(Moves(60, 22, 'F'));
    end;

    procedure ListOpenOnDay23First(): Text
    begin
        exit(Moves(60, 23, 'F'));
    end;

    // Moves is a sequence of F (First), N (Next), P (Previous) and L (Last) after the open; returns what each move answered and
    // read, then what Close read.
    local procedure Moves(LastDayNo: Integer; StartDayNo: Integer; Steps: Text): Text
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

    procedure ListGoToKey()
    var
        Row: Record "Wide Day Row" temporary;
        List: TestPage "Wide Day List";
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        Row.Day := 20300102D;
        List.GoToRecord(Row);
    end;

    procedure PartOpen(): Text
    var
        HostRow: Record "Wide Day Host";
        Host: TestPage "Wide Day Host";
        Observed: Text;
    begin
        Walker.SetDays(60, 30);
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Log.Take();
        HostRow.SetRange(Code, 'A');
        Host.Trap();
        Page.Run(Page::"Wide Day Host", HostRow);
        Observed := Host.Lines."Day No.".Value() + '|' + Log.Take();
        Host.Close();
        exit(Observed);
    end;

    procedure PartTwentyPreviousThenFirst(): Text
    var
        HostRow: Record "Wide Day Host";
        Host: TestPage "Wide Day Host";
        Observed: Text;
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
        for i := 1 to 20 do
            Observed += Format(Host.Lines.Previous()) + ',';
        Observed += '|' + Host.Lines."Day No.".Value() + '|' + Log.Take();
        Observed += ' ' + Format(Host.Lines.First()) + '|' + Host.Lines."Day No.".Value() + '|' + Log.Take();
        Host.Close();
        exit(Observed + ' close=' + Log.Take());
    end;

    procedure ListFortyOneNextOfSixtyNine(): Text
    begin
        exit(Moves(69, 30, 'NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN'));
    end;

    procedure ListTwentyNextOfFortyNine(): Text
    begin
        exit(Moves(49, 30, 'NNNNNNNNNNNNNNNNNNNN'));
    end;

    procedure PartFortyOneNextOfSixtyNine(): Text
    begin
        exit(PartMoves(69, 'NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN'));
    end;

    procedure PartTwentyNextOfFortyNine(): Text
    begin
        exit(PartMoves(49, 'NNNNNNNNNNNNNNNNNNNN'));
    end;

    procedure ListNineteenNextThenThreePrevious(): Text
    begin
        exit(Moves(60, 30, 'NNNNNNNNNNNNNNNNNNNPPP'));
    end;

    procedure PartThirtyOneNextOfSixty(): Text
    begin
        exit(PartMoves(60, 'NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN'));
    end;

    procedure PartNineteenNextThenThreePrevious(): Text
    begin
        exit(PartMoves(60, 'NNNNNNNNNNNNNNNNNNNPPP'));
    end;

    procedure PartFortyNextOfHundred(): Text
    begin
        exit(PartMoves(100, 'NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN'));
    end;

    // The part of the host behind Trap (row A of two), opened on day 30 of LastDayNo; Steps as in Moves (N and P only).
    local procedure PartMoves(LastDayNo: Integer; Steps: Text): Text
    var
        HostRow: Record "Wide Day Host";
        Host: TestPage "Wide Day Host";
        Observed: Text;
        Moved: Boolean;
        i: Integer;
    begin
        Walker.SetDays(LastDayNo, 30);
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

    procedure PartFirst(): Text
    var
        HostRow: Record "Wide Day Host";
        Host: TestPage "Wide Day Host";
        Observed: Text;
    begin
        Walker.SetDays(60, 30);
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        Log.Take();
        HostRow.SetRange(Code, 'A');
        Host.Trap();
        Page.Run(Page::"Wide Day Host", HostRow);
        Log.Take();
        Observed := Format(Host.Lines.First()) + '|' + Host.Lines."Day No.".Value() + '|' + Log.Take();
        Host.Close();
        exit(Observed + ' close=' + Log.Take());
    end;
}
"##;

// The open read on day 30 of 60, as BC 29 reads it (corpus:"LT PnF Find List Moves" WD_DayList_OpensOnDayThirty_StepsBackTwentyRows): 20 rows
// forward, the first row again, then 20 rows back, and no OnNextRecord(-1) after the 20th.
const OPEN: &str = "30|F(=><)=Y:30;R30;N(1)=1:31;R31;N(1)=1:32;R32;N(1)=1:33;R33;N(1)=1:34;R34;N(1)=1:35;R35;N(1)=1:36;R36;N(1)=1:37;R37;N(1)=1:38;R38;N(1)=1:39;R39;N(1)=1:40;R40;N(1)=1:41;R41;N(1)=1:42;R42;N(1)=1:43;R43;N(1)=1:44;R44;N(1)=1:45;R45;N(1)=1:46;R46;N(1)=1:47;R47;N(1)=1:48;R48;N(1)=1:49;R49;R30;N(-1)=-1:29;R29;N(-1)=-1:28;R28;N(-1)=-1:27;R27;N(-1)=-1:26;R26;N(-1)=-1:25;R25;N(-1)=-1:24;R24;N(-1)=-1:23;R23;N(-1)=-1:22;R22;N(-1)=-1:21;R21;N(-1)=-1:20;R20;N(-1)=-1:19;R19;N(-1)=-1:18;R18;N(-1)=-1:17;R17;N(-1)=-1:16;R16;N(-1)=-1:15;R15;N(-1)=-1:14;R14;N(-1)=-1:13;R13;N(-1)=-1:12;R12;N(-1)=-1:11;R11;N(-1)=-1:10;R10;";

// The reads of First from the row the list stands on, as BC 29 reads them (WD_DayList_OpensOnDayThirty_First_StepsUpToDayOne
// spells out `step_up(30, 10)`).
fn step_up(stands_on: u32, top_held: u32) -> String {
    format!("R{stands_on};R{top_held};{}", step_up_from_top(top_held))
}

// The step-up alone from the top row held: what First reads with the cursor on that row (WD_StepUpFromTopLog).
pub(crate) fn step_up_from_top(top_held: u32) -> String {
    let mut log = String::new();
    for day in (1..top_held).rev() {
        log += &format!("N(-1)=-1:{day};R{day};");
    }
    log + "N(-1)=0:1;"
}

// `count` moves of `step` ('P' or 'N') from day 30 over rows held, each reading nothing, as `Moves` writes them.
fn moves_over_held_rows(step: char, count: u32) -> String {
    (1..=count)
        .map(|i| format!("{step}=Yes|{}| ", if step == 'P' { 30 - i } else { 30 + i }))
        .collect()
}

// Pinned for a page of its own (corpus:"LT AI List Paging Order"/PageRun_RecordOnThirtiethOfSixty_Nav PageRun_RecordOnThirtiethOfSixty_Nav); a part marks the assumption.
#[test]
fn the_open_read_asks_nothing_after_the_twentieth_row_above() {
    let mut b = Built::from_source(SRC);
    assumptions::clear_hits();
    assert_eq!(text(b.run_in("T", "ListOpen")), OPEN);
    assert!(!assumptions::take_hits().contains(&Assumption::ListOpenFullWindowRowsBefore));
    assert_eq!(text(b.run_in("T", "PartOpen")), format!("30|U(A):0;{}", &OPEN[3..]));
    assert!(assumptions::take_hits().contains(&Assumption::ListOpenFullWindowRowsBefore));
}

#[test]
fn first_reads_the_row_it_stands_on_the_top_row_held_and_steps_up_to_the_first_row() {
    let mut b = Built::from_source(SRC);
    assumptions::clear_hits();
    let want = format!("F=Yes|1|{} close=", step_up(30, 10));
    assert_eq!(text(b.run_in("T", "ListFirst")), want);
    assert!(assumptions::take_hits().contains(&Assumption::ListFirstAboveHeldRows));
}

#[test]
fn first_after_next_or_previous_reads_the_row_the_cursor_moved_to_first() {
    let mut b = Built::from_source(SRC);
    let want = format!("N=Yes|31| F=Yes|1|{} close=", step_up(31, 10));
    assert_eq!(text(b.run_in("T", "ListNextFirst")), want);
    let want = format!("P=Yes|29| F=Yes|1|{} close=", step_up(29, 10));
    assert_eq!(text(b.run_in("T", "ListPreviousFirst")), want);
}

// Every length of the step-up: 1 and 2 rows above the top row held (corpus PR 1823's follow-up probe,
// WD_DayList_OpensOnDayTwentyTwo_First_OneRowAboveTheTopRowHeld, _TwentyThree_First_TwoRowsAboveTheTopRowHeld), 39 and 579 rows
// (WD_DayList_OpensOnDaySixtyOfHundred_First_StepsUpThirtyNineRows, WD_DayList_OpensOnDay600OfThousand_First_StepsUp579Rows), and
// longer: BC has no cap (a local run walked 9,979 rows the same way).
#[test]
fn first_steps_up_over_every_number_of_rows_above_the_top_row_held() {
    let mut b = Built::from_source(SRC);
    for (start, want) in [(22, step_up(22, 2)), (23, step_up(23, 3))] {
        let got = b.run_in("T", &format!("ListOpenOnDay{start}First"));
        assert_eq!(text(got), format!("F=Yes|1|{want} close="), "day {start}");
    }
    assert_eq!(
        text(b.run_in("T", "List100First")),
        format!("F=Yes|1|{} close=", step_up(60, 40))
    );
    assert_eq!(
        text(b.run_in("T", "List1000First")),
        format!("F=Yes|1|{} close=", step_up(600, 580))
    );
    assert_eq!(
        text(b.run_in("T", "List1001First")),
        format!("F=Yes|1|{} close=", step_up(601, 581))
    );
}

// The cursor on the row below the top row held reads as elsewhere (WD_DayList_NineteenPreviousThenFirst_FromTheRowBelowTheTopRowHeld);
// on the top row held First reads neither the cursor row nor the top row and steps up at once, on a list and on a part
// (WD_DayList_TwentyPreviousThenFirst_FromTheTopRowHeld, WD_DayHost_Trap_PartTwentyPreviousThenFirst_FromTheTopRowHeld).
#[test]
fn first_from_the_top_row_held_steps_up_at_once() {
    let mut b = Built::from_source(SRC);
    let want = format!("{}F=Yes|1|{} close=", moves_over_held_rows('P', 19), step_up(11, 10));
    assert_eq!(text(b.run_in("T", "ListNineteenPreviousThenFirst")), want);
    let want = format!(
        "{}F=Yes|1|{} close=",
        moves_over_held_rows('P', 20),
        step_up_from_top(10)
    );
    assert_eq!(text(b.run_in("T", "ListTwentyPreviousThenFirst")), want);
    let want = format!("{}|10| Yes|1|{} close=", "Yes,".repeat(20), step_up_from_top(10));
    assert_eq!(text(b.run_in("T", "PartTwentyPreviousThenFirst")), want);
}

#[test]
fn a_part_of_a_list_plus_host_steps_up_the_same_way() {
    let mut b = Built::from_source(SRC);
    assert_eq!(
        text(b.run_in("T", "PartFirst")),
        format!("Yes|1|{} close=", step_up(30, 10))
    );
}

// The read-on of Next onto the last row held: the row above it and that row again, then OnNextRecord(1) and the read of each row
// until it answers 0 or a window of 20 new rows is read (`read_on(49, 60)` over 60 days ends `N(1)=0:60;`, over 100 days it stops
// after R69, over 69 days too: OnNextRecord(1) is asked no more after the 20th row, so `read_on(69, 69)` is `R68;R69;N(1)=0:69;`).
pub(crate) fn read_on(last_held: u32, last_day: u32) -> String {
    let mut log = format!("R{};R{last_held};", last_held - 1);
    let end = last_day.min(last_held + 20);
    for day in last_held + 1..=end {
        log += &format!("N(1)=1:{day};R{day};");
    }
    if last_day < last_held + 20 {
        log += &format!("N(1)=0:{last_day};");
    }
    log
}

// Next onto the last row held reads on; the Next steps before and after it read nothing (corpus PR 1899
// WD_DayList_OpensOnDayThirtyOfSixty_NextStepByStep, _OfHundred_NextStepByStep `49[R48;R49;N(1)=1:50;...]`). First from there reads
// as from any row held (WD_DayList_NineteenNextThenFirst_FromTheLastRowHeld). Close after the Next steps reads the cursor row on BC
// (`close` = `R51;`), which is not modeled, so only the walk is compared here.
#[test]
fn next_onto_the_last_row_held_reads_on() {
    let mut b = Built::from_source(SRC);
    let walk = |last_day: u32| -> String {
        let mut w = moves_over_held_rows('N', 18);
        w += &format!("N=Yes|49|{} ", read_on(49, last_day));
        w + "N=Yes|50| N=Yes|51| close="
    };
    for (routine, last_day) in [("ListTwentyOneNextOfSixty", 60), ("ListTwentyOneNextOfHundred", 100)] {
        let got = text(b.run_in("T", routine));
        assert_eq!(
            got.split_once("close=").map(|(w, _)| w.to_string() + "close="),
            Some(walk(last_day)),
            "{routine}"
        );
    }
    let want = format!(
        "{}N=Yes|49|{} F=Yes|1|{} close=",
        moves_over_held_rows('N', 18),
        read_on(49, 60),
        step_up(49, 10)
    );
    assert_eq!(text(b.run_in("T", "ListNineteenNextThenFirst")), want);
}

// Moves that each moved one day and read nothing, from day `from` to day `to`, as `Moves` writes them.
pub(crate) fn quiet(step: char, from: u32, to: u32) -> String {
    let days: Vec<u32> = if from <= to {
        (from..=to).collect()
    } else {
        (to..=from).rev().collect()
    };
    days.iter().map(|d| format!("{step}=Yes|{d}| ")).collect()
}

// The walk without what Close reads: Close reads the cursor row on BC after a read-on, which is not modeled.
fn walk(got: String) -> String {
    got.split_once("close=").map(|(w, _)| w.to_string()).unwrap_or(got)
}

// Next onto the last row held reads on each time the rows held end there: over 100 days the Next onto day 69 reads on again,
// days 70 to 89. Once a read-on reached the last day (OnNextRecord(1) answered 0), the Next onto it reads nothing and Next on it
// answers No and reads nothing. Previous after the read-on reads nothing. The part of the host behind Trap and the list opened by
// OpenEdit read the same (corpus PR 1911 corpus:"LT PnF Find List Moves"
// WD_DayList_OfHundred_NineteenNext_ThenNextOntoTheLastRowHeldAgain_ReadsOnAgain,
// WD_DayList_OfSixty_NineteenNext_ThenNextToTheLastDay_ReadsNothing, WD_DayList_NineteenNext_ThenPreviousStepByStep_ReadsNothing,
// WD_DayHost_Trap_PartNextToTheLastDay, WD_DayHost_Trap_PartNineteenNext_ThenPreviousStepByStep,
// WD_DayHost_Trap_PartOfHundred_NextOntoTheLastRowHeldTwice, WD_DayList_OpenEdit_NextStepByStep).
#[test]
fn next_reads_on_again_and_previous_after_the_read_on_reads_nothing_on_a_list_and_a_part() {
    let mut b = Built::from_source(SRC);
    let to_the_end = format!(
        "{}N=Yes|49|{} {}N=No|60| ",
        quiet('N', 31, 48),
        read_on(49, 60),
        quiet('N', 50, 60)
    );
    let twice = format!(
        "{}N=Yes|49|{} {}N=Yes|69|{} N=Yes|70| ",
        quiet('N', 31, 48),
        read_on(49, 100),
        quiet('N', 50, 68),
        read_on(69, 100)
    );
    let back = format!(
        "{}N=Yes|49|{} {}",
        quiet('N', 31, 48),
        read_on(49, 60),
        quiet('P', 48, 46)
    );
    for (routine, want) in [
        ("ListThirtyOneNextOfSixty", &to_the_end),
        ("PartThirtyOneNextOfSixty", &to_the_end),
        ("ListFortyNextOfHundred", &twice),
        ("PartFortyNextOfHundred", &twice),
        ("ListNineteenNextThenThreePrevious", &back),
        ("PartNineteenNextThenThreePrevious", &back),
    ] {
        assert_eq!(walk(text(b.run_in("T", routine))), *want, "{routine}");
    }
    let want = format!(
        "{}N=Yes|49|{} N=Yes|50| N=Yes|51| ",
        quiet('N', 31, 48),
        read_on(49, 60)
    );
    assert_eq!(walk(text(b.run_in("T", "ListOpenEditTwentyOneNext"))), want);
}

// A read-on of exactly 20 rows up to the last day (days 1 to 69) does not ask OnNextRecord(1) again, so the Next onto day 69, again
// the last row held, reads on once more and reads no row; Next on day 69 then answers false and reads nothing. The same after an
// open whose first window ends on the last day (days 1 to 49). The list and the part behind Trap read the same (corpus PR 1916
// WD_DayList_OfSixtyNine_ReadOnOfExactlyTwentyRowsToTheLastDay, WD_DayHost_Trap_PartOfSixtyNine_ReadOnOfExactlyTwentyRowsToTheLastDay,
// WD_DayList_OfFortyNine_NextOntoTheLastDayHeld, WD_DayHost_Trap_PartOfFortyNine_NextOntoTheLastDayHeld).
#[test]
fn a_read_on_that_ends_on_the_last_day_without_answering_0_reads_on_once_more() {
    let mut b = Built::from_source(SRC);
    let sixty_nine = format!(
        "{}N=Yes|49|{} {}N=Yes|69|{} N=No|69| N=No|69| ",
        quiet('N', 31, 48),
        read_on(49, 69),
        quiet('N', 50, 68),
        read_on(69, 69)
    );
    let forty_nine = format!("{}N=Yes|49|{} N=No|49| ", quiet('N', 31, 48), read_on(49, 49));
    for (routine, want) in [
        ("ListFortyOneNextOfSixtyNine", &sixty_nine),
        ("PartFortyOneNextOfSixtyNine", &sixty_nine),
        ("ListTwentyNextOfFortyNine", &forty_nine),
        ("PartTwentyNextOfFortyNine", &forty_nine),
    ] {
        assert_eq!(walk(text(b.run_in("T", routine))), *want, "{routine}");
    }
}

// First from a row the read-on read reads that row and the top row held and steps up, as from day 30; Close then reads nothing
// (WD_DayList_TwentyNextThenFirst_FromARowTheReadOnRead, WD_DayList_TwentyFiveNextThenFirst_FromARowTheReadOnRead).
#[test]
fn first_from_a_row_the_read_on_read_steps_up_from_the_top_row_held() {
    let mut b = Built::from_source(SRC);
    for (routine, next, stands_on) in [
        ("ListTwentyNextThenFirst", 20, 50),
        ("ListTwentyFiveNextThenFirst", 25, 55),
    ] {
        let want = format!(
            "{}N=Yes|49|{} {}F=Yes|1|{} close=",
            quiet('N', 31, 48),
            read_on(49, 60),
            quiet('N', 50, 30 + next),
            step_up(stands_on, 10)
        );
        assert_eq!(text(b.run_in("T", routine)), want, "{routine}");
    }
}

// First with no row above the top row held reads as elsewhere, but Close then reads the cursor row
// (WD_DayList_OpensOnDayTwentyOne_First_NoRowAboveTheTopRowHeld `close` = `R1;`), which is not modeled: refused. Last and GoToKey
// from the open are not measured.
#[test]
fn first_with_no_row_above_and_the_other_moves_from_the_open_are_refused() {
    let mut b = Built::from_source(SRC);
    for routine in ["ListOpenOnDay21First", "ListLast", "ListGoToKey"] {
        let r = b.run_in("T", routine);
        assert!(
            matches!(r, Err(al_builtins::native::Signal::Unsupported(_))),
            "{routine}: {r:?}"
        );
    }
}

// Next and Previous after First read nothing on BC too, but Close then reads the cursor row when the page read another row last
// (corpus PR 1823 WD_DayList_AfterFirst_Next_CloseReadsTheRow `close` = `R2;`), which is not modeled: every move after First is
// refused.
#[test]
fn every_move_after_first_is_refused() {
    let mut b = Built::from_source(SRC);
    for routine in [
        "ListFirstNext",
        "ListFirstNextPrevious",
        "ListFirstLast",
        "ListFirstFirst",
    ] {
        let r = b.run_in("T", routine);
        assert!(
            matches!(r, Err(al_builtins::native::Signal::Unsupported(_))),
            "{routine}: {r:?}"
        );
    }
}
