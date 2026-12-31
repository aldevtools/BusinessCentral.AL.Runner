// The row rule for each way a page got onto its row (opened on the first or a later row, GoToKey after a value read), with
// each set of row triggers and `CurrPage.Editable` (corpus PR 3115, "LT ORQ Tests").
table 77449 "HFN Number"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Batch; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

codeunit 77449 "HFN Open Setup"
{
    SingleInstance = true;

    var
        Log: Codeunit "HFN Log";
        View: Text;
        OpenOn: Integer;
        Edit: Text;

    procedure Start(Rows: Integer; NewOpenOn: Integer; NewEdit: Text; NewView: Text)
    var
        R: Record "HFN Number";
        I: Integer;
    begin
        Log.Start(0, '');
        R.DeleteAll();
        for I := 1 to Rows do begin
            R."No." := I;
            R.Batch := I;
            R.Insert();
        end;
        OpenOn := NewOpenOn;
        Edit := NewEdit;
        View := NewView;
    end;

    procedure NextView(NewView: Text)
    begin
        View := NewView;
    end;

    procedure Open(var R: Record "HFN Number")
    begin
        if OpenOn > 0 then
            R.Get(OpenOn);
    end;

    procedure Editable(): Text
    begin
        exit(Edit);
    end;

    procedure Filter(var R: Record "HFN Number")
    begin
        Log.Add('V' + Format(R."No."));
        R.SetFilter(Batch, View);
    end;

    procedure Row(Name: Text; R: Record "HFN Number")
    begin
        Log.Add(Name + Format(R."No."));
    end;
}

