// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/
//   dev-itpro/developer/properties/devenv-hidevalue-property (and devenv-autoformattype-property)
// Scope: in-scope (Cloud-compatible)
// Fixtures used: Assert; BC versions: 27.5+
//
// Area: the Value of a control in a plain and a wide cuegroup of a Card and a List with HideValue (true, a variable that is true and one
// that is false) for eight types, and with AutoFormatType 0, 1, 2, 10 and 11 and AutoFormatExpression alone on the control and on the
// table field, for five numbers.
// Result: a cue ignores all of them, alike on both page kinds. An Integer and the ordinal of an Option or an Enum show themselves, or
// `999+` with more than three characters, a BigInteger, a Boolean, a Text and a Date `0`, a Decimal its number, a label its caption.
// local object: the properties of the controls are what is under test
enum 70254 "TP Cue Hide Kind"
{
    Extensible = false;

    value(0; Zero) { }
    value(1; One) { }
    value(5; Five) { }
    value(999; Long) { }
    value(1000; Longer) { }
}

table 70254 "TP Cue Hide Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(10; IntValue; Integer) { }
        field(11; OptValue; Option) { OptionMembers = Zero,One,Two; }
        field(12; EnumValue; Enum "TP Cue Hide Kind") { }
        field(13; BigValue; BigInteger) { }
        field(14; BoolValue; Boolean) { }
        field(15; TxtValue; Text[30]) { }
        field(16; DtValue; Date) { }
        field(20; HideIt; Boolean) { }
        field(30; IntType0; Integer) { AutoFormatType = 0; }
        field(31; IntType1; Integer) { AutoFormatType = 1; AutoFormatExpression = ''; }
        field(32; IntType2; Integer) { AutoFormatType = 2; AutoFormatExpression = ''; }
        field(33; IntType10; Integer) { AutoFormatType = 10; AutoFormatExpression = '<Precision,2:2><Standard Format,0>'; }
        field(34; IntType10Text; Integer) { AutoFormatType = 10; AutoFormatExpression = '1,USD'; }
        field(35; IntType11; Integer) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
        field(36; IntExprOnly; Integer) { AutoFormatExpression = '<Precision,2:2><Standard Format,0>'; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 70254 "TP Cue Hide Card"
{
    PageType = Card;
    SourceTable = "TP Cue Hide Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(IntHide; Rec.IntValue) { HideValue = true; }
                field(OptHide; Rec.OptValue) { HideValue = true; }
                field(EnumHide; Rec.EnumValue) { HideValue = true; }
                field(BigHide; Rec.BigValue) { HideValue = true; }
                field(BoolHide; Rec.BoolValue) { HideValue = true; }
                field(TxtHide; Rec.TxtValue) { HideValue = true; }
                field(DtHide; Rec.DtValue) { HideValue = true; }
                field(IntHideVar; Rec.IntValue) { HideValue = HideNow; }
                field(OptHideVar; Rec.OptValue) { HideValue = HideNow; }
                field(EnumHideVar; Rec.EnumValue) { HideValue = HideNow; }
                field(BigHideVar; Rec.BigValue) { HideValue = HideNow; }
                field(BoolHideVar; Rec.BoolValue) { HideValue = HideNow; }
                field(TxtHideVar; Rec.TxtValue) { HideValue = HideNow; }
                field(DtHideVar; Rec.DtValue) { HideValue = HideNow; }
                field(IntVarHide; IntVar) { HideValue = true; }
                field(IntZeroHide; Rec.IntValue) { HideValue = true; BlankZero = true; }
                label(Info) { Caption = 'Info'; HideValue = true; }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;

                field(WIntHide; Rec.IntValue) { HideValue = true; }
                field(WBoolHide; Rec.BoolValue) { HideValue = true; }
                field(WTxtHide; Rec.TxtValue) { HideValue = true; }
                field(WIntHideVar; Rec.IntValue) { HideValue = HideNow; }
                field(WBoolHideVar; Rec.BoolValue) { HideValue = HideNow; }
                field(WTxtHideVar; Rec.TxtValue) { HideValue = HideNow; }
                field(WIntVarHide; IntVar) { HideValue = true; }
                field(WIntZeroHide; Rec.IntValue) { HideValue = true; BlankZero = true; }
                label(WInfo) { Caption = 'Wide info'; HideValue = true; }
            }
            cuegroup(AutoCues)
            {
                field(IntCtlType0; Rec.IntValue) { AutoFormatType = 0; }
                field(IntCtlType1; Rec.IntValue) { AutoFormatType = 1; AutoFormatExpression = ''; }
                field(IntCtlType2; Rec.IntValue) { AutoFormatType = 2; AutoFormatExpression = ''; }
                field(IntCtlType10; Rec.IntValue) { AutoFormatType = 10; AutoFormatExpression = '<Precision,2:2><Standard Format,0>'; }
                field(IntCtlType10Text; Rec.IntValue) { AutoFormatType = 10; AutoFormatExpression = '1,USD'; }
                field(IntCtlType11; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(IntCtlExprOnly; Rec.IntValue) { AutoFormatExpression = '<Precision,2:2><Standard Format,0>'; }
                field(OptCtlType1; Rec.OptValue) { AutoFormatType = 1; AutoFormatExpression = ''; }
                field(OptCtlType10; Rec.OptValue) { AutoFormatType = 10; AutoFormatExpression = '<Precision,2:2><Standard Format,0>'; }
                field(OptCtlType11; Rec.OptValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(IntFldType0; Rec.IntType0) { }
                field(IntFldType1; Rec.IntType1) { }
                field(IntFldType2; Rec.IntType2) { }
                field(IntFldType10; Rec.IntType10) { }
                field(IntFldType10Text; Rec.IntType10Text) { }
                field(IntFldType11; Rec.IntType11) { }
                field(IntFldExprOnly; Rec.IntExprOnly) { }
            }
            cuegroup(AutoWideCues)
            {
                CuegroupLayout = Wide;

                field(WIntCtlType0; Rec.IntValue) { AutoFormatType = 0; }
                field(WIntCtlType1; Rec.IntValue) { AutoFormatType = 1; AutoFormatExpression = ''; }
                field(WIntCtlType2; Rec.IntValue) { AutoFormatType = 2; AutoFormatExpression = ''; }
                field(WIntCtlType10; Rec.IntValue) { AutoFormatType = 10; AutoFormatExpression = '<Precision,2:2><Standard Format,0>'; }
                field(WIntCtlType10Text; Rec.IntValue) { AutoFormatType = 10; AutoFormatExpression = '1,USD'; }
                field(WIntCtlType11; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(WIntCtlExprOnly; Rec.IntValue) { AutoFormatExpression = '<Precision,2:2><Standard Format,0>'; }
                field(WIntFldType0; Rec.IntType0) { }
                field(WIntFldType1; Rec.IntType1) { }
                field(WIntFldType2; Rec.IntType2) { }
                field(WIntFldType10; Rec.IntType10) { }
                field(WIntFldType10Text; Rec.IntType10Text) { }
                field(WIntFldType11; Rec.IntType11) { }
                field(WIntFldExprOnly; Rec.IntExprOnly) { }
            }
            group(General)
            {
                field(IntPlainHide; Rec.IntValue) { HideValue = true; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        HideNow := Rec.HideIt;
        IntVar := Rec.IntValue;
    end;

    var
        HideNow: Boolean;
        IntVar: Integer;
}

codeunit 70254 "TP Cue Hide Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;

    local procedure Initialize()
    var
        Row: Record "TP Cue Hide Row";
    begin
        Row.DeleteAll();
    end;

    local procedure Store(Number: Integer; HideIt: Boolean)
    var
        Row: Record "TP Cue Hide Row";
    begin
        Row."No." := 'R1';
        Row.IntValue := Number;
        Row.OptValue := Number;
        if Number > 0 then
            Row.EnumValue := Enum::"TP Cue Hide Kind".FromInteger(Number);
        Row.BigValue := Number;
        Row.BoolValue := Number <> 0;
        Row.TxtValue := 'Alpha';
        Row.DtValue := 20260131D;
        Row.HideIt := HideIt;
        Row.IntType0 := Number;
        Row.IntType1 := Number;
        Row.IntType2 := Number;
        Row.IntType10 := Number;
        Row.IntType10Text := Number;
        Row.IntType11 := Number;
        Row.IntExprOnly := Number;
        Row.Insert();
    end;

    // HideValue = true in a plain cuegroup, then on a control outside one.
    [Test]
    procedure Card_HideTrue_Plain_0()
    var
        Pg: TestPage "TP Cue Hide Card";
        Shown: Text;
    begin
        Initialize();
        Store(0, false);
        Pg.OpenView();
        Shown += 'IntHide=' + Pg.IntHide.Value() + ';';
        Shown += 'OptHide=' + Pg.OptHide.Value() + ';';
        Shown += 'EnumHide=' + Pg.EnumHide.Value() + ';';
        Shown += 'BigHide=' + Pg.BigHide.Value() + ';';
        Shown += 'BoolHide=' + Pg.BoolHide.Value() + ';';
        Shown += 'TxtHide=' + Pg.TxtHide.Value() + ';';
        Shown += 'DtHide=' + Pg.DtHide.Value() + ';';
        Shown += 'IntVarHide=' + Pg.IntVarHide.Value() + ';';
        Shown += 'IntZeroHide=' + Pg.IntZeroHide.Value() + ';';
        Shown += 'Info=' + Pg.Info.Value() + ';';
        Shown += 'IntPlainHide=' + Pg.IntPlainHide.Value() + ';';
        Pg.Close();
        Assert.AreEqual(
            'IntHide=0;OptHide=0;EnumHide=0;BigHide=0;BoolHide=0;TxtHide=0;DtHide=0;IntVarHide=0;IntZeroHide=0;Info=Info;IntPlainHide=;',
            Shown, 'Value of each control');
    end;

    // HideValue = true in a wide cuegroup.
    [Test]
    procedure Card_HideTrue_Wide_0()
    var
        Pg: TestPage "TP Cue Hide Card";
        Shown: Text;
    begin
        Initialize();
        Store(0, false);
        Pg.OpenView();
        Shown += 'WIntHide=' + Pg.WIntHide.Value() + ';';
        Shown += 'WBoolHide=' + Pg.WBoolHide.Value() + ';';
        Shown += 'WTxtHide=' + Pg.WTxtHide.Value() + ';';
        Shown += 'WIntVarHide=' + Pg.WIntVarHide.Value() + ';';
        Shown += 'WIntZeroHide=' + Pg.WIntZeroHide.Value() + ';';
        Shown += 'WInfo=' + Pg.WInfo.Value() + ';';
        Pg.Close();
        Assert.AreEqual(
            'WIntHide=0;WBoolHide=0;WTxtHide=0;WIntVarHide=0;WIntZeroHide=0;WInfo=Wide info;',
            Shown, 'Value of each control');
    end;

    // HideValue = a variable the row sets to true.
    [Test]
    procedure Card_HideVariableTrue_0()
    var
        Pg: TestPage "TP Cue Hide Card";
        Shown: Text;
    begin
        Initialize();
        Store(0, true);
        Pg.OpenView();
        Shown += 'IntHideVar=' + Pg.IntHideVar.Value() + ';';
        Shown += 'OptHideVar=' + Pg.OptHideVar.Value() + ';';
        Shown += 'EnumHideVar=' + Pg.EnumHideVar.Value() + ';';
        Shown += 'BigHideVar=' + Pg.BigHideVar.Value() + ';';
        Shown += 'BoolHideVar=' + Pg.BoolHideVar.Value() + ';';
        Shown += 'TxtHideVar=' + Pg.TxtHideVar.Value() + ';';
        Shown += 'DtHideVar=' + Pg.DtHideVar.Value() + ';';
        Shown += 'WIntHideVar=' + Pg.WIntHideVar.Value() + ';';
        Shown += 'WBoolHideVar=' + Pg.WBoolHideVar.Value() + ';';
        Shown += 'WTxtHideVar=' + Pg.WTxtHideVar.Value() + ';';
        Pg.Close();
        Assert.AreEqual(
            'IntHideVar=0;OptHideVar=0;EnumHideVar=0;BigHideVar=0;BoolHideVar=0;TxtHideVar=0;DtHideVar=0;WIntHideVar=0;WBoolHideVar=0;WTxtHideVar=0;',
            Shown, 'Value of each control');
    end;

    // HideValue = a variable the row sets to false.
    [Test]
    procedure Card_HideVariableFalse_0()
    var
        Pg: TestPage "TP Cue Hide Card";
        Shown: Text;
    begin
        Initialize();
        Store(0, false);
        Pg.OpenView();
        Shown += 'IntHideVar=' + Pg.IntHideVar.Value() + ';';
        Shown += 'OptHideVar=' + Pg.OptHideVar.Value() + ';';
        Shown += 'EnumHideVar=' + Pg.EnumHideVar.Value() + ';';
        Shown += 'BigHideVar=' + Pg.BigHideVar.Value() + ';';
        Shown += 'BoolHideVar=' + Pg.BoolHideVar.Value() + ';';
        Shown += 'TxtHideVar=' + Pg.TxtHideVar.Value() + ';';
        Shown += 'DtHideVar=' + Pg.DtHideVar.Value() + ';';
        Shown += 'WIntHideVar=' + Pg.WIntHideVar.Value() + ';';
        Shown += 'WBoolHideVar=' + Pg.WBoolHideVar.Value() + ';';
        Shown += 'WTxtHideVar=' + Pg.WTxtHideVar.Value() + ';';
        Pg.Close();
        Assert.AreEqual(
            'IntHideVar=0;OptHideVar=0;EnumHideVar=0;BigHideVar=0;BoolHideVar=0;TxtHideVar=0;DtHideVar=0;WIntHideVar=0;WBoolHideVar=0;WTxtHideVar=0;',
            Shown, 'Value of each control');
    end;

    // The AutoFormat properties in a plain cuegroup.
    [Test]
    procedure Card_AutoFormat_Plain_0()
    var
        Pg: TestPage "TP Cue Hide Card";
        Shown: Text;
    begin
        Initialize();
        Store(0, false);
        Pg.OpenView();
        Shown += 'IntCtlType0=' + Pg.IntCtlType0.Value() + ';';
        Shown += 'IntCtlType1=' + Pg.IntCtlType1.Value() + ';';
        Shown += 'IntCtlType2=' + Pg.IntCtlType2.Value() + ';';
        Shown += 'IntCtlType10=' + Pg.IntCtlType10.Value() + ';';
        Shown += 'IntCtlType10Text=' + Pg.IntCtlType10Text.Value() + ';';
        Shown += 'IntCtlType11=' + Pg.IntCtlType11.Value() + ';';
        Shown += 'IntCtlExprOnly=' + Pg.IntCtlExprOnly.Value() + ';';
        Shown += 'OptCtlType1=' + Pg.OptCtlType1.Value() + ';';
        Shown += 'OptCtlType10=' + Pg.OptCtlType10.Value() + ';';
        Shown += 'OptCtlType11=' + Pg.OptCtlType11.Value() + ';';
        Shown += 'IntFldType0=' + Pg.IntFldType0.Value() + ';';
        Shown += 'IntFldType1=' + Pg.IntFldType1.Value() + ';';
        Shown += 'IntFldType2=' + Pg.IntFldType2.Value() + ';';
        Shown += 'IntFldType10=' + Pg.IntFldType10.Value() + ';';
        Shown += 'IntFldType10Text=' + Pg.IntFldType10Text.Value() + ';';
        Shown += 'IntFldType11=' + Pg.IntFldType11.Value() + ';';
        Shown += 'IntFldExprOnly=' + Pg.IntFldExprOnly.Value() + ';';
        Pg.Close();
        Assert.AreEqual(
            'IntCtlType0=0;IntCtlType1=0;IntCtlType2=0;IntCtlType10=0;IntCtlType10Text=0;IntCtlType11=0;IntCtlExprOnly=0;OptCtlType1=0;OptCtlType10=0;OptCtlType11=0;IntFldType0=0;IntFldType1=0;IntFldType2=0;IntFldType10=0;IntFldType10Text=0;IntFldType11=0;IntFldExprOnly=0;',
            Shown, 'Value of each control');
    end;

    // The AutoFormat properties in a wide cuegroup.
    [Test]
    procedure Card_AutoFormat_Wide_0()
    var
        Pg: TestPage "TP Cue Hide Card";
        Shown: Text;
    begin
        Initialize();
        Store(0, false);
        Pg.OpenView();
        Shown += 'WIntCtlType0=' + Pg.WIntCtlType0.Value() + ';';
        Shown += 'WIntCtlType1=' + Pg.WIntCtlType1.Value() + ';';
        Shown += 'WIntCtlType2=' + Pg.WIntCtlType2.Value() + ';';
        Shown += 'WIntCtlType10=' + Pg.WIntCtlType10.Value() + ';';
        Shown += 'WIntCtlType10Text=' + Pg.WIntCtlType10Text.Value() + ';';
        Shown += 'WIntCtlType11=' + Pg.WIntCtlType11.Value() + ';';
        Shown += 'WIntCtlExprOnly=' + Pg.WIntCtlExprOnly.Value() + ';';
        Shown += 'WIntFldType0=' + Pg.WIntFldType0.Value() + ';';
        Shown += 'WIntFldType1=' + Pg.WIntFldType1.Value() + ';';
        Shown += 'WIntFldType2=' + Pg.WIntFldType2.Value() + ';';
        Shown += 'WIntFldType10=' + Pg.WIntFldType10.Value() + ';';
        Shown += 'WIntFldType10Text=' + Pg.WIntFldType10Text.Value() + ';';
        Shown += 'WIntFldType11=' + Pg.WIntFldType11.Value() + ';';
        Shown += 'WIntFldExprOnly=' + Pg.WIntFldExprOnly.Value() + ';';
        Pg.Close();
        Assert.AreEqual(
            'WIntCtlType0=0;WIntCtlType1=0;WIntCtlType2=0;WIntCtlType10=0;WIntCtlType10Text=0;WIntCtlType11=0;WIntCtlExprOnly=0;WIntFldType0=0;WIntFldType1=0;WIntFldType2=0;WIntFldType10=0;WIntFldType10Text=0;WIntFldType11=0;WIntFldExprOnly=0;',
            Shown, 'Value of each control');
    end;

    // HideValue = true in a plain cuegroup, then on a control outside one.
    [Test]
    procedure Card_HideTrue_Plain_5()
    var
        Pg: TestPage "TP Cue Hide Card";
        Shown: Text;
    begin
        Initialize();
        Store(5, false);
        Pg.OpenView();
        Shown += 'IntHide=' + Pg.IntHide.Value() + ';';
        Shown += 'OptHide=' + Pg.OptHide.Value() + ';';
        Shown += 'EnumHide=' + Pg.EnumHide.Value() + ';';
        Shown += 'BigHide=' + Pg.BigHide.Value() + ';';
        Shown += 'BoolHide=' + Pg.BoolHide.Value() + ';';
        Shown += 'TxtHide=' + Pg.TxtHide.Value() + ';';
        Shown += 'DtHide=' + Pg.DtHide.Value() + ';';
        Shown += 'IntVarHide=' + Pg.IntVarHide.Value() + ';';
        Shown += 'IntZeroHide=' + Pg.IntZeroHide.Value() + ';';
        Shown += 'Info=' + Pg.Info.Value() + ';';
        Shown += 'IntPlainHide=' + Pg.IntPlainHide.Value() + ';';
        Pg.Close();
        Assert.AreEqual(
            'IntHide=5;OptHide=5;EnumHide=5;BigHide=0;BoolHide=0;TxtHide=0;DtHide=0;IntVarHide=5;IntZeroHide=5;Info=Info;IntPlainHide=;',
            Shown, 'Value of each control');
    end;

    // HideValue = true in a wide cuegroup.
    [Test]
    procedure Card_HideTrue_Wide_5()
    var
        Pg: TestPage "TP Cue Hide Card";
        Shown: Text;
    begin
        Initialize();
        Store(5, false);
        Pg.OpenView();
        Shown += 'WIntHide=' + Pg.WIntHide.Value() + ';';
        Shown += 'WBoolHide=' + Pg.WBoolHide.Value() + ';';
        Shown += 'WTxtHide=' + Pg.WTxtHide.Value() + ';';
        Shown += 'WIntVarHide=' + Pg.WIntVarHide.Value() + ';';
        Shown += 'WIntZeroHide=' + Pg.WIntZeroHide.Value() + ';';
        Shown += 'WInfo=' + Pg.WInfo.Value() + ';';
        Pg.Close();
        Assert.AreEqual(
            'WIntHide=5;WBoolHide=0;WTxtHide=0;WIntVarHide=5;WIntZeroHide=5;WInfo=Wide info;',
            Shown, 'Value of each control');
    end;

    // HideValue = a variable the row sets to true.
    [Test]
    procedure Card_HideVariableTrue_5()
    var
        Pg: TestPage "TP Cue Hide Card";
        Shown: Text;
    begin
        Initialize();
        Store(5, true);
        Pg.OpenView();
        Shown += 'IntHideVar=' + Pg.IntHideVar.Value() + ';';
        Shown += 'OptHideVar=' + Pg.OptHideVar.Value() + ';';
        Shown += 'EnumHideVar=' + Pg.EnumHideVar.Value() + ';';
        Shown += 'BigHideVar=' + Pg.BigHideVar.Value() + ';';
        Shown += 'BoolHideVar=' + Pg.BoolHideVar.Value() + ';';
        Shown += 'TxtHideVar=' + Pg.TxtHideVar.Value() + ';';
        Shown += 'DtHideVar=' + Pg.DtHideVar.Value() + ';';
        Shown += 'WIntHideVar=' + Pg.WIntHideVar.Value() + ';';
        Shown += 'WBoolHideVar=' + Pg.WBoolHideVar.Value() + ';';
        Shown += 'WTxtHideVar=' + Pg.WTxtHideVar.Value() + ';';
        Pg.Close();
        Assert.AreEqual(
            'IntHideVar=5;OptHideVar=5;EnumHideVar=5;BigHideVar=0;BoolHideVar=0;TxtHideVar=0;DtHideVar=0;WIntHideVar=5;WBoolHideVar=0;WTxtHideVar=0;',
            Shown, 'Value of each control');
    end;

    // HideValue = a variable the row sets to false.
    [Test]
    procedure Card_HideVariableFalse_5()
    var
        Pg: TestPage "TP Cue Hide Card";
        Shown: Text;
    begin
        Initialize();
        Store(5, false);
        Pg.OpenView();
        Shown += 'IntHideVar=' + Pg.IntHideVar.Value() + ';';
        Shown += 'OptHideVar=' + Pg.OptHideVar.Value() + ';';
        Shown += 'EnumHideVar=' + Pg.EnumHideVar.Value() + ';';
        Shown += 'BigHideVar=' + Pg.BigHideVar.Value() + ';';
        Shown += 'BoolHideVar=' + Pg.BoolHideVar.Value() + ';';
        Shown += 'TxtHideVar=' + Pg.TxtHideVar.Value() + ';';
        Shown += 'DtHideVar=' + Pg.DtHideVar.Value() + ';';
        Shown += 'WIntHideVar=' + Pg.WIntHideVar.Value() + ';';
        Shown += 'WBoolHideVar=' + Pg.WBoolHideVar.Value() + ';';
        Shown += 'WTxtHideVar=' + Pg.WTxtHideVar.Value() + ';';
        Pg.Close();
        Assert.AreEqual(
            'IntHideVar=5;OptHideVar=5;EnumHideVar=5;BigHideVar=0;BoolHideVar=0;TxtHideVar=0;DtHideVar=0;WIntHideVar=5;WBoolHideVar=0;WTxtHideVar=0;',
            Shown, 'Value of each control');
    end;

    // The AutoFormat properties in a plain cuegroup.
    [Test]
    procedure Card_AutoFormat_Plain_5()
    var
        Pg: TestPage "TP Cue Hide Card";
        Shown: Text;
    begin
        Initialize();
        Store(5, false);
        Pg.OpenView();
        Shown += 'IntCtlType0=' + Pg.IntCtlType0.Value() + ';';
        Shown += 'IntCtlType1=' + Pg.IntCtlType1.Value() + ';';
        Shown += 'IntCtlType2=' + Pg.IntCtlType2.Value() + ';';
        Shown += 'IntCtlType10=' + Pg.IntCtlType10.Value() + ';';
        Shown += 'IntCtlType10Text=' + Pg.IntCtlType10Text.Value() + ';';
        Shown += 'IntCtlType11=' + Pg.IntCtlType11.Value() + ';';
        Shown += 'IntCtlExprOnly=' + Pg.IntCtlExprOnly.Value() + ';';
        Shown += 'OptCtlType1=' + Pg.OptCtlType1.Value() + ';';
        Shown += 'OptCtlType10=' + Pg.OptCtlType10.Value() + ';';
        Shown += 'OptCtlType11=' + Pg.OptCtlType11.Value() + ';';
        Shown += 'IntFldType0=' + Pg.IntFldType0.Value() + ';';
        Shown += 'IntFldType1=' + Pg.IntFldType1.Value() + ';';
        Shown += 'IntFldType2=' + Pg.IntFldType2.Value() + ';';
        Shown += 'IntFldType10=' + Pg.IntFldType10.Value() + ';';
        Shown += 'IntFldType10Text=' + Pg.IntFldType10Text.Value() + ';';
        Shown += 'IntFldType11=' + Pg.IntFldType11.Value() + ';';
        Shown += 'IntFldExprOnly=' + Pg.IntFldExprOnly.Value() + ';';
        Pg.Close();
        Assert.AreEqual(
            'IntCtlType0=5;IntCtlType1=5;IntCtlType2=5;IntCtlType10=5;IntCtlType10Text=5;IntCtlType11=5;IntCtlExprOnly=5;OptCtlType1=5;OptCtlType10=5;OptCtlType11=5;IntFldType0=5;IntFldType1=5;IntFldType2=5;IntFldType10=5;IntFldType10Text=5;IntFldType11=5;IntFldExprOnly=5;',
            Shown, 'Value of each control');
    end;

    // The AutoFormat properties in a wide cuegroup.
    [Test]
    procedure Card_AutoFormat_Wide_5()
    var
        Pg: TestPage "TP Cue Hide Card";
        Shown: Text;
    begin
        Initialize();
        Store(5, false);
        Pg.OpenView();
        Shown += 'WIntCtlType0=' + Pg.WIntCtlType0.Value() + ';';
        Shown += 'WIntCtlType1=' + Pg.WIntCtlType1.Value() + ';';
        Shown += 'WIntCtlType2=' + Pg.WIntCtlType2.Value() + ';';
        Shown += 'WIntCtlType10=' + Pg.WIntCtlType10.Value() + ';';
        Shown += 'WIntCtlType10Text=' + Pg.WIntCtlType10Text.Value() + ';';
        Shown += 'WIntCtlType11=' + Pg.WIntCtlType11.Value() + ';';
        Shown += 'WIntCtlExprOnly=' + Pg.WIntCtlExprOnly.Value() + ';';
        Shown += 'WIntFldType0=' + Pg.WIntFldType0.Value() + ';';
        Shown += 'WIntFldType1=' + Pg.WIntFldType1.Value() + ';';
        Shown += 'WIntFldType2=' + Pg.WIntFldType2.Value() + ';';
        Shown += 'WIntFldType10=' + Pg.WIntFldType10.Value() + ';';
        Shown += 'WIntFldType10Text=' + Pg.WIntFldType10Text.Value() + ';';
        Shown += 'WIntFldType11=' + Pg.WIntFldType11.Value() + ';';
        Shown += 'WIntFldExprOnly=' + Pg.WIntFldExprOnly.Value() + ';';
        Pg.Close();
        Assert.AreEqual(
            'WIntCtlType0=5;WIntCtlType1=5;WIntCtlType2=5;WIntCtlType10=5;WIntCtlType10Text=5;WIntCtlType11=5;WIntCtlExprOnly=5;WIntFldType0=5;WIntFldType1=5;WIntFldType2=5;WIntFldType10=5;WIntFldType10Text=5;WIntFldType11=5;WIntFldExprOnly=5;',
            Shown, 'Value of each control');
    end;

    // HideValue = true in a plain cuegroup, then on a control outside one.
    [Test]
    procedure Card_HideTrue_Plain_1000()
    var
        Pg: TestPage "TP Cue Hide Card";
        Shown: Text;
    begin
        Initialize();
        Store(1000, false);
        Pg.OpenView();
        Shown += 'IntHide=' + Pg.IntHide.Value() + ';';
        Shown += 'OptHide=' + Pg.OptHide.Value() + ';';
        Shown += 'EnumHide=' + Pg.EnumHide.Value() + ';';
        Shown += 'BigHide=' + Pg.BigHide.Value() + ';';
        Shown += 'BoolHide=' + Pg.BoolHide.Value() + ';';
        Shown += 'TxtHide=' + Pg.TxtHide.Value() + ';';
        Shown += 'DtHide=' + Pg.DtHide.Value() + ';';
        Shown += 'IntVarHide=' + Pg.IntVarHide.Value() + ';';
        Shown += 'IntZeroHide=' + Pg.IntZeroHide.Value() + ';';
        Shown += 'Info=' + Pg.Info.Value() + ';';
        Shown += 'IntPlainHide=' + Pg.IntPlainHide.Value() + ';';
        Pg.Close();
        Assert.AreEqual(
            'IntHide=999+;OptHide=999+;EnumHide=999+;BigHide=0;BoolHide=0;TxtHide=0;DtHide=0;IntVarHide=999+;IntZeroHide=999+;Info=Info;IntPlainHide=;',
            Shown, 'Value of each control');
    end;

    // HideValue = true in a wide cuegroup.
    [Test]
    procedure Card_HideTrue_Wide_1000()
    var
        Pg: TestPage "TP Cue Hide Card";
        Shown: Text;
    begin
        Initialize();
        Store(1000, false);
        Pg.OpenView();
        Shown += 'WIntHide=' + Pg.WIntHide.Value() + ';';
        Shown += 'WBoolHide=' + Pg.WBoolHide.Value() + ';';
        Shown += 'WTxtHide=' + Pg.WTxtHide.Value() + ';';
        Shown += 'WIntVarHide=' + Pg.WIntVarHide.Value() + ';';
        Shown += 'WIntZeroHide=' + Pg.WIntZeroHide.Value() + ';';
        Shown += 'WInfo=' + Pg.WInfo.Value() + ';';
        Pg.Close();
        Assert.AreEqual(
            'WIntHide=999+;WBoolHide=0;WTxtHide=0;WIntVarHide=999+;WIntZeroHide=999+;WInfo=Wide info;',
            Shown, 'Value of each control');
    end;

    // HideValue = a variable the row sets to true.
    [Test]
    procedure Card_HideVariableTrue_1000()
    var
        Pg: TestPage "TP Cue Hide Card";
        Shown: Text;
    begin
        Initialize();
        Store(1000, true);
        Pg.OpenView();
        Shown += 'IntHideVar=' + Pg.IntHideVar.Value() + ';';
        Shown += 'OptHideVar=' + Pg.OptHideVar.Value() + ';';
        Shown += 'EnumHideVar=' + Pg.EnumHideVar.Value() + ';';
        Shown += 'BigHideVar=' + Pg.BigHideVar.Value() + ';';
        Shown += 'BoolHideVar=' + Pg.BoolHideVar.Value() + ';';
        Shown += 'TxtHideVar=' + Pg.TxtHideVar.Value() + ';';
        Shown += 'DtHideVar=' + Pg.DtHideVar.Value() + ';';
        Shown += 'WIntHideVar=' + Pg.WIntHideVar.Value() + ';';
        Shown += 'WBoolHideVar=' + Pg.WBoolHideVar.Value() + ';';
        Shown += 'WTxtHideVar=' + Pg.WTxtHideVar.Value() + ';';
        Pg.Close();
        Assert.AreEqual(
            'IntHideVar=999+;OptHideVar=999+;EnumHideVar=999+;BigHideVar=0;BoolHideVar=0;TxtHideVar=0;DtHideVar=0;WIntHideVar=999+;WBoolHideVar=0;WTxtHideVar=0;',
            Shown, 'Value of each control');
    end;

    // HideValue = a variable the row sets to false.
    [Test]
    procedure Card_HideVariableFalse_1000()
    var
        Pg: TestPage "TP Cue Hide Card";
        Shown: Text;
    begin
        Initialize();
        Store(1000, false);
        Pg.OpenView();
        Shown += 'IntHideVar=' + Pg.IntHideVar.Value() + ';';
        Shown += 'OptHideVar=' + Pg.OptHideVar.Value() + ';';
        Shown += 'EnumHideVar=' + Pg.EnumHideVar.Value() + ';';
        Shown += 'BigHideVar=' + Pg.BigHideVar.Value() + ';';
        Shown += 'BoolHideVar=' + Pg.BoolHideVar.Value() + ';';
        Shown += 'TxtHideVar=' + Pg.TxtHideVar.Value() + ';';
        Shown += 'DtHideVar=' + Pg.DtHideVar.Value() + ';';
        Shown += 'WIntHideVar=' + Pg.WIntHideVar.Value() + ';';
        Shown += 'WBoolHideVar=' + Pg.WBoolHideVar.Value() + ';';
        Shown += 'WTxtHideVar=' + Pg.WTxtHideVar.Value() + ';';
        Pg.Close();
        Assert.AreEqual(
            'IntHideVar=999+;OptHideVar=999+;EnumHideVar=999+;BigHideVar=0;BoolHideVar=0;TxtHideVar=0;DtHideVar=0;WIntHideVar=999+;WBoolHideVar=0;WTxtHideVar=0;',
            Shown, 'Value of each control');
    end;

    // The AutoFormat properties in a plain cuegroup.
    [Test]
    procedure Card_AutoFormat_Plain_1000()
    var
        Pg: TestPage "TP Cue Hide Card";
        Shown: Text;
    begin
        Initialize();
        Store(1000, false);
        Pg.OpenView();
        Shown += 'IntCtlType0=' + Pg.IntCtlType0.Value() + ';';
        Shown += 'IntCtlType1=' + Pg.IntCtlType1.Value() + ';';
        Shown += 'IntCtlType2=' + Pg.IntCtlType2.Value() + ';';
        Shown += 'IntCtlType10=' + Pg.IntCtlType10.Value() + ';';
        Shown += 'IntCtlType10Text=' + Pg.IntCtlType10Text.Value() + ';';
        Shown += 'IntCtlType11=' + Pg.IntCtlType11.Value() + ';';
        Shown += 'IntCtlExprOnly=' + Pg.IntCtlExprOnly.Value() + ';';
        Shown += 'OptCtlType1=' + Pg.OptCtlType1.Value() + ';';
        Shown += 'OptCtlType10=' + Pg.OptCtlType10.Value() + ';';
        Shown += 'OptCtlType11=' + Pg.OptCtlType11.Value() + ';';
        Shown += 'IntFldType0=' + Pg.IntFldType0.Value() + ';';
        Shown += 'IntFldType1=' + Pg.IntFldType1.Value() + ';';
        Shown += 'IntFldType2=' + Pg.IntFldType2.Value() + ';';
        Shown += 'IntFldType10=' + Pg.IntFldType10.Value() + ';';
        Shown += 'IntFldType10Text=' + Pg.IntFldType10Text.Value() + ';';
        Shown += 'IntFldType11=' + Pg.IntFldType11.Value() + ';';
        Shown += 'IntFldExprOnly=' + Pg.IntFldExprOnly.Value() + ';';
        Pg.Close();
        Assert.AreEqual(
            'IntCtlType0=999+;IntCtlType1=999+;IntCtlType2=999+;IntCtlType10=999+;IntCtlType10Text=999+;IntCtlType11=999+;IntCtlExprOnly=999+;OptCtlType1=999+;OptCtlType10=999+;OptCtlType11=999+;IntFldType0=999+;IntFldType1=999+;IntFldType2=999+;IntFldType10=999+;IntFldType10Text=999+;IntFldType11=999+;IntFldExprOnly=999+;',
            Shown, 'Value of each control');
    end;

    // The AutoFormat properties in a wide cuegroup.
    [Test]
    procedure Card_AutoFormat_Wide_1000()
    var
        Pg: TestPage "TP Cue Hide Card";
        Shown: Text;
    begin
        Initialize();
        Store(1000, false);
        Pg.OpenView();
        Shown += 'WIntCtlType0=' + Pg.WIntCtlType0.Value() + ';';
        Shown += 'WIntCtlType1=' + Pg.WIntCtlType1.Value() + ';';
        Shown += 'WIntCtlType2=' + Pg.WIntCtlType2.Value() + ';';
        Shown += 'WIntCtlType10=' + Pg.WIntCtlType10.Value() + ';';
        Shown += 'WIntCtlType10Text=' + Pg.WIntCtlType10Text.Value() + ';';
        Shown += 'WIntCtlType11=' + Pg.WIntCtlType11.Value() + ';';
        Shown += 'WIntCtlExprOnly=' + Pg.WIntCtlExprOnly.Value() + ';';
        Shown += 'WIntFldType0=' + Pg.WIntFldType0.Value() + ';';
        Shown += 'WIntFldType1=' + Pg.WIntFldType1.Value() + ';';
        Shown += 'WIntFldType2=' + Pg.WIntFldType2.Value() + ';';
        Shown += 'WIntFldType10=' + Pg.WIntFldType10.Value() + ';';
        Shown += 'WIntFldType10Text=' + Pg.WIntFldType10Text.Value() + ';';
        Shown += 'WIntFldType11=' + Pg.WIntFldType11.Value() + ';';
        Shown += 'WIntFldExprOnly=' + Pg.WIntFldExprOnly.Value() + ';';
        Pg.Close();
        Assert.AreEqual(
            'WIntCtlType0=999+;WIntCtlType1=999+;WIntCtlType2=999+;WIntCtlType10=999+;WIntCtlType10Text=999+;WIntCtlType11=999+;WIntCtlExprOnly=999+;WIntFldType0=999+;WIntFldType1=999+;WIntFldType2=999+;WIntFldType10=999+;WIntFldType10Text=999+;WIntFldType11=999+;WIntFldExprOnly=999+;',
            Shown, 'Value of each control');
    end;
}
