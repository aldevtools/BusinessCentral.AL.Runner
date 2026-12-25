table 81900 "NB Head"
{
    fields { field(1; "No."; Code[10]) { } }
    keys { key(PK; "No.") { } }
}

table 81901 "NB Line"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Qty; Decimal) { }
    }
    keys { key(PK; "No.") { } }
}

page 81902 "NB Bare"
{
    Caption = 'NB Bare';
    PageType = ListPart;
    SourceTable = "NB Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Qty; Rec.Qty) { ApplicationArea = All; }
                field(Plain; PlainCell) { ApplicationArea = All; }
            }
        }
    }

    var
        PlainCell: Decimal;
}

page 81903 "NB NoIns"
{
    PageType = ListPart;
    SourceTable = "NB Line";
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Qty; Rec.Qty) { ApplicationArea = All; }
                field(Plain; PlainCell) { ApplicationArea = All; }
            }
        }
    }

    var
        PlainCell: Decimal;
}

page 81904 "NB NoDel"
{
    PageType = ListPart;
    SourceTable = "NB Line";
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Qty; Rec.Qty) { ApplicationArea = All; }
                field(Plain; PlainCell) { ApplicationArea = All; }
            }
        }
    }

    var
        PlainCell: Decimal;
}

page 81905 "NB NoMod"
{
    PageType = ListPart;
    SourceTable = "NB Line";
    ModifyAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Qty; Rec.Qty) { ApplicationArea = All; }
                field(Plain; PlainCell) { ApplicationArea = All; }
            }
        }
    }

    var
        PlainCell: Decimal;
}

page 81906 "NB Host Bare"
{
    Caption = 'NB Host Bare';
    PageType = Card;
    SourceTable = "NB Head";
    Editable = false;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB Bare") { ApplicationArea = All; }
        }
    }
}

page 81907 "NB Host NoIns"
{
    PageType = Card;
    SourceTable = "NB Head";
    Editable = false;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NoIns") { ApplicationArea = All; }
        }
    }
}

page 81908 "NB Host NoDel"
{
    PageType = Card;
    SourceTable = "NB Head";
    Editable = false;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NoDel") { ApplicationArea = All; }
        }
    }
}

page 81909 "NB Host NoMod"
{
    PageType = Card;
    SourceTable = "NB Head";
    Editable = false;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NoMod") { ApplicationArea = All; }
        }
    }
}

page 81910 "NB Host Doc"
{
    PageType = Document;
    SourceTable = "NB Head";
    Editable = false;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB Bare") { ApplicationArea = All; }
        }
    }
}

page 81912 "NB Both"
{
    PageType = ListPart;
    SourceTable = "NB Line";
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Qty; Rec.Qty) { ApplicationArea = All; }
                field(Plain; PlainCell) { ApplicationArea = All; }
            }
        }
    }

    var
        PlainCell: Decimal;
}

page 81913 "NB Host Both"
{
    PageType = Card;
    SourceTable = "NB Head";
    Editable = false;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB Both") { ApplicationArea = All; }
        }
    }
}

