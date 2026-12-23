// Only the fields used by the corpus tests are needed for the standalone neighbor app.
table 55196 "Width Fields"
{
    TableType = Temporary;
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(3; "Integer Field"; Integer) { }
        field(14; "Option Field"; Option) { OptionMembers = " ",Draft,Active,Closed; }
        field(15; "Status Field"; Enum "Width Status") { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

enum 55197 "Width Status"
{
    Extensible = false;

    value(0; " ")
    {
        Caption = ' ';
    }
    value(1; Draft)
    {
        Caption = 'Draft';
    }
    value(2; Active)
    {
        Caption = 'Active';
    }
    value(3; Closed)
    {
        Caption = 'Closed';
    }
    value(4; Archived)
    {
        Caption = 'Archived';
    }
}

// local object: the CaptionClass on the Integer and Format in its validation trigger are the inputs under test.
table 55198 "FMT Integer Width Row"
{
    TableType = Temporary;
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Number; Integer)
        {
            CaptionClass = '3,Width';

            trigger OnValidate()
            begin
                Rec.Displayed := Format(Rec.Number, 3, 0);
            end;
        }
        field(3; Displayed; Text[30]) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 55195 "Integer Width Routes"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        WidthFixture: Record "Width Fields" temporary;
        WidthRow: Record "FMT Integer Width Row";
        GlobalNumber: Integer;

    // Keep the truncation control first so a preceding refusal on main cannot flag it.
    [Test]
    procedure Integer_Format_SignedTwoCut_KeepsMinus()
    // CLAIM: Formatting -3 at width 1 returns '-'.
    var
        Sample: Integer;
    begin
        Initialize();
        Sample := -3;
        CheckWidth('-', Format(Sample, 1));
    end;

    [Test]
    procedure Integer_Format_SignedThree_Kept()
    // CLAIM: Formatting -18 at width 3 in standard format zero returns '-18'.
    var
        Sample: Integer;
    begin
        Initialize();
        Sample := -18;
        CheckWidth('-18', Format(Sample, 3, 0));
    end;

    [Test]
    procedure Integer_Format_SignedTwo_Kept()
    // CLAIM: Formatting -3 at width 2 returns '-3'.
    var
        Sample: Integer;
    begin
        Initialize();
        Sample := -3;
        CheckWidth('-3', Format(Sample, 2));
    end;

    [Test]
    procedure Integer_Format_SignedEight_Kept()
    // CLAIM: Formatting -1234567 at width 8 returns '-1234567'.
    var
        Sample: Integer;
    begin
        Initialize();
        Sample := -1234567;
        CheckWidth('-1234567', Format(Sample, 8));
    end;

    [Test]
    procedure Integer_Format_SignedEightNegativeWidth_Kept()
    // CLAIM: Formatting -1234567 at width -8 in standard format zero returns '-1234567'.
    var
        Sample: Integer;
    begin
        Initialize();
        Sample := -1234567;
        CheckWidth('-1234567', Format(Sample, -8, 0));
    end;

    [Test]
    procedure Integer_Format_TwoDigits_Kept()
    // CLAIM: Formatting 43 at width 2 returns '43'.
    var
        Sample: Integer;
    begin
        Initialize();
        Sample := 43;
        CheckWidth('43', Format(Sample, 2));
    end;

    [Test]
    procedure Integer_Format_ThreeDigits_Kept()
    // CLAIM: Formatting 321 at width 3 returns '321'.
    var
        Sample: Integer;
    begin
        Initialize();
        Sample := 321;
        CheckWidth('321', Format(Sample, 3));
    end;

    [Test]
    procedure Integer_Format_ThreeDigitsNegativeWidth_Kept()
    // CLAIM: Formatting 321 at width -3 returns '321'.
    var
        Sample: Integer;
    begin
        Initialize();
        Sample := 321;
        CheckWidth('321', Format(Sample, -3));
    end;

    [Test]
    procedure Integer_Format_PositiveWidths_KeepDigits()
    // CLAIM: Every positive Integer width from one to ten digits preserves the digits with either length sign.
    begin
        Initialize();
        CheckExact(8, '8');
        CheckExact(42, '42');
        CheckExact(123, '123');
        CheckExact(4567, '4567');
        CheckExact(12345, '12345');
        CheckExact(123456, '123456');
        CheckExact(7654321, '7654321');
        CheckExact(12345678, '12345678');
        CheckExact(123456789, '123456789');
        CheckExact(2147483647, '2147483647');
    end;

    [Test]
    procedure Integer_Format_NegativeWidths_KeepSign()
    // CLAIM: The minus sign takes one position at every exact width from two to eleven.
    begin
        Initialize();
        CheckExact(-3, '-3');
        CheckExact(-18, '-18');
        CheckExact(-321, '-321');
        CheckExact(-4567, '-4567');
        CheckExact(-12345, '-12345');
        CheckExact(-123456, '-123456');
        CheckExact(-1234567, '-1234567');
        CheckExact(-12345678, '-12345678');
        CheckExact(-123456789, '-123456789');
        CheckExact(-2147483647, '-2147483647');
    end;

    [Test]
    procedure Integer_Format_Global_KeepsDigits()
    // CLAIM: A global Integer keeps all three digits at matching width.
    begin
        Initialize();
        GlobalNumber := 321;
        CheckWidth('321', Format(GlobalNumber, 3, 0));
    end;

    [Test]
    procedure Integer_Format_VarParameter_KeepsSign()
    // CLAIM: A var Integer retains its sign and digits at matching width.
    var
        Sample: Integer;
    begin
        Initialize();
        Sample := -18;
        CheckVarWidth(Sample);
    end;

    [Test]
    procedure Integer_Format_Field_KeepsDigits()
    // CLAIM: Format reads the three digits directly from an Integer field.
    begin
        Initialize();
        WidthFixture."Integer Field" := 321;
        CheckWidth('321', Format(WidthFixture."Integer Field", -3));
    end;

    [Test]
    procedure Integer_Format_CaptionClassField_KeepsSign()
    // CLAIM: An Integer field with CaptionClass keeps its sign at matching width.
    begin
        Initialize();
        WidthRow.Number := -18;
        CheckWidth('-18', Format(WidthRow.Number, 3, 0));
    end;

    [Test]
    procedure Integer_Format_ValidateTrigger_KeepsSign()
    // CLAIM: Formatting the field in its validation trigger returns the signed value.
    begin
        Initialize();
        WidthRow.Validate(Number, -18);
        CheckWidth('-18', WidthRow.Displayed);
    end;

    [Test]
    procedure Integer_Format_OptionOrdinal_KeepsDigit()
    // CLAIM: An Option assigned to an Integer formats as the ordinal at its matching width.
    var
        Ordinal: Integer;
    begin
        Initialize();
        WidthFixture."Option Field" := WidthFixture."Option Field"::Active;
        Ordinal := WidthFixture."Option Field";
        CheckWidth('2', Format(Ordinal, 1, 0));
    end;

    [Test]
    procedure Integer_Format_EnumOrdinal_KeepsDigit()
    // CLAIM: AsInteger on an enum field formats as its ordinal at its matching width.
    begin
        Initialize();
        WidthFixture."Status Field" := WidthFixture."Status Field"::Closed;
        CheckWidth('3', Format(WidthFixture."Status Field".AsInteger(), -1));
    end;

    [Test]
    procedure Integer_Format_ZeroBothSigns_KeepsDigit()
    // CLAIM: Zero occupies one character for both signs of the length with implicit and explicit format zero.
    begin
        Initialize();
        CheckExact(0, '0');
    end;

    local procedure CheckExact(Number: Integer; Expected: Text)
    var
        Width: Integer;
    begin
        Width := StrLen(Expected);
        CheckWidth(Expected, Format(Number, Width));
        CheckWidth(Expected, Format(Number, -Width));
        CheckWidth(Expected, Format(Number, Width, 0));
        CheckWidth(Expected, Format(Number, -Width, 0));
    end;

    local procedure CheckVarWidth(var Number: Integer)
    begin
        CheckWidth('-18', Format(Number, 3, 0));
    end;

    local procedure CheckWidth(Expected: Text; Actual: Text)
    begin
        if (StrLen(Actual) <> StrLen(Expected)) or (Actual <> Expected) then
            Error('Expected [%1], got [%2].', Expected, Actual);
    end;

    local procedure Initialize()
    begin
        WidthFixture.DeleteAll();
        WidthRow.DeleteAll();
        Clear(WidthFixture);
        Clear(WidthRow);
        Clear(GlobalNumber);
    end;
}
