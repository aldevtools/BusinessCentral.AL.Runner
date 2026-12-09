//! The refill of a ListPart whose one page extension adds OnAfterGetRecord, after its host control's OnValidate asked the part's
//! `CurrPage.Update(false)` (al-runner issue 10515; corpus PR 2038 testpage/PnF06FindListMoves.al writer WD, merged as effc1f4,
//! and probe PR 2064; assumption part-refill-with-extension-reads). The objects are those of `find_list_first_above_held_rows`
//! with a page extension of the part and a host whose control refills it.
//!
//! The part reads its rows again as without the extension, the extension's OnAfterGetRecord (`XR`) after each read. A `=>` that
//! finds nothing is refused. A route, an ask or an extension shape the probes do not measure keeps main's path: the part is not
//! read again.

use super::find_list_first_above_held_rows::SRC;
use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::{Built, text};

const MORE: &str = r##"
pageextension 50160 "Wide Day Part Reads" extends "Wide Day Part"
{
    trigger OnAfterGetRecord()
    begin
        Log.Add('XR');
    end;

    var
        Log: Codeunit "Wide Day Log";
}

page 50161 "Wide Day Ext Refill Host"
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
                field(RefillCode; RefillCode)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(RefillCode);
                    end;
                }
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

    var
        RefillCode: Code[10];
}

codeunit 50162 T5
{
    var
        Log: Codeunit "Wide Day Log";
        Walker: Codeunit "Wide Day Walker";

    local procedure Seed(var HostRow: Record "Wide Day Host")
    begin
        Walker.SetDays(60, 30);
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        HostRow.Code := 'B';
        HostRow.Insert();
        HostRow.SetRange(Code, 'A');
    end;

    // Route 1: trapped at Page.Run(Id, Rec); 2: OpenView. LastDayNo: the last day the walker serves from the SetValue on.
    procedure Refill(Route: Integer; LastDayNo: Integer): Text
    var
        HostRow: Record "Wide Day Host";
        Host: TestPage "Wide Day Ext Refill Host";
        Observed: Text;
    begin
        Seed(HostRow);
        if Route = 1 then begin
            Host.Trap();
            Page.Run(Page::"Wide Day Ext Refill Host", HostRow);
        end else
            Host.OpenView();
        Log.Take();
        Walker.SetDays(LastDayNo, 30);
        Host.RefillCode.SetValue('R');
        Observed := Host.Lines."Day No.".Value() + '|' + Log.Take();
        Host.Close();
        exit(Observed + ' close=' + Log.Take());
    end;

    // The host shows rows A and B, opened on A by Route (1: trapped at Page.Run(Id, Rec); 2: OpenEdit); after the refill the
    // host moves (1: Next onto B; 2: Last onto B), and its OnAfterGetRecord asks the part's Update(false) again.
    procedure HostMove(Route: Integer; Move: Integer): Text
    var
        HostRow: Record "Wide Day Host";
        Host: TestPage "Wide Day Ext Refill Host";
        Observed: Text;
        Moved: Boolean;
    begin
        Seed(HostRow);
        HostRow.Reset();
        HostRow.Get('A');
        if Route = 1 then begin
            Host.Trap();
            Page.Run(Page::"Wide Day Ext Refill Host", HostRow);
        end else
            Host.OpenEdit();
        Host.RefillCode.SetValue('R');
        Log.Take();
        if Move = 1 then
            Moved := Host.Next()
        else
            Moved := Host.Last();
        Observed := Format(Moved) + '|' + Host.Code.Value() + '|' + Host.Lines."Day No.".Value() + '|' + Log.Take();
        Host.Close();
        exit(Observed + ' close=' + Log.Take());
    end;

    // The refill of the part whose OnFindRecord finds nothing from the SetValue on.
    procedure RefillGone(): Text
    var
        HostRow: Record "Wide Day Host";
        Host: TestPage "Wide Day Gone Host";
    begin
        Seed(HostRow);
        Host.OpenEdit();
        Gone.SetGone(true);
        Host.RefillCode.SetValue('R');
        Host.Close();
        Gone.SetGone(false);
        exit(Log.Take());
    end;

    var
        Gone: Codeunit "Wide Day Gone";
}

codeunit 50163 "Wide Day Gone"
{
    SingleInstance = true;

    var
        IsGone: Boolean;

    procedure SetGone(NewGone: Boolean)
    begin
        IsGone := NewGone;
    end;

    procedure Gone(): Boolean
    begin
        exit(IsGone);
    end;
}

page 50164 "Wide Day Gone Part"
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
        if Gone.Gone() then
            exit(false);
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
        Gone: Codeunit "Wide Day Gone";
        Pos: Date;

    procedure Refill(HostCode: Code[10])
    begin
        Walker.LogRefill(HostCode, Pos);
        Rec.DeleteAll();
        CurrPage.Update(false);
    end;
}

pageextension 50165 "Wide Day Gone Part Reads" extends "Wide Day Gone Part"
{
    trigger OnAfterGetRecord()
    begin
        Log.Add('XR');
    end;

    var
        Log: Codeunit "Wide Day Log";
}

page 50166 "Wide Day Gone Host"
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
                field(RefillCode; RefillCode)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(RefillCode);
                    end;
                }
            }
            part(Lines; "Wide Day Gone Part")
            {
                ApplicationArea = All;
            }
        }
    }

    var
        RefillCode: Code[10];
}
"##;

