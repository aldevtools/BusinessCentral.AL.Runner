enum 77330 "BERP Choice"
{
    Extensible = false;

    value(0; " ") { Caption = ' '; }
    value(1; First) { Caption = 'First'; }
}

enum 77331 "BERP Third Blank"
{
    Extensible = false;

    value(0; First) { Caption = 'First'; }
    value(1; Second) { Caption = 'Second'; }
    value(2; " ") { Caption = ' '; }
}

enum 77332 "BERP Two Blanks"
{
    Extensible = false;

    value(0; " ") { Caption = ' '; }
    value(1; Other) { Caption = '  '; }
    value(2; First) { Caption = 'First'; }
}

enum 77333 "BERP Named Blank"
{
    Extensible = false;

    value(0; " ") { }
    value(1; First) { Caption = 'First'; }
}

table 77330 "BERP Setup"
{
    fields
    {
        field(1; "Key"; Integer) { }
        field(2; Choice; Enum "BERP Choice") { }
    }

    keys
    {
        key(PK; "Key") { }
    }
}

report 77330 "BERP Report"
{
    ProcessingOnly = true;

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(Plain; PlainVar) { ApplicationArea = All; }
                field(Third; ThirdVar) { ApplicationArea = All; }
                field(TwoBlanks; TwoVar) { ApplicationArea = All; }
                field(Named; NamedVar) { ApplicationArea = All; }
                field(OfRecord; Setup.Choice) { ApplicationArea = All; }
                field(OfElement; Elements[1]) { ApplicationArea = All; }
            }
        }
    }

    var
        Setup: Record "BERP Setup";
        Elements: array[2] of Enum "BERP Choice";
        PlainVar: Enum "BERP Choice";
        ThirdVar: Enum "BERP Third Blank";
        TwoVar: Enum "BERP Two Blanks";
        NamedVar: Enum "BERP Named Blank";
}

reportextension 77330 "BERP Extension" extends "BERP Report"
{
    requestpage
    {
        layout
        {
            addlast(Content)
            {
                field(Extended; ExtendedVar) { ApplicationArea = All; }
            }
        }
    }

    var
        ExtendedVar: Enum "BERP Choice";
}

page 77330 "BERP No Source"
{
    layout
    {
        area(Content)
        {
            field(Plain; PlainVar) { ApplicationArea = All; }
        }
    }

    var
        PlainVar: Enum "BERP Choice";
}

codeunit 77330 "BERP Tests"
{
    Subtype = Test;

    var
        Mode: Text;

    [Test]
    [HandlerFunctions('Handler')]
    procedure OneSpace()
    begin
        Run('one');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure ThreeSpaces()
    begin
        Run('three');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure SpaceInAVariant()
    begin
        Run('variant');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure BlankMemberThird()
    begin
        Run('third');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure TwoBlankCaptions()
    begin
        Run('two blanks');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure FieldOfAGlobalRecord()
    begin
        Run('record');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure ArrayElement()
    begin
        Run('element');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure ControlOfAReportExtension()
    begin
        Run('extension');
    end;

    [Test]
    procedure PageWithoutASourceTable()
    var
        NoSource: TestPage "BERP No Source";
    begin
        NoSource.OpenEdit();
        NoSource.Plain.SetValue(' ');
        NoSource.Close();
    end;

    local procedure Run(NewMode: Text)
    begin
        Mode := NewMode;
        Report.Run(Report::"BERP Report");
    end;

    [RequestPageHandler]
    procedure Handler(var Page: TestRequestPage "BERP Report")
    var
        Boxed: Variant;
    begin
        case Mode of
            'one':
                Page.Plain.SetValue(' ');
            'three':
                Page.Plain.SetValue('   ');
            'variant':
                begin
                    Boxed := ' ';
                    Page.Plain.SetValue(Boxed);
                end;
            'third':
                Page.Third.SetValue(' ');
            'two blanks':
                Page.TwoBlanks.SetValue(' ');
            'record':
                Page.OfRecord.SetValue(' ');
            'element':
                Page.OfElement.SetValue(' ');
            'extension':
                Page.Extended.SetValue(' ');
        end;
        Page.OK().Invoke();
    end;
}

// In a codeunit of their own: both fail on main and on this head, and a refused test before them would change their message.
codeunit 77331 "BERP Error Tests"
{
    Subtype = Test;

    var
        Named: Boolean;

    [Test]
    [HandlerFunctions('Handler')]
    procedure EmptyText()
    begin
        Report.Run(Report::"BERP Report");
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure BlankNameWithoutCaption()
    begin
        Named := true;
        Report.Run(Report::"BERP Report");
    end;

    [RequestPageHandler]
    procedure Handler(var Page: TestRequestPage "BERP Report")
    begin
        if Named then
            Page.Named.SetValue(' ')
        else
            Page.Plain.SetValue('');
        Page.OK().Invoke();
    end;
}
