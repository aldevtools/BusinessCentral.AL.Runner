// Neighbor rows of the "a SetValue raised" mark: a held host that saw a refused SetValue keeps main's answer.
table 98030 "NHE Ref"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50])
        {
            trigger OnValidate()
            begin
                if Name = 'stop' then
                    Error('NHE refused');
            end;
        }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 98030 "NHE V Card"
{
    PageType = Card;
    SourceTable = "NHE Ref";
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }
}

page 98031 "NHE V Part"
{
    PageType = CardPart;
    SourceTable = "NHE Ref";
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }
}

page 98032 "NHE V Doc"
{
    PageType = Document;
    SourceTable = "NHE Ref";
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Fact; "NHE V Part") { ApplicationArea = All; SubPageLink = "No." = field("No."); }
        }
    }
}

codeunit 98030 "NHE V Tests"
{
    Subtype = Test;

    [Test]
    procedure V1_Card_OpenNew_RefusedThenGoodWrite()
    var
        Card: TestPage "NHE V Card";
    begin
        Reset();
        Card.OpenNew();
        Card."No.".SetValue('A');
        asserterror Card.Name.SetValue('stop');
        Card.Name.SetValue('value');
    end;

    [Test]
    procedure V2_Card_OpenNew_RefusedWriteLast()
    var
        Card: TestPage "NHE V Card";
    begin
        Reset();
        Card.OpenNew();
        Card."No.".SetValue('B');
        asserterror Card.Name.SetValue('stop');
    end;

    [Test]
    procedure V3_Document_PartRefusedThenGoodWrite()
    var
        Ref: Record "NHE Ref";
        Doc: TestPage "NHE V Doc";
    begin
        Reset();
        Ref."No." := 'C';
        Ref.Insert();
        Doc.OpenEdit();
        asserterror Doc.Fact.Name.SetValue('stop');
        Doc.Fact.Name.SetValue('value');
    end;

    [Test]
    procedure V4_Card_OpenEdit_StoredRow_RefusedThenGoodWrite()
    var
        Ref: Record "NHE Ref";
        Card: TestPage "NHE V Card";
    begin
        Reset();
        Ref."No." := 'D';
        Ref.Insert();
        Card.OpenEdit();
        asserterror Card.Name.SetValue('stop');
        Card.Name.SetValue('value');
    end;

    local procedure Reset()
    var
        Ref: Record "NHE Ref";
    begin
        Ref.DeleteAll();
    end;
}
