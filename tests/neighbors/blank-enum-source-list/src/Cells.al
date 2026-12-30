enum 77360 "BEPV Choice"
{
    Extensible = true;

    value(0; " ") { Caption = ' '; }
    value(1; First) { Caption = 'First'; }
}

enum 77361 "BEPV Two Blanks"
{
    Extensible = true;

    value(0; " ") { Caption = ' '; }
    value(1; Other) { Caption = ' '; }
    value(2; First) { Caption = 'First'; }
}

enum 77362 "BEPV No Caption"
{
    Extensible = true;

    value(0; " ") { }
    value(1; First) { Caption = 'First'; }
}

table 77360 "BEPV Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Choice; Enum "BEPV Choice") { }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

page 77360 "BEPV Card"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Plain; PlainVar) { }
            field(Three; TwoVar) { }
            field(Uncaptioned; UncaptionedVar) { }
            field(NotBlankCtl; NotBlankVar) { NotBlank = true; }
            field(OfRecord; Setup.Choice) { }
        }
    }

    var
        Setup: Record "BEPV Row";
        PlainVar: Enum "BEPV Choice";
        TwoVar: Enum "BEPV Two Blanks";
        UncaptionedVar: Enum "BEPV No Caption";
        NotBlankVar: Enum "BEPV Choice";
}

pageextension 77360 "BEPV Card Ext" extends "BEPV Card"
{
    layout
    {
        addlast(Content)
        {
            field(Added; AddedVar) { ApplicationArea = All; }
        }
    }

    var
        AddedVar: Enum "BEPV Choice";
}

page 77361 "BEPV List"
{
    PageType = List;
    SourceTable = "BEPV Row";

    layout
    {
        area(Content)
        {
            field(Plain; PlainVar) { }
            repeater(Rows)
            {
                field(Id; Rec.Id) { }
            }
        }
    }

    var
        PlainVar: Enum "BEPV Choice";
}

page 77362 "BEPV Sourceless List"
{
    PageType = List;

    layout
    {
        area(Content)
        {
            field(Plain; PlainVar) { }
        }
    }

    var
        PlainVar: Enum "BEPV Choice";
}

page 77363 "BEPV Card Repeater"
{
    PageType = Card;
    SourceTable = "BEPV Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Plain; PlainVar) { }
            }
        }
    }

    var
        PlainVar: Enum "BEPV Choice";
}

page 77364 "BEPV Card Beside Repeater"
{
    PageType = Card;
    SourceTable = "BEPV Row";

    layout
    {
        area(Content)
        {
            field(Plain; PlainVar) { }
            repeater(Rows)
            {
                field(Id; Rec.Id) { }
            }
        }
    }

    var
        PlainVar: Enum "BEPV Choice";
}

report 77360 "BEPV Request Repeater"
{
    ProcessingOnly = true;

    requestpage
    {
        layout
        {
            area(Content)
            {
                repeater(Rows)
                {
                    field(Plain; PlainVar) { ApplicationArea = All; }
                }
            }
        }
    }

    var
        PlainVar: Enum "BEPV Choice";
}

