// Shapes no probe cell holds: each one keeps what main does.

table 78752 "SVO Auto"
{
    fields
    {
        field(1; "No."; Integer) { AutoIncrement = true; }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "No.") { } }
}

table 78753 "SVO Guarded"
{
    fields
    {
        field(1; "No."; Integer) { }
    }
    keys { key(PK; "No.") { } }

    trigger OnInsert()
    begin
    end;
}

codeunit 78755 "SVO Guard"
{
    [EventSubscriber(ObjectType::Table, Database::"SVO Guarded", 'OnBeforeInsertEvent', '', false, false)]
    local procedure Refuse(var Rec: Record "SVO Guarded")
    begin
        Error('subscriber refused');
    end;
}

page 78754 "SVO Closed Lines"
{
    PageType = List;
    SourceTable = "SVO Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            field(Plain; Buf.Amount) { ApplicationArea = All; }
            field(Element; Parts[1]) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Move)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.FindLast();
                end;
            }
            action(Narrow)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange("No.", 1, 2);
                end;
            }
            action(Remove)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.Delete();
                end;
            }
            action(NarrowOtherGroup)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.FilterGroup(2);
                    Rec.SetRange("No.", 1, 2);
                    Rec.FilterGroup(0);
                end;
            }
            action(ShowMarked)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.Mark(true);
                    Rec.MarkedOnly(true);
                end;
            }
        }
    }

    var
        Buf: Record "SVO Buffer";
        Parts: array[2] of Decimal;
}

page 78755 "SVO Auto Card"
{
    PageType = Card;
    SourceTable = "SVO Auto";

    layout
    {
        area(Content)
        {
            field(Name; Rec.Name) { ApplicationArea = All; }
            field(Plain; Buf.Amount) { ApplicationArea = All; }
        }
    }

    var
        Buf: Record "SVO Buffer";
}

page 78756 "SVO Split Lines"
{
    PageType = List;
    SourceTable = "SVO Line";
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            field(Plain; Buf.Amount) { ApplicationArea = All; }
        }
    }

    var
        Buf: Record "SVO Buffer";
}

page 78757 "SVO Guarded Card"
{
    PageType = Card;
    SourceTable = "SVO Guarded";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Plain; Buf.Amount) { ApplicationArea = All; }
        }
    }

    var
        Buf: Record "SVO Buffer";
}

page 78758 "SVO List Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "SVO Closed Lines") { ApplicationArea = All; }
        }
    }
}

