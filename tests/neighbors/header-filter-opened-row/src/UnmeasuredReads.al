// Shapes next to the read rule of the opened row. Each test fails with its trace when the reads differ from the expected
// one; differences.tsv names each test whose result differs from main's.

page 77454 "HFN Edge List"
{
    PageType = List;
    SourceTable = "HFN Modal Row";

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
    begin
        Rec.SetFilter(Batch, Log.GetOpenExpr());
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Trg('R', Rec."No.");
    end;

    var
        Log: Codeunit "HFN Modal Log";
        Sel: Integer;
}

page 77457 "HFN Edge New List"
{
    PageType = List;
    SourceTable = "HFN Modal Row";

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
    begin
        Rec.SetFilter(Batch, Log.GetOpenExpr());
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Trg('R', Rec."No.");
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Trg('N', Rec."No.");
    end;

    var
        Log: Codeunit "HFN Modal Log";
        Sel: Integer;
}

page 77458 "HFN Edge Sheet"
{
    PageType = Worksheet;
    SourceTable = "HFN Modal Row";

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
    begin
        Rec.SetFilter(Batch, Log.GetOpenExpr());
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Trg('R', Rec."No.");
    end;

    var
        Log: Codeunit "HFN Modal Log";
        Sel: Integer;
}

codeunit 77456 "HFN Edge Read Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "HFN Modal Log";
        Go: List of [Integer];

    // Batch = "No.", or 1 up to row Cut and 2 after it.
    local procedure Prepare(Count: Integer; Cut: Integer; OpenExpr: Text; Expr: Text)
    var
        Row: Record "HFN Modal Row";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to Count do begin
            Row."No." := I;
            Row.Batch := I;
            if Cut > 0 then
                if I <= Cut then
                    Row.Batch := 1
                else
                    Row.Batch := 2;
            Row.Insert();
        end;
        Commit();
        Log.Reset(1, Expr);
        Log.OpenWith(OpenExpr);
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

    local procedure ReadList(GoTo_: Integer)
    var
        P: TestPage "HFN Edge List";
    begin
        P.OpenEdit();
        P.GoToKey(GoTo_);
        Log.Add('|F');
        P.SelCtl.SetValue(1);
        Log.Add('|A');
        P.Look.Invoke();
    end;

    // 15 rows after the row and 44 above.
    [Test]
    [HandlerFunctions('ReadsSheet')]
    procedure Modal_RowsAfterTheRow()
    begin
        Go.Add(45);
        Prepare(60, 0, '', '<>7');
        Page.RunModal(Page::"HFN Modal Reads");
        Check('|F;R45;V45;v45;R45-60;R45-25;R45;R25-8;R6-5;R45;R5-1;|A;R45;R45;A45;R45;');
    end;

    [Test]
    [HandlerFunctions('AllSheet')]
    procedure Modal_HeldToTheEndTwoLoads()
    begin
        Go.Add(60);
        Go.Add(1);
        Prepare(60, 0, '', '<>7');
        Page.RunModal(Page::"HFN Modal All");
        Check('|F;V1;v1;R1-6;R8-21;R1;R21-41;R1;R1;C1;|A;R1;A1;R1;R1-6;R8-21;R1;R21-41;R1;R1;C1;');
    end;

    [Test]
    [HandlerFunctions('AllSheet')]
    procedure Modal_LoadPastTheLastRowHeld()
    begin
        Go.Add(40);
        Go.Add(1);
        Prepare(60, 0, '', '<>7');
        Page.RunModal(Page::"HFN Modal All");
        Check('|F;V1;v1;R1-6;R8-21;R1;R1;C1;|A;R1;A1;R1;R1-6;R8-21;R1;R1;C1;');
    end;

    [Test]
    [HandlerFunctions('ReadsSheet')]
    procedure Modal_CloseAfterEightRows()
    begin
        Go.Add(5);
        Prepare(8, 0, '', '<>7');
        Page.RunModal(Page::"HFN Modal Reads");
        Check('|F;R5;V5;v5;R5-6;R8;R5-1;|A;R5;R5;A5;R5;R5-6;R8;R5-1;');
    end;

    [Test]
    [HandlerFunctions('ReadsSheet')]
    procedure Modal_CloseAfterThirteenRows()
    begin
        Go.Add(5);
        Prepare(14, 0, '', '<>7');
        Page.RunModal(Page::"HFN Modal Reads");
        Check('|F;R5;V5;v5;R5-6;R8-14;R5-1;|A;R5;R5;A5;R5;R5-6;R8-14;R5-1;');
    end;

    [Test]
    procedure List_KeptWithTenRowsAfter()
    begin
        Prepare(80, 0, '', '..55');
        ReadList(45);
        Check('|F;R45;V45;v45;R45;|A;R45;A45;R45;R45-55;R45-25;R45;R25-6;R45;R6-1;');
    end;

    [Test]
    procedure List_DroppedWithRowsAfter()
    begin
        Prepare(60, 0, '', '<>45');
        ReadList(45);
        Check('|F;R45;V45;v45;R46-60;R46;R44-25;|A;R46;R46;A46;R46;R46-60;R46;R44-25;R46;R25-1;R46;');
    end;

    [Test]
    procedure List_KeptAsTheLastRow()
    begin
        Prepare(60, 0, '', '..26');
        ReadList(26);
        Check('|F;R26;V26;v26;R26-6;|A;R26;R26;A26;R26;R26-6;R26;R6-1;R26;');
    end;

    [Test]
    procedure List_KeptAsTheLastRowFromTheFirst()
    begin
        Prepare(60, 0, '30..', '..30');
        ReadList(30);
        Check('|F;V30;v30;R30-10;|A;R30;R30;A30;R30;R30-10;R30;R10-1;R30;');
    end;

    [Test]
    procedure List_OpenedFilteredShortRest()
    begin
        Prepare(60, 0, '..40', '..34');
        ReadList(35);
        Check('|F;R35;V35;v35;R34-14;|A;R34;R34;A34;R34;R34-14;R34;R14-1;R34;');
    end;

    [Test]
    procedure List_OpenedFilteredAtTheBound()
    begin
        Prepare(80, 0, '..60', '..29');
        ReadList(30);
        Check('|F;R30;V30;v30;R29-9;|A;R29;R29;A29;R29;R29-9;R29;R9-1;R29;');
    end;

    [Test]
    procedure New_OpenedFilteredAtTheBound()
    var
        P: TestPage "HFN Edge New List";
    begin
        Prepare(80, 0, '..60', '..29');
        P.OpenEdit();
        P.GoToKey(30);
        Log.Add('|F');
        P.SelCtl.SetValue(1);
        Log.Add('|A');
        P.Look.Invoke();
        Check('|F;R30;V30;v30;R29-9;|A;R29;R29;A29;R29;R29-9;R29;R9-1;');
    end;

    // A Worksheet that does not run modal, with a filter that changes its value.
    [Test]
    procedure Sheet_ValueChange()
    var
        P: TestPage "HFN Edge Sheet";
    begin
        Prepare(60, 29, '2', '1');
        P.OpenEdit();
        Log.Add('|F');
        P.SelCtl.SetValue(1);
        Log.Add('|A');
        P.Look.Invoke();
        Check('|F;V30;v30;R29-9;|A;R29;R29;A29;R29;R29-9;R29;R9-1;');
    end;
}
