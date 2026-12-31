//! The rows a modal Worksheet reads at a header filter with `CurrPage.Update(false)`, at the action after it and when the
//! platform closes it (assumption `list-filter-refresh-opened-row`). Every trace is a cell of corpus PR 3115, named in its test.

use crate::record_copy_reports::{PASS, check, run};

/// The page with all three row triggers. `R3-9` is a run of OnAfterGetRecord, `C` OnAfterGetCurrRecord, `V` and `v` the start
/// and the end of the OnValidate, `A` the action.
pub(crate) const SOURCE: &str = r#"
table 50120 "MSR Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Batch; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 50121 "MSR Log"
{
    SingleInstance = true;

    var
        Trace: Text;
        Expr: Text;
        Pos: Integer;
        Kind: Text;
        FromNo: Integer;
        ToNo: Integer;
        Step: Integer;

    procedure Reset(NewPos: Integer; NewExpr: Text)
    begin
        Trace := '';
        Kind := '';
        Pos := NewPos;
        Expr := NewExpr;
    end;

    procedure Trg(K: Text; No: Integer)
    begin
        if (K = 'R') and (Kind = K) then
            if ((Step = 0) and (Abs(No - ToNo) = 1)) or ((Step <> 0) and (No = ToNo + Step)) then begin
                Step := No - ToNo;
                ToNo := No;
                exit;
            end;
        Flush();
        Kind := K;
        FromNo := No;
        ToNo := No;
        Step := 0;
    end;

    local procedure Flush()
    begin
        if Kind = '' then
            exit;
        Trace += Kind + Format(FromNo);
        if ToNo <> FromNo then
            Trace += '-' + Format(ToNo);
        Trace += ';';
        Kind := '';
    end;

    procedure Add(T: Text)
    begin
        Flush();
        Trace += T + ';';
    end;

    procedure Get(): Text
    begin
        Flush();
        exit(Trace);
    end;

    procedure GetExpr(): Text
    begin
        exit(Expr);
    end;

    procedure GetPos(): Integer
    begin
        exit(Pos);
    end;
}