codeunit 81911 "NB Tests"
{
    Subtype = Test;

    [Test]
    procedure Bare_OpenEdit()
    var
        Host: TestPage "NB Host Bare";
    begin
        Initialize(2);
        Host.OpenEdit();
        if Host.Lines.Plain.Editable() then
            Error('page variable reads Editable() Yes');
    end;

    [Test]
    procedure NoIns_OpenEdit()
    var
        Host: TestPage "NB Host NoIns";
    begin
        Initialize(2);
        Host.OpenEdit();
        if Host.Lines.Plain.Editable() then
            Error('page variable reads Editable() Yes');
    end;

    [Test]
    procedure NoDel_OpenEdit()
    var
        Host: TestPage "NB Host NoDel";
    begin
        Initialize(2);
        Host.OpenEdit();
        if Host.Lines.Plain.Editable() then
            Error('page variable reads Editable() Yes');
    end;

    [Test]
    procedure Bare_OpenView_Filter()
    var
        Host: TestPage "NB Host Bare";
    begin
        Initialize(2);
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'H2');
        if Host.Lines.Plain.Editable() then
            Error('page variable reads Editable() Yes');
    end;

    [Test]
    procedure Bare_OpenView_Caption()
    var
        Host: TestPage "NB Host Bare";
    begin
        Initialize(2);
        Host.OpenView();
        if Host."No.".Caption() = '' then;
        if Host.Lines.Plain.Editable() then
            Error('page variable reads Editable() Yes');
    end;

    [Test]
    procedure Bare_OpenView_Next()
    var
        Host: TestPage "NB Host Bare";
    begin
        Initialize(2);
        Host.OpenView();
        Host.Next();
        if Host.Lines.Plain.Editable() then
            Error('page variable reads Editable() Yes');
    end;

    [Test]
    procedure Bare_OpenView_Last()
    var
        Host: TestPage "NB Host Bare";
    begin
        Initialize(2);
        Host.OpenView();
        Host.Last();
        if Host.Lines.Plain.Editable() then
            Error('page variable reads Editable() Yes');
    end;

    [Test]
    procedure Bare_OpenView_GoToKey()
    var
        Host: TestPage "NB Host Bare";
    begin
        Initialize(2);
        Host.OpenView();
        Host.GoToKey('H2');
        if Host.Lines.Plain.Editable() then
            Error('page variable reads Editable() Yes');
    end;

    [Test]
    procedure Bare_OpenView_NoRow()
    var
        Host: TestPage "NB Host Bare";
    begin
        Initialize(0);
        Host.OpenView();
        if Host.Lines.Plain.Editable() then
            Error('page variable reads Editable() Yes');
    end;

    [Test]
    procedure Bare_OpenView_First()
    var
        Host: TestPage "NB Host Bare";
    begin
        Initialize(2);
        Host.OpenView();
        Host.First();
        if Host.Lines.Plain.Editable() then
            Error('page variable reads Editable() Yes');
    end;

    [Test]
    procedure Bare_OpenView_Previous()
    var
        Host: TestPage "NB Host Bare";
    begin
        Initialize(2);
        Host.OpenView();
        Host.Next();
        Host.Previous();
        if Host.Lines.Plain.Editable() then
            Error('page variable reads Editable() Yes');
    end;

    [Test]
    procedure NoMod_OpenEdit()
    var
        Host: TestPage "NB Host NoMod";
    begin
        Initialize(2);
        Host.OpenEdit();
        if Host.Lines.Plain.Editable() then
            Error('page variable reads Editable() Yes');
    end;

    [Test]
    procedure Doc_OpenEdit()
    var
        Host: TestPage "NB Host Doc";
    begin
        Initialize(2);
        Host.OpenEdit();
        if Host.Lines.Plain.Editable() then
            Error('page variable reads Editable() Yes');
    end;

    [Test]
    procedure Both_OpenEdit()
    var
        Host: TestPage "NB Host Both";
    begin
        Initialize(2);
        Host.OpenEdit();
        if Host.Lines.Plain.Editable() then
            Error('page variable reads Editable() Yes');
    end;

    [Test]
    procedure Both_OpenEdit_NextPastEnd()
    var
        Host: TestPage "NB Host Both";
    begin
        Initialize(2);
        Host.OpenEdit();
        Host.Next();
        if Host.Next() then;
        if Host.Lines.Plain.Editable() then
            Error('page variable reads Editable() Yes');
    end;

    [Test]
    procedure Bare_OpenView_FilterNone()
    var
        Host: TestPage "NB Host Bare";
    begin
        Initialize(2);
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'NONE');
        if Host.Lines.Plain.Editable() then
            Error('page variable reads Editable() Yes');
    end;

    [Test]
    procedure Bare_ViewAction_Next()
    var
        Host: TestPage "NB Host Bare";
    begin
        Initialize(2);
        Host.OpenEdit();
        Host.View().Invoke();
        Host.Next();
        if Host.Lines.Plain.Editable() then
            Error('page variable reads Editable() Yes');
    end;

    [Test]
    procedure Bare_ViewAction_NoRow()
    var
        Host: TestPage "NB Host Bare";
    begin
        Initialize(0);
        Host.OpenEdit();
        Host.View().Invoke();
        if Host.Lines.Plain.Editable() then
            Error('page variable reads Editable() Yes');
    end;

    [Test]
    procedure Bare_NoRow_Next()
    var
        Host: TestPage "NB Host Bare";
    begin
        Initialize(0);
        Host.OpenView();
        if Host.Next() then;
        if Host.Lines.Plain.Editable() then
            Error('page variable reads Editable() Yes');
    end;

    [Test]
    procedure Bare_NoRow_First()
    var
        Host: TestPage "NB Host Bare";
    begin
        Initialize(0);
        Host.OpenView();
        if Host.First() then;
        if Host.Lines.Plain.Editable() then
            Error('page variable reads Editable() Yes');
    end;

    [Test]
    procedure Bare_OpenView_FirstFilterNone()
    var
        Host: TestPage "NB Host Bare";
    begin
        Initialize(2);
        Host.OpenView();
        Host.First();
        Host.Filter.SetFilter("No.", 'NONE');
        if Host.Lines.Plain.Editable() then
            Error('page variable reads Editable() Yes');
    end;

    local procedure Initialize(Heads: Integer)
    var
        Head: Record "NB Head";
        Line: Record "NB Line";
        Index: Integer;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        for Index := 1 to Heads do begin
            Head."No." := 'H' + Format(Index);
            Head.Insert();
        end;
        Line."No." := 'L1';
        Line.Insert();
    end;
}
