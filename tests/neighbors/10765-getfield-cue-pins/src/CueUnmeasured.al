// Cues over no table field, with a number format of their own, with HideValue and with a long Option, on a Card and a List. Corpus PR 3315
// measures them (TestCuePageKinds.al NoSource_*, TestCueNumberFormats.al, TestCueSources.al, TestCueHideValue.al and TestCuePlaces.al): a
// long number shows 999+ whatever the source or the format, and a hidden number its text. Only the label on a List without a source
// table is not measured.
table 60100 "LT CUN Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Blank; Integer) { BlankZero = true; }
        field(3; Plain; Integer) { }
        field(4; Neg; Integer) { }
        field(5; Long; Option) { OptionMembers = Zero,One; }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

page 60100 "LT CUN No Source"
{
    PageType = Card;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(VarText; TextValue) { }
                field(VarOption; OptionValue) { }
                field(VarInteger; IntegerValue) { }
                field(VarLong; LongValue) { }
                label(InfoLabel) { Caption = 'Info'; }
            }
            cuegroup(Wide)
            {
                CuegroupLayout = Wide;
                field(WideInteger; IntegerValue) { }
                field(WideLong; LongValue) { }
                label(WideLabel) { Caption = 'Wide info'; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        TextValue := 'Alpha';
        OptionValue := OptionValue::Two;
        IntegerValue := 5;
        LongValue := 1000;
    end;

    var
        TextValue: Text;
        OptionValue: Option Zero,One,Two;
        IntegerValue: Integer;
        LongValue: Integer;
}

page 60102 "LT CUN No Source List"
{
    PageType = List;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                label(ListLabel) { Caption = 'Info'; }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;
                field(WideListOption; ListOption) { OptionCaption = 'Alpha,Beta'; }
            }
        }
    }

    var
        ListOption: Option Alpha,Beta;
}

page 60119 "LT CUN List Plus"
{
    PageType = ListPlus;
    SourceTable = "LT CUN Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                label(PlusLabel) { Caption = 'Info'; }
                field(PlusOption; PlusOption) { OptionCaption = 'Alpha,Beta'; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        PlusOption := PlusOption::Beta;
    end;

    var
        PlusOption: Option Alpha,Beta;
}

page 60120 "LT CUN Navigate"
{
    PageType = NavigatePage;
    SourceTable = "LT CUN Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(NavOption; NavOption) { OptionCaption = 'Alpha,Beta'; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        NavOption := NavOption::Beta;
    end;

    var
        NavOption: Option Alpha,Beta;
}

page 60101 "LT CUN Formats"
{
    PageType = Card;
    SourceTable = "LT CUN Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(BlankOnField; Rec.Blank) { }
                field(BlankZeroCue; Rec.Plain) { BlankZero = true; }
                field(BlankPos; Rec.Plain) { BlankNumbers = BlankPos; }
                field(BlankNeg; Rec.Neg) { BlankNumbers = BlankNeg; }
                field(AutoFormat; Rec.Plain) { AutoFormatType = 10; AutoFormatExpression = '<Standard Format,0>'; }
                field(LongOption; Rec.Long) { }
            }
            cuegroup(Wide)
            {
                CuegroupLayout = Wide;
                field(WideBlankZero; Rec.Plain) { BlankZero = true; }
                field(WideBlankNeg; Rec.Neg) { BlankNumbers = BlankNeg; }
            }
        }
    }
}