page 77449 "HFN Open New"
{
    PageType = List;
    SourceTable = "HFN Number";

    layout
    {
        area(Content)
        {
            field(SelCtl; Sel)
            {
                trigger OnValidate()
                begin
                    Setup.Filter(Rec);
                    CurrPage.Update(false);
                end;
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Setup.Open(Rec);
        if Setup.Editable() = 'true' then
            CurrPage.Editable := true;
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Setup.Row('N', Rec);
    end;

    var
        Setup: Codeunit "HFN Open Setup";
        Sel: Integer;
}

page 77450 "HFN Open Curr"
{
    PageType = List;
    SourceTable = "HFN Number";

    layout
    {
        area(Content)
        {
            field(SelCtl; Sel)
            {
                trigger OnValidate()
                begin
                    Setup.Filter(Rec);
                    CurrPage.Update(false);
                end;
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Setup.Open(Rec);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Setup.Row('C', Rec);
    end;

    var
        Setup: Codeunit "HFN Open Setup";
        Sel: Integer;
}

page 77451 "HFN Open Reads"
{
    PageType = List;
    SourceTable = "HFN Number";

    layout
    {
        area(Content)
        {
            field(SelCtl; Sel)
            {
                trigger OnValidate()
                begin
                    Setup.Filter(Rec);
                    CurrPage.Update(false);
                end;
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Setup.Open(Rec);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Setup.Row('N', Rec);
    end;

    trigger OnAfterGetRecord()
    begin
        Setup.Row('R', Rec);
    end;

    var
        Setup: Codeunit "HFN Open Setup";
        Sel: Integer;
}

page 77452 "HFN Open All"
{
    PageType = List;
    SourceTable = "HFN Number";

    layout
    {
        area(Content)
        {
            field(SelCtl; Sel)
            {
                trigger OnValidate()
                begin
                    Setup.Filter(Rec);
                    CurrPage.Update(false);
                end;
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Setup.Open(Rec);
        case Setup.Editable() of
            'true':
                CurrPage.Editable := true;
            'false':
                CurrPage.Editable := false;
        end;
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Setup.Row('N', Rec);
    end;

    trigger OnAfterGetRecord()
    begin
        Setup.Row('R', Rec);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Setup.Row('C', Rec);
    end;

    var
        Setup: Codeunit "HFN Open Setup";
        Sel: Integer;
}

codeunit 77450 "HFN Row Rule Open Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "HFN Log";
        Setup: Codeunit "HFN Open Setup";

    [Test]
    procedure All_LaterRow_Next()
    begin
        All(8, 3, 0, '', '<>3');
    end;

    [Test]
    procedure All_LaterRowThenGoToKey_Previous()
    begin
        All(8, 3, 5, '', '..4');
    end;

    [Test]
    procedure All_GoToKeyThenKept()
    begin
        All(8, 0, 5, '', '<>7');
    end;

    [Test]
    procedure All_LaterRow_NoRow()
    begin
        All(8, 8, 0, '', '0');
    end;

    [Test]
    procedure All_EditableTrue_Next()
    begin
        All(8, 0, 0, 'true', '<>1');
    end;

    [Test]
    procedure All_EditableFalse_Next()
    begin
        All(8, 0, 0, 'false', '<>1');
    end;

    // The value is blank and no trigger runs.
    [Test]
    procedure All_EditableFalse_NoRow()
    begin
        All(8, 0, 0, 'false', '0');
    end;

    // The filter leaves one row after many, and rows between the dropped one and it go too: one load above.
    [Test]
    procedure All_LastRow_OneLoad()
    begin
        All(60, 30, 0, '', '..29|60');
    end;

    // Only the row before the last goes: every load.
    [Test]
    procedure All_LastRow_NeighborDropped()
    begin
        All(60, 59, 0, '', '<>59');
    end;

    [Test]
    procedure Reads_LaterRowThenGoToKey_Next()
    var
        P: TestPage "HFN Open Reads";
    begin
        Setup.Start(8, 3, '', '<>1');
        P.OpenEdit();
        Note(P.NoCtl.Value());
        P.GoToKey(1);
        P.SelCtl.SetValue(1);
        Note(P.NoCtl.Value());
        Done();
    end;

    [Test]
    procedure Curr_LaterRow_Next()
    begin
        Curr('<>3');
    end;

    [Test]
    procedure Curr_LaterRow_NoRow()
    begin
        Curr('0');
    end;

    [Test]
    procedure New_LaterRowThenGoToKey_NoRow()
    var
        P: TestPage "HFN Open New";
    begin
        Setup.Start(8, 3, '', '0');
        P.OpenEdit();
        Note(P.NoCtl.Value());
        P.GoToKey(5);
        P.SelCtl.SetValue(1);
        Note(P.NoCtl.Value());
        Done();
    end;

    [Test]
    procedure New_EditableTrue_NoRow()
    var
        P: TestPage "HFN Open New";
    begin
        Setup.Start(8, 0, 'true', '0');
        P.OpenEdit();
        P.SelCtl.SetValue(1);
        Note(P.NoCtl.Value());
        Done();
    end;

    local procedure All(Rows: Integer; OpenOn: Integer; GoTo_: Integer; Edit: Text; View: Text)
    var
        P: TestPage "HFN Open All";
    begin
        Setup.Start(Rows, OpenOn, Edit, View);
        P.OpenEdit();
        Note(P.NoCtl.Value());
        if GoTo_ > 0 then
            P.GoToKey(GoTo_);
        P.SelCtl.SetValue(1);
        Note(P.NoCtl.Value());
        Done();
    end;

    local procedure Curr(View: Text)
    var
        P: TestPage "HFN Open Curr";
    begin
        Setup.Start(8, 3, '', View);
        P.OpenEdit();
        P.SelCtl.SetValue(1);
        Note(P.NoCtl.Value());
        Done();
    end;

    // The modal Worksheet with all three triggers and `CurrPage.Editable := false`: no row, then a second filter with rows.
    // No cell for the way back.
    [Test]
    [HandlerFunctions('SheetNoRowThenRows')]
    procedure Sheet_EditableFalse_NoRowThenRows()
    var
        Lines: Record "HFN Number" temporary;
        P: Page "HFN Open Sheet";
        I: Integer;
    begin
        Setup.Start(8, 0, 'false', '0');
        for I := 1 to 8 do begin
            Lines."No." := I;
            Lines.Batch := I;
            Lines.Insert();
        end;
        Lines.FindFirst();
        P.SetLines(Lines);
        P.RunModal();
        Done();
    end;

    [ModalPageHandler]
    procedure SheetNoRowThenRows(var P: TestPage "HFN Open Sheet")
    begin
        P.SelCtl.SetValue(1);
        Note(P.NoCtl.Value());
        P.AllCtl.SetValue(1);
        Note(P.NoCtl.Value());
    end;

    // The same way back on a List.
    [Test]
    procedure All_EditableFalse_NoRowThenRows()
    var
        P: TestPage "HFN Open All";
    begin
        Setup.Start(8, 0, 'false', '0');
        P.OpenEdit();
        P.SelCtl.SetValue(1);
        Note(P.NoCtl.Value());
        Setup.NextView('3..');
        P.SelCtl.SetValue(2);
        Note(P.NoCtl.Value());
        Done();
    end;

    local procedure Note(Value: Text)
    begin
        Log.Add('[' + Value + ']');
    end;

    local procedure Done()
    var
        Observed: Text;
    begin
        Observed := Log.Take();
        Error(Observed);
    end;
}

page 77453 "HFN Open Sheet"
{
    PageType = Worksheet;
    SourceTable = "HFN Number";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(SelCtl; Sel)
            {
                trigger OnValidate()
                begin
                    Setup.Filter(Rec);
                    CurrPage.Update(false);
                end;
            }
            field(AllCtl; Sel)
            {
                trigger OnValidate()
                begin
                    Rec.SetFilter(Batch, '3..');
                    CurrPage.Update(false);
                end;
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Editable := false;
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Setup.Row('N', Rec);
    end;

    trigger OnAfterGetRecord()
    begin
        Setup.Row('R', Rec);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Setup.Row('C', Rec);
    end;

    procedure SetLines(var Lines: Record "HFN Number" temporary)
    begin
        Rec.Copy(Lines, true);
    end;

    var
        Setup: Codeunit "HFN Open Setup";
        Sel: Integer;
}
