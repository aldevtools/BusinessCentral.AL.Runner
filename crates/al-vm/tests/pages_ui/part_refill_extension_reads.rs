//! The refill of a ListPart whose one page extension adds OnAfterGetRecord, after its host control's OnValidate asked the part's
//! `CurrPage.Update(false)` (al-runner issue 10515; corpus PR 2038 testpage/PnF06FindListMoves.al writer WD, merged as effc1f4,
//! probe PRs 2064 and 2117; assumption part-refill-with-extension-reads). The objects are those of `find_list_first_above_held_rows`
//! with a page extension of the part and a host whose control refills it.
//!
//! The part reads its rows again as without the extension, the extension's OnAfterGetRecord (`XR`) after each read, also when
//! `=>` or both finds find nothing (probe PR 2117). A route, an ask or an extension shape the probes do not measure keeps main's
//! path: the part is not read again.

use super::find_list_first_above_held_rows::SRC;
use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::{Built, text};

pub(super) const MORE: &str = r##"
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
                // Three asks: no refill measures them, so the part's refresh is left waiting.
                field(ThriceCode; ThriceCode)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(ThriceCode);
                        CurrPage.Lines.Page.Refill(ThriceCode);
                        CurrPage.Lines.Page.Refill(ThriceCode);
                    end;
                }
            }
            part(Lines; "Wide Day Part")
            {
                ApplicationArea = All;
            }
        }
    }

    // Asks mode 0 (the cells): one Update(false) of the part; 1: two; 2: one Update(true) and no Refill; 3: no ask.
    trigger OnAfterGetRecord()
    begin
        case Asks.Mode() of
            0:
                CurrPage.Lines.Page.Refill(Rec.Code);
            1:
                begin
                    CurrPage.Lines.Page.Refill(Rec.Code);
                    CurrPage.Lines.Page.Refill(Rec.Code);
                end;
            2:
                CurrPage.Lines.Page.Update(true);
        end;
    end;

    var
        Asks: Codeunit "Wide Day Asks";
        RefillCode: Code[10];
        ThriceCode: Code[10];
}

codeunit 50167 "Wide Day Asks"
{
    SingleInstance = true;

    var
        AsksMode: Integer;

    procedure SetMode(NewMode: Integer)
    begin
        AsksMode := NewMode;
    end;

    procedure Mode(): Integer
    begin
        exit(AsksMode);
    end;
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

    // The host's Next by OpenEdit after the refill, its OnAfterGetRecord asking the part's Update as Asks mode Mode says; mode 3
    // asks nothing in the Next, a SetValue of ThriceCode before it left the part's refresh waiting.
    procedure HostNextAsks(Mode: Integer): Text
    var
        HostRow: Record "Wide Day Host";
        Host: TestPage "Wide Day Ext Refill Host";
        Asks: Codeunit "Wide Day Asks";
        Observed: Text;
        Moved: Boolean;
    begin
        Seed(HostRow);
        HostRow.Reset();
        Asks.SetMode(0);
        Host.OpenEdit();
        Host.RefillCode.SetValue('R');
        if Mode = 3 then
            Host.ThriceCode.SetValue('T');
        Asks.SetMode(Mode);
        Log.Take();
        Moved := Host.Next();
        Observed := Format(Moved) + '|' + Host.Code.Value() + '|' + Host.Lines."Day No.".Value() + '|' + Log.Take();
        Host.Close();
        Asks.SetMode(0);
        exit(Observed + ' close=' + Log.Take());
    end;

    // The refill of the part whose OnFindRecord finds nothing from the SetValue on.
    procedure RefillGone(): Text
    var
        HostRow: Record "Wide Day Host";
        Host: TestPage "Wide Day Gone Host";
        Observed: Text;
    begin
        Seed(HostRow);
        Host.OpenEdit();
        Log.Take();
        Gone.SetGone(true);
        Host.RefillCode.SetValue('R');
        Observed := Host.Lines."Day No.".Value() + '|' + Log.Take();
        Host.Close();
        Gone.SetGone(false);
        exit(Observed + ' close=' + Log.Take());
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

// `=>` and `=><` both find nothing: the part shows no row as without the extension, XR after the read of the row it stood on,
// and its host's close reads nothing (probe PR 2117 WD_DayReadHost_OpenEdit_Refill_NoFindFinds_Close).
#[test]
fn a_refill_whose_finds_both_find_nothing_shows_no_row() {
    let mut b = built();
    let (oi, ri) = b.routine_in("T5", "RefillGone");
    let r = b.call(oi, ri, vec![]).map(|(v, _)| v);
    assert_eq!(text(r), "|U(R):10;R30;XR; close=");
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

// The host's Next after the refill refills the part only when its OnAfterGetRecord asked exactly one Update(false) of the part
// in that Next, as in the cells (probe PR 2064 WD_DayReadHost_OpenEdit_Refill_ThenHostNext_Close, `SetLength`): two
// Update(false), one Update(true), or no ask in the Next with a refresh left waiting from before it keep main's path.
#[test]
fn a_host_next_whose_asks_no_cell_measures_keeps_mains_path() {
    for mode in 1..=3 {
        let mut b = built();
        assumptions::clear_hits();
        let (oi, ri) = b.routine_in("T5", "HostNextAsks");
        let observed = text(b.call(oi, ri, vec![Value::Integer(mode)]).map(|(v, _)| v));
        let moved = observed.split(" close=").next().unwrap_or_default();
        assert!(moved.starts_with("Yes|B|"), "{mode}: {observed}");
        assert!(!moved.contains("F(=>)"), "{mode}: {observed}");
    }
}

// A `modify` block of the extension on a control of the part is not measured, whether its property is new to the control (an
// added literal, `Style`) or replaces one it states (`ApplicationArea`): main's path, the part is not read again.
#[test]
fn an_extension_that_modifies_a_control_of_the_part_keeps_mains_path() {
    for prop in ["Style = Strong;", "ApplicationArea = Basic;"] {
        let modify = format!(
            "    layout\n    {{\n        modify(\"Day No.\") {{ {prop} }}\n    }}\n\n    trigger OnAfterGetRecord()\n    begin\n        Log.Add('XR');"
        );
        let more = MORE.replacen(
            "    trigger OnAfterGetRecord()\n    begin\n        Log.Add('XR');",
            &modify,
            1,
        );
        assert_ne!(more, MORE);
        let mut b = Built::from_source(&format!("{SRC}{more}"));
        assumptions::clear_hits();
        let observed = text(refill(&mut b, 1, 60));
        assert!(observed.starts_with("30|U(R):10;"), "{prop}: {observed}");
        assert!(!observed.contains("F(=>)"), "{prop}: {observed}");
        assert!(
            !assumptions::take_hits().contains(&Assumption::PartRefillWithExtensionReads),
            "{prop}"
        );
    }
}