page 50122 "MSR Sheet"
{
    PageType = Worksheet;
    SourceTable = "MSR Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(SelCtl; Sel)
            {
                trigger OnValidate()
                begin
                    Log.Add('V' + Format(Rec."No."));
                    Rec.SetFilter(Batch, Log.GetExpr());
                    CurrPage.Update(false);
                    Log.Add('v' + Format(Rec."No."));
                end;
            }
            repeater(Lines)
            {
                field(NoCtl; Rec."No.") { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Look)
            {
                trigger OnAction()
                begin
                    Log.Add('A' + Format(Rec."No."));
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Row: Record "MSR Row";
    begin
        Row.FindSet();
        repeat
            Rec := Row;
            Rec.Insert();
        until Row.Next() = 0;
        Rec.Get(Log.GetPos());
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Trg('R', Rec."No.");
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Trg('N', Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Trg('C', Rec."No.");
    end;

    var
        Log: Codeunit "MSR Log";
        Sel: Integer;
}

codeunit 50123 "MSR Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "MSR Log";
        Go: List of [Integer];

    local procedure Reads(Count: Integer; Pos: Integer; Expr: Text; Expected: Text)
    var
        Row: Record "MSR Row";
        I: Integer;
        Trace: Text;
    begin
        for I := 1 to Count do begin
            Row."No." := I;
            Row.Batch := I;
            Row.Insert();
        end;
        Commit();
        Log.Reset(Pos, Expr);
        Page.RunModal(Page::"MSR Sheet");
        Trace := Log.Get();
        Trace := CopyStr(Trace, StrPos(Trace, '|F;'));
        if Trace <> Expected then
            Error('%1', Trace);
    end;

    [ModalPageHandler]
    procedure Sheet(var P: TestPage "MSR Sheet")
    var
        No: Integer;
    begin
        foreach No in Go do
            P.GoToKey(No);
        Log.Add('|F');
        P.SelCtl.SetValue(1);
        Log.Add('|A');
        P.Look.Invoke();
    end;

    [Test]
    [HandlerFunctions('Sheet')]
    procedure GoToKeyThenKept()
    begin
        Go.Add(15);
        Reads(30, 1, '<>7', '|F;R15;V15;v15;R15-30;R15-8;R6-1;|A;R15;R15;A15;R15;R15-30;R15-8;R6-1;R15;');
    end;

    [Test]
    [HandlerFunctions('Sheet')]
    procedure GoToKeyThenKeptNoCloseRead()
    begin
        Go.Add(15);
        Reads(30, 1, '<>7', '|F;R15;V15;v15;R15-30;R15-8;R6-1;|A;R15;R15;A15;R15;R15-30;R15-8;R6-1;');
    end;

    [Test]
    [HandlerFunctions('Sheet')]
    procedure HeldToTheEnd()
    begin
        Go.Add(30);
        Go.Add(1);
        Reads(30, 1, '<>7', '|F;V1;v1;R1-6;R8-21;R1;R21-30;R1;R1;C1;|A;R1;A1;R1;R1-6;R8-21;R1;R21-30;R1;R1;C1;');
    end;

    [Test]
    [HandlerFunctions('Sheet')]
    procedure OneFullLoadFirstRowDropped()
    begin
        Reads(21, 1, '<>1', '|F;V1;v1;R2-21;R2;R2;C2;|A;R2;A2;R2;R2-21;R2;R2;C2;');
    end;

    [Test]
    [HandlerFunctions('Sheet')]
    procedure ThreeLoadsAboveTheLastRow()
    begin
        Reads(42, 42, '..41', '|F;V42;v42;R41-21;R41;R21-1;R41;R1;R41;C41;|A;R41;A41;R41;R41-21;R41;R21-1;R41;R1;R41;C41;');
    end;
}
"#;

/// `SOURCE` with OnAfterGetRecord alone and `InsertAllowed = false`, and the page triggers `extra`.
pub(crate) fn reads_only(extra: &str) -> String {
    let current = "    trigger OnNewRecord(BelowxRec: Boolean)\n    begin\n        Log.Trg('N', Rec.\"No.\");\n    end;\n\n    trigger OnAfterGetCurrRecord()\n    begin\n        Log.Trg('C', Rec.\"No.\");\n    end;\n";
    assert!(SOURCE.contains(current));
    SOURCE.replace(current, extra).replace(
        "    SourceTableTemporary = true;\n",
        "    SourceTableTemporary = true;\n    InsertAllowed = false;\n",
    )
}

/// After a GoToKey the action reads its row twice, not three times, and the platform's close reads the row once more (the
/// case "LT ORB Tests": `F3_WI_G15`).
#[test]
fn the_close_reads_the_row_after_an_action() {
    check(&run(&reads_only(""), "MSR Tests"), &[("GoToKeyThenKept", PASS, true)]);
}

/// A page with OnClosePage has no cell: its close reads nothing, as before the rule.
#[test]
fn a_page_with_a_close_trigger_reads_nothing_at_its_close() {
    let source = reads_only("    trigger OnClosePage()\n    begin\n    end;\n");
    check(
        &run(&source, "MSR Tests"),
        &[("GoToKeyThenKeptNoCloseRead", PASS, true)],
    );
}

/// The page held every row to the end of its view, so the filter and the action load to that end again ("LT ORB Tests": `F3_W_G30_G1`).
#[test]
fn a_page_that_held_its_view_to_the_end_loads_to_the_end() {
    check(&run(SOURCE, "MSR Tests"), &[("HeldToTheEnd", PASS, true)]);
}

/// A view of exactly 20 rows whose first row the page goes to ("LT ORB Tests": `F6_20`): main refuses the action after it.
#[test]
fn a_view_of_one_full_load_answers_the_action() {
    check(&run(SOURCE, "MSR Tests"), &[("OneFullLoadFirstRowDropped", PASS, true)]);
}

/// From the last of 42 rows to row 41: three loads above it at the filter too, the last one of row 1 alone ("LT ORB Tests": `F6_41`).
#[test]
fn a_filter_reads_three_loads_above_the_last_row() {
    check(&run(SOURCE, "MSR Tests"), &[("ThreeLoadsAboveTheLastRow", PASS, true)]);
}
