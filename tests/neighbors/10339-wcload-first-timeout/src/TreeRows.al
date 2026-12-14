// A tree whose IndentationColumn is a page variable that OnAfterGetRecord sets (the shape of testpage/Y72TreeDefaultState.al, page
// PO): the open reads every row once and notes its level by key (`tree_levels`).
table 88470 "NB RK Tree Row"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Indent; Integer) { }
    }
    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

page 88471 "NB RK Tree List"
{
    PageType = List;
    SourceTable = "NB RK Tree Row";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                IndentationColumn = IndentVar;
                ShowAsTree = true;
                field(LineCtl; Rec."Line No.") { }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IndentVar := Rec.Indent;
    end;

    var
        IndentVar: Integer;
}

codeunit 88472 "NB RK Tree Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "NB RK Assert";

    local procedure Fill(Parents: Integer; ChildrenEach: Integer)
    var
        Row: Record "NB RK Tree Row";
        p: Integer;
        c: Integer;
    begin
        Row.DeleteAll();
        for p := 1 to Parents do begin
            Row."Line No." := p * 100;
            Row.Indent := 0;
            Row.Insert();
            for c := 1 to ChildrenEach do begin
                Row."Line No." := p * 100 + c;
                Row.Indent := 1;
                Row.Insert();
            end;
        end;
    end;

    local procedure Walk(var P: TestPage "NB RK Tree List") Result: Text
    begin
        P.First();
        repeat
            Result += P.LineCtl.Value() + ';';
        until not P.Next();
    end;

    [Test]
    procedure TreeOverPageVariable_Open_WalksTheTopLevelRows()
    var
        P: TestPage "NB RK Tree List";
    begin
        Fill(3, 2);
        P.OpenView();
        Assert.Equal('100;200;300;', Walk(P), 'the walk');
        P.Close();
    end;

    [Test]
    procedure TreeOverPageVariable_ExpandTheFirst_WalksIntoItsChildren()
    var
        P: TestPage "NB RK Tree List";
    begin
        Fill(3, 2);
        P.OpenView();
        P.First();
        P.Expand(true);
        Assert.Equal('100;101;102;200;300;', Walk(P), 'the walk');
        P.Close();
    end;

    [Test]
    procedure TreeOverPageVariable_ExpandTwo_LastThenPreviousWalksBack()
    var
        P: TestPage "NB RK Tree List";
        Result: Text;
    begin
        Fill(4, 3);
        P.OpenView();
        P.First();
        P.Next();
        P.Expand(true);
        P.Next();
        P.Next();
        P.Next();
        P.Next();
        P.Expand(true);
        P.Last();
        repeat
            Result += P.LineCtl.Value() + ';';
        until not P.Previous();
        Assert.Equal('400;303;302;301;300;203;202;201;200;100;', Result, 'the walk back');
        P.Close();
    end;
}