fn built() -> Built {
    Built::from_source(&format!("{SRC}{MORE}"))
}

fn refill(b: &mut Built, route: i32, last_day: i32) -> Result<Value, Signal> {
    let (oi, ri) = b.routine_in("T5", "Refill");
    b.call(oi, ri, vec![Value::Integer(route), Value::Integer(last_day)])
        .map(|(v, _)| v)
}

// The refill of corpus PR 2038 WD_DayReadHost_Trap_Refill_ThenTwentyOnePrevious_Close with XR after each read (WD_WithExtReads of
// WD_RefillLog('R', '')), and the close read of probe PR 2064 WD_DayReadHost_Trap_Refill_NoMove_Close (`R30;XR;`).
fn refill_log() -> String {
    let mut log = String::from("U(R):10;R30;XR;F(=>)=Y:30;R30;XR;");
    for day in 31..=49 {
        log += &format!("N(1)=1:{day};R{day};XR;");
    }
    log += "R30;XR;";
    for day in (10..=29).rev() {
        log += &format!("N(-1)=-1:{day};R{day};XR;");
    }
    log
}

#[test]
fn a_part_with_an_extensions_on_after_get_record_refills_with_it_after_each_read() {
    let mut b = built();
    assumptions::clear_hits();
    assert_eq!(
        text(refill(&mut b, 1, 60)),
        format!("30|{} close=R30;XR;", refill_log())
    );
    let hits = assumptions::take_hits();
    assert!(hits.contains(&Assumption::PartRefillWithExtensionReads), "{hits:?}");
    assert!(hits.contains(&Assumption::PartRefillFromHostVariable), "{hits:?}");
}

// A `=>` that finds nothing (the walker serves days 1 to 29 from the SetValue on): the part asks `=><` as without the
// extension, finds day 29 and reads back from it, XR after each read (probe PR 2064
// WD_DayReadHost_RunModal_Refill_FindForwardFindsNothing_Ok, the Trap route of the same reads).
#[test]
fn a_find_forward_that_finds_nothing_refills_from_the_row_find_back_finds() {
    let mut b = built();
    let mut log = String::from("U(R):10;R30;XR;F(=>)=N:30;F(=><)=Y:29;R29;XR;N(1)=0:29;");
    for day in (9..=28).rev() {
        log += &format!("N(-1)=-1:{day};R{day};XR;");
    }
    assert_eq!(text(refill(&mut b, 1, 29)), format!("29|{log} close=R29;XR;"));
}

// `=>` and `=><` both find nothing: no probe measures it with the extension's OnAfterGetRecord. Refused.
#[test]
fn a_refill_whose_finds_both_find_nothing_is_refused() {
    let mut b = built();
    let (oi, ri) = b.routine_in("T5", "RefillGone");
    let r = b.call(oi, ri, vec![]).map(|(v, _)| v);
    assert!(
        matches!(&r, Err(Signal::Unsupported(m)) if m.contains("whose OnFindRecord('=>') and OnFindRecord('=><') find nothing")),
        "{r:?}"
    );
}

fn host_move(b: &mut Built, route: i32, mv: i32) -> Result<Value, Signal> {
    let (oi, ri) = b.routine_in("T5", "HostMove");
    b.call(oi, ri, vec![Value::Integer(route), Value::Integer(mv)])
        .map(|(v, _)| v)
}

// The host's own Next by OpenEdit after the refill: its OnAfterGetRecord asks the part's Update(false) again, and the part
// reads again as after the SetValue, XR after each read (probe PR 2064 WD_DayReadHost_OpenEdit_Refill_ThenHostNext_Close).
#[test]
fn the_hosts_next_after_the_refill_reads_the_part_again_with_the_extension() {
    let mut b = built();
    let again = refill_log().replacen("U(R):10;", "U(B):10;", 1);
    assert_eq!(text(host_move(&mut b, 2, 1)), format!("Yes|B|30|{again} close=R30;XR;"));
}

// Host moves the probes do not measure after the refill keep main's path for the extension part as for the plain one: the
// host's Last by OpenEdit, and its Next on the Trap route. Neither refuses, and neither reads the part as a refill.
#[test]
fn unmeasured_host_moves_after_the_refill_keep_mains_path() {
    for (route, mv) in [(2, 2), (1, 1)] {
        let mut b = built();
        let observed = text(host_move(&mut b, route, mv));
        let moved = observed.split(" close=").next().unwrap_or_default();
        assert!(moved.starts_with("Yes|B|"), "{route}/{mv}: {observed}");
        assert!(!moved.contains("F(=>)"), "{route}/{mv}: {observed}");
    }
}

// OpenView is not a route the probes measure with the extension: main's path, the part is not read again and its asked
// refresh still waits.
#[test]
fn a_host_opened_by_open_view_keeps_mains_path() {
    let mut b = built();
    assumptions::clear_hits();
    let observed = text(refill(&mut b, 2, 60));
    assert!(observed.starts_with("30|U(R):10;"), "{observed}");
    assert!(!observed.contains("F(=>)"), "{observed}");
    assert!(!assumptions::take_hits().contains(&Assumption::PartRefillWithExtensionReads));
}
