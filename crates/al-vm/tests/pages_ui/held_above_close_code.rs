//! Previous on the top row a list holds after its open read stepped back, on a page whose close runs code (al-runner issue 10469;
//! corpus PR 2038, testpage/PnF06FindListMoves.al writer WD, measured on a local BC of every supported major; assumption
//! list-previous-on-top-held-row-close-code-reads-first). The objects are those of `find_list_first_above_held_rows`.
//!
//! The read Close makes of the cursor row comes before every close trigger (`R10;Q;C;`). A close that OnQueryClosePage vetoes
//! after that read, and close code in a shape no cell measures, are refused. A move on the rows a part holds while its own
//! `CurrPage.Update`, asked from a host control's OnValidate, still waits is refused: BC reads the part again first. The
//! list's own Update from its action or control lands when the trigger returns, and is refused there as on main.

use super::find_list_first_above_held_rows::{SRC, step_up_from_top};
use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::{Built, text};

const MORE: &str = r##"
codeunit 50140 "Close Code Switch"
{
    SingleInstance = true;

    var
        Veto: Boolean;

    procedure SetVeto(NewVeto: Boolean)
    begin
        Veto := NewVeto;
    end;

    procedure GetVeto(): Boolean
    begin
        exit(Veto);
    end;
}

page 50141 "Wide Day List QC"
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
        exit(not Switch.GetVeto());
    end;

    trigger OnClosePage()
    begin
        Log.Add('C');
    end;

    var
        Walker: Codeunit "Wide Day Walker";
        Log: Codeunit "Wide Day Log";
        Switch: Codeunit "Close Code Switch";
        Pos: Date;
}

page 50142 "Wide Day List Plain"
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

pageextension 50143 "Wide Day List Plain Close" extends "Wide Day List Plain"
{
    trigger OnClosePage()
    begin
        Log.Add('XC');
    end;

    var
        Log: Codeunit "Wide Day Log";
}

// The day part with a page extension's OnAfterGetRecord, whose Refill asks Update(true): a refill no probe measures with the
// extension (al-runner issue 10515 serves one Update(false)), so the part's asked refresh still waits after the host control's
// OnValidate.
page 50148 "Wide Day Ask Part"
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
        CurrPage.Update(true);
    end;
}

pageextension 50149 "Wide Day Ask Part Reads" extends "Wide Day Ask Part"
{
    trigger OnAfterGetRecord()
    begin
        Log.Add('XR');
    end;

    var
        Log: Codeunit "Wide Day Log";
}

page 50144 "Wide Day Refill Host"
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
            part(Lines; "Wide Day Ask Part")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.Refill(Rec.Code);
    end;

    trigger OnClosePage()
    begin
        Log.Add('HC');
    end;

    var
        Log: Codeunit "Wide Day Log";
        RefillCode: Code[10];
}

page 50146 "Wide Day List Update"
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
                field("Day No."; Rec."Day No.") { ApplicationArea = All; Editable = false; }
                field(Note; Note)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.Update(false);
                    end;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Refresh)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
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
        Note: Text[30];
}