page 60103 "LT CUN List"
{
    PageType = List;
    SourceTable = "LT CUN Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(ListVar; LongValue) { }
                field(ListExpr; LongValue + 0) { }
                field(ListBlankZero; Rec.Plain) { BlankZero = true; }
                field(ListBlankPos; Rec.Plain) { BlankNumbers = BlankPos; }
                field(ListOption; Rec.Long) { }
                field(ListHidden; Rec.Plain) { HideValue = true; }
                field(ListAutoFormat; Rec.Plain) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(ListHiddenDecimal; Rec.Plain + 0.5) { HideValue = true; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        LongValue := 1000;
    end;

    var
        LongValue: Integer;
}

codeunit 60100 "LT CUN Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit Assert;

    local procedure Initialize()
    var
        Row: Record "LT CUN Row";
    begin
        Row.DeleteAll();
        Row."No." := 'R1';
        Row.Blank := 1000;
        Row.Plain := 1000;
        Row.Neg := -100;
        Row.Long := 1000;
        Row.Insert();
    end;

    [Test]
    procedure NoSourceTable_Text()
    var
        Pg: TestPage "LT CUN No Source";
    begin
        Pg.OpenView();
        Assert.AreEqual('0', Pg.VarText.Value(), 'text');
    end;

    [Test]
    procedure NoSourceTable_Option()
    var
        Pg: TestPage "LT CUN No Source";
    begin
        Pg.OpenView();
        Assert.AreEqual('2', Pg.VarOption.Value(), 'option');
    end;

    [Test]
    procedure NoSourceTable_Label()
    var
        Pg: TestPage "LT CUN No Source";
    begin
        Pg.OpenView();
        Assert.AreEqual('Info', Pg.InfoLabel.Value(), 'label');
    end;

    [Test]
    procedure NoSourceTable_WideLabel()
    var
        Pg: TestPage "LT CUN No Source";
    begin
        Pg.OpenView();
        Assert.AreEqual('Wide info', Pg.WideLabel.Value(), 'wide label');
    end;

    [Test]
    procedure NoSourceTable_ListLabel()
    var
        Pg: TestPage "LT CUN No Source List";
    begin
        Pg.OpenView();
        Assert.AreEqual('0', Pg.ListLabel.Value(), 'label on a list');
    end;

    // The next four are refused, as on main.
    [Test]
    procedure NoSourceTable_ListWideOption()
    var
        Pg: TestPage "LT CUN No Source List";
    begin
        Pg.OpenView();
        Assert.AreEqual('0', Pg.WideListOption.Value(), 'wide option on a list');
    end;

    [Test]
    procedure ListPlus_Label()
    var
        Pg: TestPage "LT CUN List Plus";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual('Info', Pg.PlusLabel.Value(), 'label on a list plus');
    end;

    [Test]
    procedure ListPlus_VariableAfterFilterWithoutMatch()
    var
        Pg: TestPage "LT CUN List Plus";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('', Pg.PlusOption.Value(), 'variable without a row');
    end;

    [Test]
    procedure Navigate_OpenNew_Variable()
    var
        Pg: TestPage "LT CUN Navigate";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual('0', Pg.NavOption.Value(), 'variable after OpenNew');
    end;

    [Test]
    procedure NoSourceTable_Integers()
    var
        Pg: TestPage "LT CUN No Source";
    begin
        Pg.OpenView();
        Assert.AreEqual('5', Pg.VarInteger.Value(), 'integer');
        Assert.AreEqual('5', Pg.WideInteger.Value(), 'wide');
    end;

    [Test]
    procedure NoSourceTable_LongIntegers()
    var
        Pg: TestPage "LT CUN No Source";
    begin
        Pg.OpenView();
        Assert.AreEqual('999+', Pg.VarLong.Value(), 'long');
        Assert.AreEqual('999+', Pg.WideLong.Value(), 'wide');
    end;

    [Test]
    procedure BlankZero_LongInteger()
    var
        Pg: TestPage "LT CUN Formats";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual('999+', Pg.BlankOnField.Value(), 'on the field');
        Assert.AreEqual('999+', Pg.BlankZeroCue.Value(), 'on the control');
    end;

    [Test]
    procedure BlankNumbers_LongInteger()
    var
        Pg: TestPage "LT CUN Formats";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual('999+', Pg.BlankPos.Value(), 'positive');
        Assert.AreEqual('999+', Pg.BlankNeg.Value(), 'negative');
    end;

    [Test]
    procedure AutoFormat_LongInteger()
    var
        Pg: TestPage "LT CUN Formats";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual('999+', Pg.AutoFormat.Value(), 'auto format');
    end;

    [Test]
    procedure Wide_NumberFormats()
    var
        Pg: TestPage "LT CUN Formats";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual('999+', Pg.WideBlankZero.Value(), 'blank zero');
        Assert.AreEqual('999+', Pg.WideBlankNeg.Value(), 'blank negative');
    end;

    [Test]
    procedure LongOption()
    var
        Pg: TestPage "LT CUN Formats";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual('999+', Pg.LongOption.Value(), 'option');
    end;

    [Test]
    procedure List_LongIntegers()
    var
        Pg: TestPage "LT CUN List";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual('999+', Pg.ListVar.Value(), 'variable');
        Assert.AreEqual('999+', Pg.ListExpr.Value(), 'expression');
        Assert.AreEqual('999+', Pg.ListBlankZero.Value(), 'blank zero');
        Assert.AreEqual('999+', Pg.ListBlankPos.Value(), 'blank positive');
    end;

    [Test]
    procedure List_LongOption()
    var
        Pg: TestPage "LT CUN List";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual('999+', Pg.ListOption.Value(), 'option');
    end;

    [Test]
    procedure List_HiddenAndFormattedNumbers()
    var
        Pg: TestPage "LT CUN List";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual('999+', Pg.ListHidden.Value(), 'hidden');
        Assert.AreEqual('999+', Pg.ListAutoFormat.Value(), 'auto format');
        Assert.AreEqual('1,000.50', Pg.ListHiddenDecimal.Value(), 'hidden decimal');
    end;
}
