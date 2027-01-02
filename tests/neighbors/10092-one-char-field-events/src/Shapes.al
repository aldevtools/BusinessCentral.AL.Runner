// Field types, field classes, name characters and platform routes of review round 1.
table 54938 "NB92 Src"
{
    fields
    {
        field(1; EntryNo; Integer) { }
        field(2; Amt; Decimal) { }
        field(3; Qty; Integer) { }
    }
    keys
    {
        key(PK; EntryNo) { Clustered = true; }
    }
}

table 54939 "NB92 Shapes"
{
    fields
    {
        field(1; P; Code[10]) { }
        field(2; B; Boolean) { }
        field(3; D; Decimal) { }
        field(4; G; Guid) { }
        field(5; "7"; Integer) { }
        field(6; "%"; Integer) { }
        field(7; L; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = lookup("NB92 Src".Amt);
        }
        field(8; J; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NB92 Src".Qty);
        }
        field(9; Note; Text[20]) { }
    }
    keys
    {
        key(PK; P) { Clustered = true; }
    }
}

codeunit 54940 "NB92 Shape Subscribers"
{
    [EventSubscriber(ObjectType::Table, Database::"NB92 Shapes", 'OnBeforeValidateEvent', 'B', false, false)]
    local procedure OnB() begin Error('one-char subscriber ran'); end;

    [EventSubscriber(ObjectType::Table, Database::"NB92 Shapes", 'OnBeforeValidateEvent', 'D', false, false)]
    local procedure OnD() begin Error('one-char subscriber ran'); end;

    [EventSubscriber(ObjectType::Table, Database::"NB92 Shapes", 'OnBeforeValidateEvent', 'G', false, false)]
    local procedure OnG() begin Error('one-char subscriber ran'); end;

    [EventSubscriber(ObjectType::Table, Database::"NB92 Shapes", 'OnBeforeValidateEvent', '7', false, false)]
    local procedure OnDigit() begin Error('one-char subscriber ran'); end;

    [EventSubscriber(ObjectType::Table, Database::"NB92 Shapes", 'OnBeforeValidateEvent', '%', false, false)]
    local procedure OnPercent() begin Error('one-char subscriber ran'); end;

    [EventSubscriber(ObjectType::Table, Database::"NB92 Shapes", 'OnBeforeValidateEvent', 'L', false, false)]
    local procedure OnL() begin Error('one-char subscriber ran'); end;

    [EventSubscriber(ObjectType::Table, Database::"NB92 Shapes", 'OnBeforeValidateEvent', 'J', false, false)]
    local procedure OnJ() begin Error('one-char subscriber ran'); end;

    [EventSubscriber(ObjectType::Table, Database::"NB92 Shapes", 'OnBeforeValidateEvent', 'P', false, false)]
    local procedure OnP() begin Error('one-char subscriber ran'); end;
}

page 54941 "NB92 Shape Card"
{
    PageType = Card;
    SourceTable = "NB92 Shapes";

    layout
    {
        area(Content)
        {
            field(P; Rec.P) { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
    }
}

codeunit 54942 "NB92 Shape Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TypesAndNameCharactersOneChar()
    var
        Row: Record "NB92 Shapes";
    begin
        Row.Validate(B, true);
        Row.Validate(D, 1.5);
        Row.Validate(G, CreateGuid());
        Row.Validate("7", 5);
        Row.Validate("%", 5);
    end;

    [Test]
    procedure LookupFlowFieldOneChar()
    var
        Row: Record "NB92 Shapes";
    begin
        asserterror Row.Validate(L, 7);
        if GetLastErrorText() <> 'The Calculation formula for the L FlowField in the NB92 Shapes table must start with ''Sum(...''.' then
            Error('error %1', GetLastErrorText());
    end;

    [Test]
    procedure WholeSumFlowFieldOneChar()
    var
        Row: Record "NB92 Shapes";
    begin
        asserterror Row.Validate(J, 7);
        if GetLastErrorText() <> 'The type of the J FlowField in the NB92 Shapes table must be Decimal.' then
            Error('error %1', GetLastErrorText());
    end;

    [Test]
    procedure FilledKeyFieldOfOneCharacterOnANewPageRow()
    var
        Card: TestPage "NB92 Shape Card";
    begin
        Card.OpenEdit();
        Card.Filter.SetFilter(P, 'F1');
        Card.New();
        Card.Note.SetValue('x');
        if Card.P.Value() <> 'F1' then
            Error('value %1', Card.P.Value());
        Card.Close();
    end;
}
