// Round 5: deletes that no cell measures. An action that deletes and raises an error, and deletes that keep the row the page
// stands on. 41 rows, the page on row 1.
codeunit 77406 "CFR Round5 Tests"
{
    Subtype = Test;

    local procedure Open(var P: TestPage "CFR Delete")
    var
        Row: Record "CFR Row";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to 41 do begin
            Row."No." := I;
            Row.Batch := 1;
            Row.Insert();
        end;
        Commit();
        P.OpenEdit();
        P.BatchCtl.SetValue(1);
    end;

    [Test]
    procedure DeleteCommitErrorThenAction()
    var
        P: TestPage "CFR Delete";
    begin
        Open(P);
        asserterror P.DeleteCommitError.Invoke();
        P.Nothing.Invoke();
    end;

    [Test]
    procedure DeleteOtherRowsCommitErrorThenAction()
    var
        P: TestPage "CFR Delete";
    begin
        Open(P);
        asserterror P.DeleteMiddleCommitError.Invoke();
        P.Nothing.Invoke();
    end;

    [Test]
    procedure DeleteRows2To4()
    var
        P: TestPage "CFR Delete";
    begin
        Open(P);
        P.DeleteMiddle.Invoke();
    end;

    [Test]
    procedure DeleteRow2AndInsert()
    var
        P: TestPage "CFR Delete";
    begin
        Open(P);
        P.DeleteAndInsert.Invoke();
    end;
}

page 77412 "CFR Delete"
{
    PageType = List;
    SourceTable = "CFR Row";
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
            action(Nothing)
            {
                trigger OnAction()
                begin
                end;
            }
            action(DeleteCommitError)
            {
                trigger OnAction()
                begin
                    Delete(1, 1);
                    Commit();
                    Error('stop');
                end;
            }
            action(DeleteMiddleCommitError)
            {
                trigger OnAction()
                begin
                    Delete(2, 4);
                    Commit();
                    Error('stop');
                end;
            }
            action(DeleteMiddle)
            {
                trigger OnAction()
                begin
                    Delete(2, 4);
                end;
            }
            action(DeleteAndInsert)
            {
                trigger OnAction()
                var
                    Row: Record "CFR Row";
                begin
                    Delete(2, 2);
                    Row."No." := 100;
                    Row.Batch := 1;
                    Row.Insert();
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

    local procedure Delete(FromNo: Integer; ToNo: Integer)
    var
        Row: Record "CFR Row";
        I: Integer;
    begin
        for I := FromNo to ToNo do begin
            Row.Get(I);
            Row.Delete();
        end;
    end;

    var
        BatchFilter: Integer;
}
