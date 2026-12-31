// Pages for the empty table, the page without row triggers and the page that cannot insert.
page 77447 "HFN Silent List"
{
    PageType = List;
    SourceTable = "HFN Row";

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(SelCtl; Sel)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Rec.SetRange(Batch, Sel);
                        CurrPage.Update(false);
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
            }
        }
    }

    var
        Log: Codeunit "HFN Log";
        Sel: Integer;
}

page 77448 "HFN Curr NoInsert"
{
    PageType = List;
    SourceTable = "HFN Row";
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(SelCtl; Sel)
                {
                    trigger OnValidate()
                    begin
                        Log.Add('V');
                        Rec.SetRange(Batch, Sel);
                        CurrPage.Update(false);
                    end;
                }
            }
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
            }
        }
    }

    var
        Log: Codeunit "HFN Log";
        Sel: Integer;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

codeunit 77447 "HFN Row Rule More Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "HFN Log";

    // A second value on the moved page whose OnValidate filters nothing.
    [Test]
    procedure List_MovedThenNoFilter()
    begin
        TwoSteps('plain');
    end;

    // The page runs OnNewRecord and opens on a table without rows.
    [Test]
    procedure List_EmptyTable()
    var
        P: TestPage "HFN NoDI";
    begin
        Log.Start(0, '');
        Clear();
        P.OpenEdit();
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(1);
        Note(P.NoCtl.Value());
        Done();
    end;

    // No row triggers, and the filter leaves no row.
    [Test]
    procedure List_Silent_NoRow()
    begin
        Silent(9);
    end;

    // A second value on the moved page whose OnValidate does not call CurrPage.Update: no rule. Last, as it is refused.
    [Test]
    procedure List_MovedThenNoUpdate()
    begin
        TwoSteps('noupdate');
    end;

    local procedure TwoSteps(Second: Text)
    var
        P: TestPage "HFN Step List";
    begin
        Log.Start(3, '');
        P.OpenEdit();
        P.StepCtl.SetValue('three');
        Note(P.NoCtl.Value());
        P.StepCtl.SetValue(Second);
        Note(P.NoCtl.Value());
        Done();
    end;

    local procedure Silent(Sel: Integer)
    var
        P: TestPage "HFN Silent List";
    begin
        Log.Start(3, '');
        P.OpenEdit();
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(Sel);
        Note(P.NoCtl.Value());
        Done();
    end;

    local procedure Clear()
    var
        R: Record "HFN Row";
    begin
        R.DeleteAll();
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