codeunit 50145 T3
{
    var
        Log: Codeunit "Wide Day Log";
        Walker: Codeunit "Wide Day Walker";
        Switch: Codeunit "Close Code Switch";

    procedure ListQC(Previous: Integer; Veto: Boolean): Text
    var
        List: TestPage "Wide Day List QC";
        Observed: Text;
        i: Integer;
    begin
        Walker.SetDays(60, 30);
        Switch.SetVeto(Veto);
        List.OpenView();
        Log.Take();
        for i := 1 to Previous do
            Observed += Format(List.Previous()) + ',';
        Observed += List."Day No.".Value() + '|' + Log.Take();
        List.Close();
        Switch.SetVeto(false);
        exit(Observed + ' close=' + Log.Take());
    end;

    procedure ListWithExtensionClose(Previous: Integer): Text
    var
        List: TestPage "Wide Day List Plain";
        Observed: Text;
        i: Integer;
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        Log.Take();
        for i := 1 to Previous do
            Observed += Format(List.Previous()) + ',';
        List.Close();
        exit(Observed + ' close=' + Log.Take());
    end;

    procedure RefillHost(Previous: Integer): Text
    var
        HostRow: Record "Wide Day Host";
        Host: TestPage "Wide Day Refill Host";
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
        Page.Run(Page::"Wide Day Refill Host", HostRow);
        Log.Take();
        Host.RefillCode.SetValue('R');
        Observed := Host.Lines."Day No.".Value() + '|' + Log.Take() + ' ';
        for i := 1 to Previous do
            Observed += Format(Host.Lines.Previous()) + ',';
        Observed += Host.Lines."Day No.".Value() + '|' + Log.Take();
        Host.Close();
        exit(Observed + ' close=' + Log.Take());
    end;
    // The list's own CurrPage.Update(false), from its action (OpenView) or from its control's OnValidate (OpenEdit, which SetValue
    // needs), after Moves Previous; then Previous more times.
    procedure ListOwnUpdate(Moves: Integer; FromControl: Boolean; Previous: Integer): Text
    var
        List: TestPage "Wide Day List Update";
        Observed: Text;
        i: Integer;
    begin
        Walker.SetDays(60, 30);
        if FromControl then
            List.OpenEdit()
        else
            List.OpenView();
        Log.Take();
        for i := 1 to Moves do
            Observed += Format(List.Previous()) + ',';
        if FromControl then
            List.Note.SetValue('x')
        else
            List.Refresh.Invoke();
        Observed += List."Day No.".Value() + '|' + Log.Take() + ' ';
        for i := 1 to Previous do
            Observed += Format(List.Previous()) + ',';
        Observed += List."Day No.".Value() + '|' + Log.Take();
        List.Close();
        exit(Observed + ' close=' + Log.Take());
    end;
}
"##;

fn built() -> Built {
    Built::from_source(&format!("{SRC}{MORE}"))
}

fn call(b: &mut Built, routine: &str, args: Vec<Value>) -> Result<Value, Signal> {
    let (oi, ri) = b.routine_in("T3", routine);
    b.call(oi, ri, args).map(|(v, _)| v)
}

fn list_qc(b: &mut Built, previous: i32, veto: bool) -> Result<Value, Signal> {
    call(b, "ListQC", vec![Value::Integer(previous), Value::Boolean(veto)])
}

fn refill_host(b: &mut Built, previous: i32) -> Result<Value, Signal> {
    call(b, "RefillHost", vec![Value::Integer(previous)])
}

// 20 answers Yes, then the 21st No after the step-up from day 10.
fn twenty_one_previous() -> String {
    format!("{}No,", "Yes,".repeat(20))
}

// The list's own OnQueryClosePage and OnClosePage run after the read of the cursor row (WD_DayCloseList_TwentyPrevious_
// ThenPreviousFromTheTopRowHeld_Close `R10;Q;C;`).
#[test]
fn close_reads_the_cursor_row_before_the_close_triggers_of_the_list() {
    let mut b = built();
    assumptions::clear_hits();
    let want = format!("{}10|{} close=R10;Q;C;", twenty_one_previous(), step_up_from_top(10));
    assert_eq!(text(list_qc(&mut b, 21, false)), want);
    assert!(assumptions::take_hits().contains(&Assumption::ListPreviousOnTopHeldRowCloseCodeReadsFirst));
}

// A veto of OnQueryClosePage after the read leaves the page open; what a later close reads is not measured. Refused: by the
// veto, or, when the procedure that holds the list ends first, by the end of its scope.
#[test]
fn a_close_vetoed_after_the_read_is_refused() {
    let mut b = built();
    let r = list_qc(&mut b, 21, true);
    assert!(
        matches!(&r, Err(Signal::Unsupported(m)) if m.contains("OnQueryClosePage refused after Previous on the top row")
            || m.contains("a list left open after Previous on the top row it held")),
        "{r:?}"
    );
}

// A page extension's close trigger on a list is not measured: the Previous that steps up is refused; 20 Previous over the rows
// held keep main's answer.
#[test]
fn a_page_extensions_close_trigger_on_a_list_is_refused() {
    let mut b = built();
    let r = call(&mut b, "ListWithExtensionClose", vec![Value::Integer(21)]);
    assert!(
        matches!(&r, Err(Signal::Unsupported(m)) if m.contains("close runs code in a shape not measured")),
        "{r:?}"
    );
    let r = call(&mut b, "ListWithExtensionClose", vec![Value::Integer(20)]);
    assert_eq!(text(r), format!("{} close=XC;", "Yes,".repeat(20)));
}

