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

// A `=>` that finds nothing: the part without an extension then asks `=><` (corpus PR 2007
// RunModal_FindForwardFindsNothing_FindsAsTheOpenRead); with the extension's OnAfterGetRecord that is not measured.
#[test]
fn a_find_that_finds_nothing_in_the_refill_of_a_part_with_an_extension_is_refused() {
    let mut b = built();
    let r = refill(&mut b, 1, 20);
    assert!(
        matches!(&r, Err(Signal::Unsupported(m)) if m.contains("with a page extension's OnAfterGetRecord, whose OnFindRecord('=>') finds nothing")),
        "{r:?}"
    );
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