codeunit 77360 "BEPV Tests"
{
    Subtype = Test;

    [Test]
    procedure CardIntegerNoMember()
    var
        TP: TestPage "BEPV Card";
    begin
        TP.OpenEdit();
        asserterror TP.Plain.SetValue(5);
    end;

    [Test]
    procedure CardOneSpace()
    var
        TP: TestPage "BEPV Card";
    begin
        TP.OpenEdit();
        TP.Plain.SetValue(' ');
        if TP.Plain.Value() <> ' ' then
            Error('%1', TP.Plain.Value());
    end;

    [Test]
    procedure ListThreeSpaces()
    var
        TP: TestPage "BEPV List";
    begin
        TP.OpenEdit();
        TP.Plain.SetValue('   ');
        if TP.Plain.Value() <> ' ' then
            Error('%1', TP.Plain.Value());
    end;

    [Test]
    procedure SourcelessList()
    var
        TP: TestPage "BEPV Sourceless List";
    begin
        TP.OpenEdit();
        TP.Plain.SetValue(' ');
    end;

    [Test]
    [HandlerFunctions('RequestHandler')]
    procedure RequestPageRepeater()
    begin
        Report.Run(Report::"BEPV Request Repeater");
    end;

    [RequestPageHandler]
    procedure RequestHandler(var Page: TestRequestPage "BEPV Request Repeater")
    begin
        Page.Plain.SetValue(' ');
        Page.OK().Invoke();
    end;

    [Test]
    procedure OpenNewOnAList()
    var
        TP: TestPage "BEPV List";
    begin
        TP.OpenNew();
        TP.Plain.SetValue(' ');
        if TP.Plain.Value() <> ' ' then
            Error('%1', TP.Plain.Value());
    end;

    [Test]
    procedure SpaceInAVariant()
    var
        TP: TestPage "BEPV Card";
        Spaces: Variant;
    begin
        Spaces := ' ';
        TP.OpenEdit();
        TP.Plain.SetValue(Spaces);
        if TP.Plain.Value() <> ' ' then
            Error('%1', TP.Plain.Value());
    end;

    [Test]
    procedure TwoBlankCaptions()
    var
        TP: TestPage "BEPV Card";
    begin
        TP.OpenEdit();
        TP.Three.SetValue(' ');
        if TP.Three.Value() <> ' ' then
            Error('%1', TP.Three.Value());
    end;

    [Test]
    procedure ControlWithNotBlank()
    var
        TP: TestPage "BEPV Card";
    begin
        TP.OpenEdit();
        TP.NotBlankCtl.SetValue(' ');
        if TP.NotBlankCtl.Value() <> ' ' then
            Error('%1', TP.NotBlankCtl.Value());
    end;

    [Test]
    procedure FieldOfAGlobalRecord()
    var
        TP: TestPage "BEPV Card";
    begin
        TP.OpenEdit();
        TP.OfRecord.SetValue(' ');
        if TP.OfRecord.Value() <> ' ' then
            Error('%1', TP.OfRecord.Value());
    end;

    [Test]
    procedure ControlOfAPageExtension()
    var
        TP: TestPage "BEPV Card";
    begin
        TP.OpenEdit();
        TP.Added.SetValue(' ');
        if TP.Added.Value() <> ' ' then
            Error('%1', TP.Added.Value());
    end;


    [Test]
    procedure ListIntegerNoMember()
    var
        TP: TestPage "BEPV List";
    begin
        TP.OpenEdit();
        asserterror TP.Plain.SetValue(5);
    end;

    [Test]
    procedure NotBlankIntegerNoMember()
    var
        TP: TestPage "BEPV Card";
    begin
        TP.OpenEdit();
        asserterror TP.NotBlankCtl.SetValue(5);
    end;

    [Test]
    procedure RepeaterOfACard()
    var
        TP: TestPage "BEPV Card Repeater";
    begin
        TP.OpenEdit();
        TP.Plain.SetValue(' ');
    end;

    [Test]
    procedure CardBesideARepeater()
    var
        TP: TestPage "BEPV Card Beside Repeater";
    begin
        TP.OpenEdit();
        TP.Plain.SetValue(' ');
    end;
}

codeunit 77361 "BEPV Error Tests"
{
    Subtype = Test;

    [Test]
    procedure BlankNameWithoutCaption()
    var
        TP: TestPage "BEPV Card";
    begin
        TP.OpenEdit();
        TP.Uncaptioned.SetValue(' ');
        if TP.Uncaptioned.Value() <> ' ' then
            Error('%1', TP.Uncaptioned.Value());
    end;

    [Test]
    procedure EmptyText()
    var
        TP: TestPage "BEPV Card";
    begin
        TP.OpenEdit();
        TP.Plain.SetValue('');
        if TP.Plain.Value() <> ' ' then
            Error('%1', TP.Plain.Value());
    end;
}
