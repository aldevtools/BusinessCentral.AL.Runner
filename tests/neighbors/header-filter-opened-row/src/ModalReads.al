// The rows a modal Worksheet reads at a header filter, at the action after it and at the platform's close
// (corpus PR 3115, "LT ORB Tests"). Each test fails with its trace when the reads differ from the cell.

table 77454 "HFN Modal Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Batch; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 77454 "HFN Modal Log"
{
    SingleInstance = true;

    var
        Trace: Text;
        Expr: Text;
        OpenExpr: Text;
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

    procedure OpenWith(NewExpr: Text)
    begin
        OpenExpr := NewExpr;
    end;

    procedure GetOpenExpr(): Text
    begin
        exit(OpenExpr);
    end;
}

page 77455 "HFN Modal All"
{
    PageType = Worksheet;
    SourceTable = "HFN Modal Row";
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
        Row: Record "HFN Modal Row";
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
        Log: Codeunit "HFN Modal Log";
        Sel: Integer;
}

page 77456 "HFN Modal Reads"
{
    PageType = Worksheet;
    SourceTable = "HFN Modal Row";
    SourceTableTemporary = true;
    InsertAllowed = false;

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
        Row: Record "HFN Modal Row";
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

    var
        Log: Codeunit "HFN Modal Log";
        Sel: Integer;
}

codeunit 77455 "HFN Modal Read Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "HFN Modal Log";
        Go: List of [Integer];

    local procedure Prepare(Count: Integer; Pos: Integer; Expr: Text)
    var
        Row: Record "HFN Modal Row";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to Count do begin
            Row."No." := I;
            Row.Batch := I;
            Row.Insert();
        end;
        Commit();
        Log.Reset(Pos, Expr);
    end;

    local procedure Check(Expected: Text)
    var
        Trace: Text;
    begin
        Trace := Log.Get();
        Trace := CopyStr(Trace, StrPos(Trace, '|F;'));
        if Trace <> Expected then
            Error('%1', Trace);
    end;

    [ModalPageHandler]
    procedure AllSheet(var P: TestPage "HFN Modal All")
    var
        No: Integer;
    begin
        foreach No in Go do
            P.GoToKey(No);
        Clear(Go);
        Log.Add('|F');
        P.SelCtl.SetValue(1);
        Log.Add('|A');
        P.Look.Invoke();
    end;

    [ModalPageHandler]
    procedure ReadsSheet(var P: TestPage "HFN Modal Reads")
    var
        No: Integer;
    begin
        foreach No in Go do
            P.GoToKey(No);
        Clear(Go);
        Log.Add('|F');
        P.SelCtl.SetValue(1);
        Log.Add('|A');
        P.Look.Invoke();
    end;

    [Test]
    [HandlerFunctions('ReadsSheet')]
    procedure ModalGoToKeyThenKept()
    begin
        Go.Add(15);
        Prepare(30, 1, '<>7');
        Page.RunModal(Page::"HFN Modal Reads");
        Check('|F;R15;V15;v15;R15-30;R15-8;R6-1;|A;R15;R15;A15;R15;R15-30;R15-8;R6-1;R15;');
    end;

    [Test]
    [HandlerFunctions('AllSheet')]
    procedure ModalHeldToTheEnd()
    begin
        Go.Add(30);
        Go.Add(1);
        Prepare(30, 1, '<>7');
        Page.RunModal(Page::"HFN Modal All");
        Check('|F;V1;v1;R1-6;R8-21;R1;R21-30;R1;R1;C1;|A;R1;A1;R1;R1-6;R8-21;R1;R21-30;R1;R1;C1;');
    end;

    [Test]
    [HandlerFunctions('AllSheet')]
    procedure ModalTwentyRowsFirstDropped()
    begin
        Prepare(21, 1, '<>1');
        Page.RunModal(Page::"HFN Modal All");
        Check('|F;V1;v1;R2-21;R2;R2;C2;|A;R2;A2;R2;R2-21;R2;R2;C2;');
    end;

    [Test]
    [HandlerFunctions('AllSheet')]
    procedure ModalThreeLoadsAbove()
    begin
        Prepare(42, 42, '..41');
        Page.RunModal(Page::"HFN Modal All");
        Check('|F;V42;v42;R41-21;R41;R21-1;R41;R1;R41;C41;|A;R41;A41;R41;R41-21;R41;R21-1;R41;R1;R41;C41;');
    end;
}
