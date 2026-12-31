// Round 4: the row the page stands on decides what BC reads after Next, and a secondary key view reads another number of
// times after a delete.
codeunit 77405 "CFR Round4 Tests"
{
    Subtype = Test;

    // 41 rows. The page moves Nexts rows on and runs an action that writes nothing.
    local procedure ActionAfter(Nexts: Integer)
    var
        P: TestPage "CFR Work";
        Log: Codeunit "CFR Log";
        I: Integer;
    begin
        Seed(41);
        Log.Plan(0, 0, -1, 0);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        for I := 1 to Nexts do
            P.Next();
        Log.Clean();
        P.Work.Invoke();
    end;

    local procedure Seed(Rows: Integer)
    var
        Row: Record "CFR Row";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to Rows do begin
            Row."No." := I;
            Row.Batch := 1;
            Row.Insert();
        end;
        Commit();
    end;

    // Held row 3: BC reads the block below again.
    [Test]
    procedure ActionOnHeldRow3()
    var
        Log: Codeunit "CFR Log";
    begin
        ActionAfter(2);
        if Log.Highest() <> 41 then
            Error('highest row read %1, want 41', Log.Highest());
    end;

    // Held row 10: BC reads no block below (rows up to 29 come from the block of the current row).
    [Test]
    procedure ActionOnHeldRow10()
    var
        Log: Codeunit "CFR Log";
    begin
        ActionAfter(9);
        if Log.Highest() > 29 then
            Error('highest row read %1, want 29 or less', Log.Highest());
    end;

    // Held rows 5 to 9 are not measured.
    [Test]
    procedure ActionOnHeldRow5()
    begin
        ActionAfter(4);
    end;

    [Test]
    procedure DeleteInSecondaryKeyView()
    var
        P: TestPage "CFR Work Note";
        Log: Codeunit "CFR Log";
    begin
        Seed(71);
        Log.Plan(1, 0, -1, 0);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.Work.Invoke();
    end;

    // The rows come from the second filter's fill: the delete has no rule.
    [Test]
    procedure DeleteAfterSecondFilter()
    var
        P: TestPage "CFR Current";
    begin
        Seed(41);
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
        P.BatchCtl.SetValue(1);
        P.RemoveThree.Invoke();
    end;
}

page 77411 "CFR Work Note"
{
    PageType = List;
    SourceTable = "CFR Row";
    SourceTableView = sorting(Note);
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            field(BatchCtl; BatchFilter)
            {
                trigger OnValidate()
                begin
                    Rec.SetRange(Batch, BatchFilter);
                    CurrPage.Update(false);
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
            action(Work)
            {
                trigger OnAction()
                begin
                    Log.WriteRows();
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Batch, BatchFilter);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Batch := BatchFilter;
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    var
        Log: Codeunit "CFR Log";
        BatchFilter: Integer;
}