// The part's own Update from the host control's OnValidate did not run: BC reads the part again from its cursor row after the
// validation (corpus PR 2007 PartRefillFromHostVariable.al, al-runner PR 10406), so the rows the part held before are not the
// ones it holds. Every move on them is refused, the Previous over a row held as well as the one on the top row held. The part has a
// page extension's OnAfterGetRecord and asks Update(true), a refill that keeps main's path (al-runner issue 10515).
#[test]
fn moves_on_the_rows_a_part_held_before_its_asked_refresh_are_refused() {
    let mut b = built();
    for previous in [1, 21] {
        let r = refill_host(&mut b, previous);
        assert!(
            matches!(&r, Err(Signal::Unsupported(m)) if m.contains("whose CurrPage.Update asked for a refresh that still waits")),
            "{previous}: {r:?}"
        );
    }
}

fn list_own_update(b: &mut Built, moves: i32, from_control: bool, previous: i32) -> Result<Value, Signal> {
    call(
        b,
        "ListOwnUpdate",
        vec![
            Value::Integer(moves),
            Value::Boolean(from_control),
            Value::Integer(previous),
        ],
    )
}

// The list's own CurrPage.Update, from its action or from its control's OnValidate, lands when the trigger returns, and that
// refresh of a list whose view fills a window is refused as on main, before any move: the guard for a refresh that still waits
// never fires on the list's own Update.
#[test]
fn the_lists_own_update_is_refused_by_its_refresh_as_on_main() {
    for from_control in [false, true] {
        for moves in [0, 5, 20] {
            let mut b = built();
            let r = list_own_update(&mut b, moves, from_control, 1);
            assert!(
                matches!(&r, Err(Signal::Unsupported(m)) if m == "CurrPage.Update on a list whose view fills a window (not pinned)"),
                "{from_control} {moves}: {r:?}"
            );
        }
    }
}

const ROUTES: &str = r##"
codeunit 50147 "Close Routes"
{
    var
        Log: Codeunit "Wide Day Log";
        Walker: Codeunit "Wide Day Walker";

    procedure OkInvokeOnTheList(): Text
    var
        List: TestPage "Wide Day List QC";
        i: Integer;
    begin
        Walker.SetDays(60, 30);
        List.OpenView();
        for i := 1 to 21 do
            List.Previous();
        Log.Take();
        List.OK().Invoke();
        exit(Log.Take());
    end;

    procedure ListLeftOpenByAProcedure(): Text
    begin
        Walker.SetDays(60, 30);
        WalkLeftOpen();
        exit(Log.Take());
    end;

    local procedure WalkLeftOpen()
    var
        List: TestPage "Wide Day List QC";
        i: Integer;
    begin
        List.OpenView();
        for i := 1 to 21 do
            List.Previous();
        Log.Take();
    end;
}
"##;

fn route(routine: &str) -> Result<Value, Signal> {
    let mut b = Built::from_source(&format!("{SRC}{MORE}{ROUTES}"));
    let (oi, ri) = b.routine_in("Close Routes", routine);
    b.call(oi, ri, vec![]).map(|(v, _)| v)
}

// OK().Invoke() on the list closes with OK, as Close() does (corpus PR 2038
// WD_DayCloseList_TwentyPrevious_ThenPreviousFromTheTopRowHeld_OkInvoke `R10;Q;C;`).
#[test]
fn ok_invoked_on_the_list_reads_the_cursor_row_before_the_close_triggers() {
    assert_eq!(text(route("OkInvokeOnTheList")), "R10;Q;C;");
}

// BC closes a list a procedure leaves open when the procedure ends, reading the cursor row first (corpus PR 2038
// WD_DayCloseList_TwentyPrevious_ThenPreviousFromTheTopRowHeld_LeftOpen `R10;Q;C;`). This runtime does not close it: refused.
#[test]
fn a_list_a_procedure_leaves_open_is_refused() {
    let r = route("ListLeftOpenByAProcedure");
    assert!(
        matches!(&r, Err(Signal::Unsupported(m)) if m.contains("a list left open after Previous on the top row it held")),
        "{r:?}"
    );
}
