// The neighbor of the walk that ends with OnAfterGetCurrRecord: the same Card host and ListPart, the part without that trigger.
page 85147 "NPX Lines NoAGCR"
{
    PageType = ListPart;
    SourceTable = "NPX Line";
    ApplicationArea = All;
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ItemF; Rec.Item)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Update(SaveRow);
                    end;
                }
                field(QtyF; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    var
        SaveRow: Boolean;

    procedure SetSave(Value: Boolean)
    begin
        SaveRow := Value;
    end;
}

page 85148 "NPX Host NoAGCR"
{
    PageType = Card;
    SourceTable = "NPX Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoF; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NPX Lines NoAGCR")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(SaveOn)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Lines.Page.SetSave(true);
                end;
            }
        }
    }
}

codeunit 85153 "NPX NoAGCR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NoAGCR_0Rows_UpdateFalse()
    var
        Head: Record "NPX Head";
        Line: Record "NPX Line";
        Host: TestPage "NPX Host NoAGCR";
    begin
        // Corpus pull request 2724, "NPX NoAGCR Tests" CardNC_0Rows_VAL_UpdateFalse `close stored = 10000::7`: the typed item
        // is dropped, the quantity typed after it is stored.
        Line.DeleteAll(false);
        Head.DeleteAll(false);
        Head."No." := 'H1';
        Head.Insert(false);
        Host.OpenEdit();
        Host.GoToRecord(Head);
        Host.Lines.New();
        Host.Lines.ItemF.SetValue('NEW');
        Host.Lines.QtyF.SetValue(7);
        Host.Close();
        Line.FindFirst();
        if (Line."Line No." <> 10000) or (Line.Item <> '') or (Line.Qty <> 7) or (Line.Count() <> 1) then
            Error('stored %1:%2:%3 of %4', Line."Line No.", Line.Item, Line.Qty, Line.Count());
    end;

    [Test]
    procedure NoAGCR_1Row_UpdateFalse()
    begin
        Run(1, false, ' 10000');
    end;

    [Test]
    procedure NoAGCR_3Rows_UpdateFalse()
    begin
        Run(3, false, ' 10000 20000 30000');
    end;

    [Test]
    procedure NoAGCR_1Row_UpdateTrue()
    begin
        Run(1, true, ' 10000 20000');
    end;

    local procedure Run(Rows: Integer; SaveArg: Boolean; Expected: Text)
    var
        Head: Record "NPX Head";
        Line: Record "NPX Line";
        Host: TestPage "NPX Host NoAGCR";
        Stored: Text;
        i: Integer;
    begin
        Line.DeleteAll(false);
        Head.DeleteAll(false);
        Head."No." := 'H1';
        Head.Insert(false);
        for i := 1 to Rows do begin
            Line.Init();
            Line."Doc No." := 'H1';
            Line."Line No." := i * 10000;
            Line.Insert(false);
        end;
        Host.OpenEdit();
        Host.GoToRecord(Head);
        if SaveArg then
            Host.SaveOn.Invoke();
        Host.Lines.New();
        Host.Lines.ItemF.SetValue('NEW');
        Host.Close();
        if Line.FindSet() then
            repeat
                Stored += ' ' + Format(Line."Line No.");
            until Line.Next() = 0;
        if Stored <> Expected then
            Error('stored %1', Stored);
    end;
}
