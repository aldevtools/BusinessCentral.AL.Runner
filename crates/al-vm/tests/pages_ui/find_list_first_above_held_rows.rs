//! `First` on a list or part with OnFindRecord, OnNextRecord and OnAfterGetRecord but no OnAfterGetCurrRecord whose open read
//! stepped back from a full first window over 20 rows above it and stopped there (al-runner issue 9957; open corpus PR,
//! testpage/PnF06FindListMoves.al writer WD, measured on a local BC of the newest supported major; assumptions
//! list-first-above-held-rows and list-open-full-window-rows-before). The fixture is the probe's: rows on every day 1 to N,
//! the first read on a given day.
//!
//! The open read asks OnNextRecord(-1) no more once it holds 20 rows above. First reads the row the cursor stands on, reads the
//! top row it holds and steps up with OnNextRecord(-1), reading each row, until that answers 0; it then stands on the first row.
//! Close then reads nothing. Every move after First is refused: Close would then read the row the cursor stands on, which is not
//! modeled.

use al_builtins::assumptions::{self, Assumption};
use al_testkit::{Built, text};

const SRC: &str = r##"table 50110 "Wide Day Row"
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

// The open read on day 30 of 60, as BC 29 reads it (PnF06FindListMoves.al WD_DayList_OpensOnDayThirty_StepsBackTwentyRows): 20 rows
// forward, the first row again, then 20 rows back, and no OnNextRecord(-1) after the 20th.
const OPEN: &str = "30|F(=><)=Y:30;R30;N(1)=1:31;R31;N(1)=1:32;R32;N(1)=1:33;R33;N(1)=1:34;R34;N(1)=1:35;R35;N(1)=1:36;R36;N(1)=1:37;R37;N(1)=1:38;R38;N(1)=1:39;R39;N(1)=1:40;R40;N(1)=1:41;R41;N(1)=1:42;R42;N(1)=1:43;R43;N(1)=1:44;R44;N(1)=1:45;R45;N(1)=1:46;R46;N(1)=1:47;R47;N(1)=1:48;R48;N(1)=1:49;R49;R30;N(-1)=-1:29;R29;N(-1)=-1:28;R28;N(-1)=-1:27;R27;N(-1)=-1:26;R26;N(-1)=-1:25;R25;N(-1)=-1:24;R24;N(-1)=-1:23;R23;N(-1)=-1:22;R22;N(-1)=-1:21;R21;N(-1)=-1:20;R20;N(-1)=-1:19;R19;N(-1)=-1:18;R18;N(-1)=-1:17;R17;N(-1)=-1:16;R16;N(-1)=-1:15;R15;N(-1)=-1:14;R14;N(-1)=-1:13;R13;N(-1)=-1:12;R12;N(-1)=-1:11;R11;N(-1)=-1:10;R10;";

// The reads of First from the row the list stands on, as BC 29 reads them (WD_DayList_OpensOnDayThirty_First_StepsUpToDayOne
// spells out `step_up(30, 10)`).
fn step_up(stands_on: u32, top_held: u32) -> String {
    let mut log = format!("R{stands_on};R{top_held};");
    for day in (1..top_held).rev() {
        log += &format!("N(-1)=-1:{day};R{day};");
    }
    log + "N(-1)=0:1;"
}

// Pinned for a page of its own (AiListOrderTests.al:1197 PageRun_RecordOnThirtiethOfSixty_Nav); a part marks the assumption.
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

#[test]
fn first_steps_up_over_as_many_rows_as_the_probe_measures() {
    let mut b = Built::from_source(SRC);
    assert_eq!(
        text(b.run_in("T", "List100First")),
        format!("F=Yes|1|{} close=", step_up(60, 40))
    );
    assert_eq!(
        text(b.run_in("T", "List1000First")),
        format!("F=Yes|1|{} close=", step_up(600, 580))
    );
}

#[test]
fn a_part_of_a_list_plus_host_steps_up_the_same_way() {
    let mut b = Built::from_source(SRC);
    assert_eq!(
        text(b.run_in("T", "PartFirst")),
        format!("Yes|1|{} close=", step_up(30, 10))
    );
}

// Not measured: a walk longer than the probe's longest (579 rows above the top row held), First with the cursor on the top row
// held (after 20 Previous), and the other moves from the open.
#[test]
fn a_longer_walk_and_the_other_moves_from_the_open_are_refused() {
    let mut b = Built::from_source(SRC);
    for routine in [
        "List1001First",
        "ListTwentyPreviousThenFirst",
        "ListLast",
        "ListGoToKey",
    ] {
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
