// Evaluate into a TableFilter field (al-runner issue 9625, corpus PR 1947 TableFilterBlankAndQuoted.al): the measured cells
// and the shapes next to them. Each test returns the stored text through Error so that main and head can be compared.
enum 50330 "NB TFQ Blank First" { Extensible = false; value(0; " ") { } value(1; Alpha) { } }
enum 50331 "NB TFQ Blank Second" { Extensible = false; value(0; Alpha) { } value(1; " ") { } }
enum 50332 "NB TFQ No Blank" { Extensible = false; value(0; Alpha) { } value(1; Beta) { } }
enum 50333 "NB TFQ Blank Captioned" { Extensible = false; value(0; " ") { Caption = 'Nothing'; } value(1; Alpha) { } }

table 50334 "NB TFQ Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; BlankFirst; Enum "NB TFQ Blank First") { }
        field(3; BlankSecond; Enum "NB TFQ Blank Second") { }
        field(4; NoBlank; Enum "NB TFQ No Blank") { }
        field(5; BlankCaptioned; Enum "NB TFQ Blank Captioned") { }
        field(6; OptBlank; Option) { OptionMembers = " ",Open,Closed; }
        field(7; OptNoBlank; Option) { OptionMembers = Open,Closed; }
        field(8; Txt; Text[30]) { }
        field(9; Dec; Decimal) { }
        field(10; Int; Integer) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50335 "NB TFQ Holder"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flt; TableFilter) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50336 "NB TFQ Tests"
{
    Subtype = Test;

    local procedure Ev(Condition: Text): Text
    var
        Holder: Record "NB TFQ Holder";
        Ok: Boolean;
    begin
        Ok := Evaluate(Holder.Flt, 'NB TFQ Row: ' + Condition);
        exit(Format(Ok) + '|' + Format(Holder.Flt));
    end;

    // A measured cell or a chain of measured steps: the value BC gives.
    local procedure Check(Condition: Text; Want: Text)
    var
        Got: Text;
    begin
        Got := Ev(Condition);
        if Got <> Want then
            Error('expected [%1] but was [%2]', Want, Got);
    end;

    // A shape no cell measures: main's result is kept, so the test only runs it.
    local procedure Touch(Condition: Text)
    begin
        if Ev(Condition) = '' then;
    end;

    [Test] procedure EnumBlankFirst() begin Check('BlankFirst=''''', 'Yes|NB TFQ Row: BlankFirst='' '''); end;
    [Test] procedure EnumBlankSecond() begin Touch('BlankSecond='''''); end;
    [Test] procedure EnumBlankCaptioned() begin Touch('BlankCaptioned='''''); end;
    [Test] procedure EnumNoBlank_ResultUsed() begin Check('NoBlank=''''', 'No|'); end;
    [Test]
    procedure EnumNoBlank_Statement()
    var
        Holder: Record "NB TFQ Holder";
    begin
        Evaluate(Holder.Flt, 'NB TFQ Row: NoBlank=''''');
    end;
    [Test] procedure EnumBlankFirst_Padded() begin Touch('BlankFirst= '''''); end;
    [Test] procedure EnumBlankFirst_SecondCondition() begin Check('Code=A,BlankFirst=''''', 'Yes|NB TFQ Row: Code=A,BlankFirst='' '''); end;
    [Test] procedure OptionBlankFirst() begin Check('OptBlank=''''', 'Yes|NB TFQ Row: OptBlank='' '''); end;
    [Test] procedure OptionNoBlank() begin Touch('OptNoBlank='''''); end;
    [Test] procedure DecAtLeastFraction() begin Check('Dec=>=40.5', 'Yes|NB TFQ Row: Dec=>=40.5'); end;
    [Test] procedure DecAtLeastFractionOneDigit() begin Check('Dec=>=4.5', 'Yes|NB TFQ Row: Dec=>=4.5'); end;
    [Test] procedure DecAtLeastTrailingZero() begin Touch('Dec=>=40.50'); end;
    [Test] procedure DecRangeTwoDigits() begin Check('Dec=40..50', 'Yes|NB TFQ Row: Dec=40..50'); end;
    [Test] procedure DecRangeMixedDigits() begin Touch('Dec=40..5'); end;
    [Test] procedure DecRangeThreeDigits() begin Touch('Dec=100..200'); end;
    [Test] procedure DecQuotedTwoDigits() begin Check('Dec=''40''', 'Yes|NB TFQ Row: Dec=40'); end;
    [Test] procedure DecQuotedOneDigit() begin Check('Dec=''4''', 'Yes|NB TFQ Row: Dec=4'); end;
    [Test] procedure DecQuotedLeadingZero() begin Touch('Dec=''04'''); end;
    [Test] procedure DecQuotedFraction() begin Touch('Dec=''40.5'''); end;
    [Test] procedure IntAtLeast() begin Check('Int=>=40', 'Yes|NB TFQ Row: Int=>=40'); end;
    [Test] procedure IntAtLeastLeadingZero() begin Touch('Int=>=040'); end;
    [Test] procedure IntAtMost() begin Touch('Int=<=40'); end;
    [Test] procedure TextQuotedWord() begin Check('Txt="A"', 'Yes|NB TFQ Row: Txt=A'); end;
    [Test] procedure TextQuotedLowerWord() begin Check('Txt="abc"', 'Yes|NB TFQ Row: Txt=abc'); end;
    [Test] procedure TextQuotedTwoWords() begin Touch('Txt="A B"'); end;
    [Test] procedure CodeQuotedWord() begin Check('Code="A"', 'Yes|NB TFQ Row: Code=A'); end;
}
