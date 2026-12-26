table 78960 "NBS Head"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Descr; Text[30]) { }
    }
    keys { key(PK; "Code") { } }
}

table 78961 "NBS Line"
{
    fields
    {
        field(1; Doc; Code[10]) { }
        field(2; LineNo; Integer) { }
    }
    keys { key(PK; Doc, LineNo) { } }
}

page 78960 "NBS Lines"
{
    PageType = ListPart;
    SourceTable = "NBS Line";
    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(Doc; Rec.Doc) { ApplicationArea = All; }
                field(LineNo; Rec.LineNo) { ApplicationArea = All; }
            }
        }
    }
}

page 78961 "NBS Mid"
{
    PageType = CardPart;
    SourceTable = "NBS Head";
    layout
    {
        area(Content)
        {
            field(Descr; Rec.Descr) { ApplicationArea = All; }
        }
    }
}

page 78962 "NBS Card"
{
    PageType = Card;
    SourceTable = "NBS Head";
    layout
    {
        area(Content)
        {
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            part(Lines; "NBS Lines") { ApplicationArea = All; SubPageLink = Doc = field("Code"); }
            part(Mid; "NBS Mid") { ApplicationArea = All; SubPageLink = "Code" = field("Code"); }
        }
    }
}

page 78963 "NBS List"
{
    PageType = List;
    SourceTable = "NBS Line";
    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(Doc; Rec.Doc) { ApplicationArea = All; }
                field(LineNo; Rec.LineNo) { ApplicationArea = All; }
            }
        }
    }
}

codeunit 78960 "NBS GoToKey Tests"
{
    Subtype = Test;

    local procedure Open(var Card: TestPage "NBS Card"; Edit: Boolean)
    var
        Head: Record "NBS Head";
        Line: Record "NBS Line";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head.Code := 'A';
        Head.Insert();
        Line.Doc := 'A';
        Line.LineNo := 10;
        Line.Insert();
        Line.LineNo := 20;
        Line.Insert();
        Card.OpenEdit();
        if Edit then
            Card.Descr.SetValue('typed');
    end;

    local procedure Expect(Ok: Boolean)
    begin
        if Ok then
            Error('no error');
        if GetLastErrorText() <> 'The row does not exist on the TestPage.' then
            Error('%1', GetLastErrorText());
    end;

    [TryFunction]
    local procedure PartMiss(var Card: TestPage "NBS Card")
    begin
        Card.Lines.GoToKey('A', 99);
    end;

    [Test]
    procedure PartDiscardedNoEdit()
    var
        Card: TestPage "NBS Card";
    begin
        Open(Card, false);
        asserterror Card.Lines.GoToKey('A', 99);
        Expect(false);
    end;

    [Test]
    procedure PartDiscardedEdit()
    var
        Card: TestPage "NBS Card";
    begin
        Open(Card, true);
        asserterror Card.Lines.GoToKey('A', 99);
        Expect(false);
    end;

    [Test]
    procedure PartUsedEdit()
    var
        Card: TestPage "NBS Card";
    begin
        Open(Card, true);
        if Card.Lines.GoToKey('A', 99) then
            Error('found');
    end;

    [Test]
    procedure PartDiscardedHitEdit()
    var
        Card: TestPage "NBS Card";
    begin
        Open(Card, true);
        Card.Lines.GoToKey('A', 20);
        if Card.Lines.LineNo.Value() <> '20' then
            Error('%1', Card.Lines.LineNo.Value());
    end;

    [Test]
    procedure MidPartDiscardedEdit()
    var
        Card: TestPage "NBS Card";
    begin
        Open(Card, true);
        asserterror Card.Mid.GoToKey('Z');
        Expect(false);
    end;

    [Test]
    procedure PageDiscarded()
    var
        List: TestPage "NBS List";
    begin
        List.OpenView();
        asserterror List.GoToKey('A', 99);
        Expect(false);
    end;

    [Test]
    procedure PageUsed()
    var
        List: TestPage "NBS List";
    begin
        List.OpenView();
        if List.GoToKey('A', 99) then
            Error('found');
    end;

    [Test]
    procedure CardPageDiscardedEdit()
    var
        Card: TestPage "NBS Card";
    begin
        Open(Card, true);
        asserterror Card.GoToKey('Z');
        Expect(false);
    end;
}

codeunit 78961 "NBS Truncate Tests"
{
    Subtype = Test;

    local procedure Expect(Code: Text)
    begin
        if GetLastErrorCode() <> Code then
            Error('code=%1', GetLastErrorCode());
        if GetLastErrorText() <> 'Truncate is not supported in try functions.' then
            Error('text=%1', GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryRec()
    var
        Line: Record "NBS Line";
    begin
        Line.Truncate();
    end;

    [TryFunction]
    local procedure TryRef()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"NBS Line");
        Ref.Truncate();
    end;

    local procedure CallTruncate()
    var
        Line: Record "NBS Line";
    begin
        Line.Truncate();
    end;

    [TryFunction]
    local procedure TryNested()
    begin
        CallTruncate();
    end;

    [Test]
    procedure RecordCode()
    begin
        ClearLastError();
        if TryRec() then
            Error('ran');
        Expect('DB:Ok');
    end;

    [Test]
    procedure RecordRefCode()
    begin
        ClearLastError();
        if TryRef() then
            Error('ran');
        Expect('DB:Ok');
    end;

    [Test]
    procedure NestedCode()
    begin
        ClearLastError();
        if TryNested() then
            Error('ran');
        Expect('DB:Ok');
    end;

    [Test]
    procedure TextOnly()
    begin
        ClearLastError();
        if TryRec() then
            Error('ran');
        if GetLastErrorText() <> 'Truncate is not supported in try functions.' then
            Error('text=%1', GetLastErrorText());
    end;
}