codeunit 78754 "SVO Closed Tests"
{
    Subtype = Test;

    local procedure Init(Rows: Integer)
    var
        Line: Record "SVO Line";
        Auto: Record "SVO Auto";
        Guarded: Record "SVO Guarded";
        No: Integer;
    begin
        Line.DeleteAll();
        Auto.DeleteAll();
        Guarded.DeleteAll();
        for No := 1 to Rows do begin
            Line."No." := No;
            Line.Insert();
        end;
    end;

    local procedure Count(): Integer
    var
        Line: Record "SVO Line";
    begin
        exit(Line.Count());
    end;

    local procedure Open(var Lines: TestPage "SVO Closed Lines"; Rows: Integer)
    begin
        Init(Rows);
        Lines.OpenEdit();
    end;

    [Test]
    procedure New_ArrayElement_InsertsNothing()
    var
        Lines: TestPage "SVO Closed Lines";
    begin
        Open(Lines, 1);
        Lines.New();
        Lines.Element.SetValue(5);
        if Count() <> 1 then
            Error('rows %1', Count());
    end;

    [Test]
    procedure New_ArrayElement_AfterKey_InsertsNothing()
    var
        Lines: TestPage "SVO Closed Lines";
    begin
        Open(Lines, 1);
        Lines.New();
        Lines."No.".SetValue(2);
        Lines.Element.SetValue(5);
        if Count() <> 1 then
            Error('rows %1', Count());
    end;

    [Test]
    procedure Last_ThenNext()
    var
        Lines: TestPage "SVO Closed Lines";
    begin
        Open(Lines, 2);
        Lines.Last();
        if Lines.Next() then;
        Lines.Plain.SetValue(5);
    end;

    [Test]
    procedure Last_ThenFirst()
    var
        Lines: TestPage "SVO Closed Lines";
    begin
        Open(Lines, 2);
        Lines.Last();
        Lines.First();
        Lines.Plain.SetValue(5);
    end;

    [Test]
    procedure New_ThenFilter()
    var
        Lines: TestPage "SVO Closed Lines";
    begin
        Open(Lines, 1);
        Lines.New();
        Lines.Filter.SetFilter("No.", '1');
        Lines.Plain.SetValue(5);
    end;

    [Test]
    procedure Next_ThenNew()
    var
        Lines: TestPage "SVO Closed Lines";
    begin
        Open(Lines, 2);
        if Lines.Next() then;
        Lines.New();
        Lines."No.".SetValue(3);
        Lines.Plain.SetValue(5);
    end;

    [Test]
    procedure Action_Moves()
    var
        Lines: TestPage "SVO Closed Lines";
    begin
        Open(Lines, 2);
        Lines.Move.Invoke();
        Lines.Plain.SetValue(5);
    end;

    [Test]
    procedure Action_Filters()
    var
        Lines: TestPage "SVO Closed Lines";
    begin
        Open(Lines, 3);
        Lines.Narrow.Invoke();
        Lines.Plain.SetValue(5);
    end;

    [Test]
    procedure Action_Deletes()
    var
        Lines: TestPage "SVO Closed Lines";
    begin
        Open(Lines, 2);
        Lines.Remove.Invoke();
        Lines.Plain.SetValue(5);
    end;

    [Test]
    procedure Action_FiltersOtherGroup()
    var
        Lines: TestPage "SVO Closed Lines";
    begin
        Open(Lines, 3);
        Lines.NarrowOtherGroup.Invoke();
        Lines.Plain.SetValue(5);
    end;

    [Test]
    procedure Action_ShowsMarkedOnly()
    var
        Lines: TestPage "SVO Closed Lines";
    begin
        Open(Lines, 3);
        Lines.ShowMarked.Invoke();
        Lines.Plain.SetValue(5);
    end;

    [Test]
    procedure Previous_ReturnsFalse()
    var
        Lines: TestPage "SVO Closed Lines";
    begin
        Open(Lines, 2);
        if Lines.Previous() then
            Error('moved');
        Lines.Plain.SetValue(5);
    end;

    [Test]
    procedure Last_OnEmptyList()
    var
        Lines: TestPage "SVO Closed Lines";
    begin
        Open(Lines, 0);
        if Lines.Last() then;
        Lines.Plain.SetValue(5);
    end;

    [Test]
    procedure ListPageAsPart_New()
    var
        Host: TestPage "SVO List Host";
    begin
        Init(1);
        Host.OpenEdit();
        Host.Lines.New();
        Host.Lines."No.".SetValue(2);
        Host.Lines.Plain.SetValue(5);
        if Count() <> 1 then
            Error('rows %1', Count());
    end;

    [Test]
    procedure AutoIncrementKey_New()
    var
        Auto: TestPage "SVO Auto Card";
    begin
        Init(0);
        Auto.OpenEdit();
        Auto.New();
        Auto.Plain.SetValue(5);
    end;

    [Test]
    procedure AutoSplitKey_New()
    var
        Lines: TestPage "SVO Split Lines";
    begin
        Init(1);
        Lines.OpenEdit();
        Lines.New();
        Lines.Name.SetValue('x');
        Lines.Plain.SetValue(5);
        if Count() <> 1 then
            Error('rows %1', Count());
    end;

    [Test]
    procedure SubscriberRefusesInsert()
    var
        Guarded: TestPage "SVO Guarded Card";
    begin
        Init(0);
        Guarded.OpenEdit();
        Guarded.New();
        Guarded.Plain.SetValue(5);
    end;
}
