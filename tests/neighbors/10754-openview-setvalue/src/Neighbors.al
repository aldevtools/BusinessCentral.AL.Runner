table 50700 "NB Code"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Other; Code[10]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50701 "NB Int"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Other; Code[10]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50702 "NB Pair"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Other; Code[10]) { }
    }
    keys
    {
        key(PK; Id, Other) { Clustered = true; }
    }
}

table 50703 "NB Relation"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Code[10]) { TableRelation = "NB Code".Id; ValidateTableRelation = false; }
        field(2; Name; Text[30]) { }
        field(3; Other; Code[10]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50704 "NB Listened"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Other; Code[10]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50705 "NB Text"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Text[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Other; Code[10]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

page 50706 "NB Code Card"
{
    PageType = Card;
    SourceTable = "NB Code";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

page 50707 "NB Int Card"
{
    PageType = Card;
    SourceTable = "NB Int";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

page 50708 "NB Pair Card"
{
    PageType = Card;
    SourceTable = "NB Pair";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

page 50709 "NB Relation Card"
{
    PageType = Card;
    SourceTable = "NB Relation";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

page 50710 "NB Listened Card"
{
    PageType = Card;
    SourceTable = "NB Listened";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

page 50711 "NB Text Card"
{
    PageType = Card;
    SourceTable = "NB Text";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

page 50712 "NB Trigger Card"
{
    PageType = Card;
    SourceTable = "NB Code";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Error('page trigger ran');
                end;
            }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

page 50713 "NB Editable Card"
{
    PageType = Card;
    SourceTable = "NB Code";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; Editable = true; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

codeunit 50714 "NB Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"NB Listened", OnAfterValidateEvent, Id, false, false)]
    local procedure OnAfterId(var Rec: Record "NB Listened")
    begin
        Error('subscriber ran');
    end;
}

page 50714 "NB Closed Card"
{
    PageType = Card;
    SourceTable = "NB Code";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Editable(false);
    end;
}

codeunit 50715 "NB Tests"
{
    Subtype = Test;

    [Test]
    procedure CodeKeyServed()
    var
        R: Record "NB Code";
        P: TestPage "NB Code Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure CodeKeyTooLongServed()
    var
        R: Record "NB Code";
        P: TestPage "NB Code Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenView();
        P.IdCtl.SetValue('ABCDEFGHIJK');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure IntegerKey()
    var
        R: Record "NB Int";
        P: TestPage "NB Int Card";
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue(2);
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure TextKey()
    var
        R: Record "NB Text";
        P: TestPage "NB Text Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure CompositeKey()
    var
        R: Record "NB Pair";
        P: TestPage "NB Pair Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure RelationKey()
    var
        R: Record "NB Relation";
        P: TestPage "NB Relation Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure SubscribedKey()
    var
        R: Record "NB Listened";
        P: TestPage "NB Listened Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure PageTriggerKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Trigger Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure EditablePropertyKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Editable Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure ValueAssignmentKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Code Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.Value := 'K';
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure NewRowKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Code Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenNew();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'K' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure NonKeyField()
    var
        R: Record "NB Code";
        P: TestPage "NB Code Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.NameCtl.SetValue('typed');
        P.Close();
        R.Get('H');
        if R.Name <> 'typed' then
            Error('name %1', R.Name);
    end;

    [Test]
    procedure NewRowSavedThenKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Code Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenNew();
        P.IdCtl.SetValue('K');
        P.NameCtl.SetValue('typed');
        P.IdCtl.SetValue('L');
        Error('value %1, rows %2', P.IdCtl.Value(), R.Count());
    end;

    [Test]
    procedure EmptyViewKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Code Card";
    begin
        R.DeleteAll();
        P.OpenView();
        P.IdCtl.SetValue('K');
    end;

    [Test]
    procedure EditableCallKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Closed Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
    end;
}
