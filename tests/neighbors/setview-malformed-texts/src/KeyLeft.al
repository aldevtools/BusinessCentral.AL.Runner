// A SetView that raised for a wrong number of directions left the record with the key of the view. The assumption is marked where that key
// is read: at the call for a record the platform reads itself.
codeunit 50300 "SVM Key Left Steps"
{
    Access = Internal;

    procedure Seed()
    var
        Row: Record "SVM Digits Row";
    begin
        Row.DeleteAll();
        Add('A', 'C1', 1, 'S');
        Add('B', 'C2', 2, 'N');
        Add('C', 'C1', 1, 'S');
        Add('D', 'C3', 1, 'N');
        Add('E', 'C2', 2, 'N');
        Add('F', 'C1', 2, 'S');
    end;

    local procedure Add(NewCode: Code[20]; CustomerNo: Code[20]; Amount: Integer; Region: Code[10])
    var
        Row: Record "SVM Digits Row";
    begin
        Row."Code" := NewCode;
        Row."Customer No." := CustomerNo;
        Row.Amount := Amount;
        Row.Region := Region;
        Row.Insert();
    end;

    // True where the view raised.
    procedure Raises(var Row: Record "SVM Digits Row"): Boolean
    begin
        exit(not TrySet(Row, 'SORTING(Amount) ORDER(Ascending,Descending)'));
    end;

    [TryFunction]
    procedure TrySet(var Row: Record "SVM Digits Row"; View: Text)
    begin
        Row.SetView(View);
    end;

    procedure Same(What: Text; Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected [%2], got [%3]', What, Expected, Actual);
    end;
}

page 50301 "SVM Key Left Page"
{
    PageType = List;
    SourceTable = "SVM Digits Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeField; Rec."Code") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Steps: Codeunit "SVM Key Left Steps";
    begin
        if not Steps.Raises(Rec) then
            Error('the view did not raise');
    end;
}

report 50302 "SVM Key Left Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Item; "SVM Digits Row")
        {
            trigger OnPreDataItem()
            var
                Steps: Codeunit "SVM Key Left Steps";
            begin
                if not Steps.Raises(Item) then
                    Error('the view did not raise');
            end;

            trigger OnAfterGetRecord()
            begin
                Codes += Item."Code";
            end;
        }
    }

    var
        Codes: Text;

    procedure Read(): Text
    begin
        exit(Codes);
    end;
}

codeunit 50303 "SVM Same_KeyLeft_NotRead"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Test()
    var
        Row: Record "SVM Digits Row";
        Other: Record "SVM Digits Row";
        Steps: Codeunit "SVM Key Left Steps";
    begin
        // As on main, without the mark of the assumption: nothing here depends on the key.
        Steps.Seed();
        if not Steps.Raises(Row) then
            Error('the view did not raise');
        Row.SetRange(Amount, 2);
        Steps.Same('Count', '3', Format(Row.Count()));
        Steps.Same('IsEmpty', Format(false), Format(Row.IsEmpty()));
        Steps.Same('Ascending', Format(true), Format(Row.Ascending()));
        Steps.Same('GetFilter', '2', Row.GetFilter(Amount));
        Row.CalcSums(Amount);
        Steps.Same('CalcSums', '6', Format(Row.Amount));
        Other.CopyFilters(Row);
        Steps.Same('CopyFilters', 'VERSION(1) SORTING(Code) WHERE(Amount=FILTER(2))', Other.GetView());
    end;
}

codeunit 50304 "SVM KeyLeft"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Steps: Codeunit "SVM Key Left Steps";
        KeyOfTheView: Label 'VERSION(1) SORTING(Amount,Area,Customer No.)', Locked = true;

    [Test]
    procedure RaisesAgain()
    var
        Row: Record "SVM Digits Row";
    begin
        Steps.Seed();
        if not Steps.Raises(Row) then
            Error('the view did not raise');
        if Steps.TrySet(Row, 'WHERE(') then
            Error('the second view did not raise');
        Steps.Same('GetView', KeyOfTheView, Row.GetView());
    end;

    [Test]
    procedure SameViewTwice()
    var
        Row: Record "SVM Digits Row";
    begin
        Steps.Seed();
        if not (Steps.Raises(Row) and Steps.Raises(Row)) then
            Error('the view did not raise');
        Steps.Same('GetView', KeyOfTheView, Row.GetView());
    end;

    [Test]
    procedure CopyFiltersIntoIt()
    var
        Row: Record "SVM Digits Row";
        Other: Record "SVM Digits Row";
    begin
        Steps.Seed();
        if not Steps.Raises(Row) then
            Error('the view did not raise');
        Other.SetRange(Amount, 2);
        Row.CopyFilters(Other);
        Steps.Same('GetView', KeyOfTheView + ' WHERE(Amount=FILTER(2))', Row.GetView());
    end;

    [Test]
    procedure DataItem()
    var
        KeyLeft: Report "SVM Key Left Report";
    begin
        Steps.Seed();
        Commit();
        KeyLeft.RunModal();
        Steps.Same('rows', 'DACBEF', KeyLeft.Read());
    end;

    [Test]
    procedure PageRec()
    var
        KeyLeft: TestPage "SVM Key Left Page";
        Codes: Text;
    begin
        Steps.Seed();
        Commit();
        KeyLeft.OpenView();
        if KeyLeft.First() then
            repeat
                Codes += KeyLeft.CodeField.Value();
            until not KeyLeft.Next();
        KeyLeft.Close();
        Steps.Same('rows', 'DACBEF', Codes);
    end;
}
