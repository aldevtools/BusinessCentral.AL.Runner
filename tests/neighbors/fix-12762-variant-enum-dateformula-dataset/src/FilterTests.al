// Enum and option values held by a Variant into a filter (al-runner issue 12762).
codeunit 50370 "N12762 Filter Tests"
{
    Subtype = Test;

    // First, so that no refused test runs before it on either binary: both fail with the same message.
    [Test]
    procedure FieldRef_SetRange()
    var
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        RecRef.Open(Database::"N12762 Row");
        FRef := RecRef.Field(2);
        FRef.SetRange(Held("N12762 Kind"::Beta));
        Expect(FRef.GetFilter(), 'Beta');
    end;

    [Test]
    procedure SetRange_CaptionIsName()
    var
        Row: Record "N12762 Row";
    begin
        Row.SetRange(Txt, Held("N12762 Kind"::Beta));
        Expect(Row.GetFilter(Txt), 'Beta');
    end;

    [Test]
    procedure SetRange_OtherCaption()
    var
        Row: Record "N12762 Row";
    begin
        Row.SetRange(Txt, Held("N12762 Kind"::Gamma));
        Expect(Row.GetFilter(Txt), 'Second one');
    end;

    [Test]
    procedure SetFilter_Placeholder()
    var
        Row: Record "N12762 Row";
    begin
        Row.SetFilter(Txt, '%1', Held("N12762 Kind"::Gamma));
        Expect(Row.GetFilter(Txt), 'Second one');
    end;

    [Test]
    procedure SetFilter_TextAndPlaceholder()
    var
        Row: Record "N12762 Row";
    begin
        Row.SetFilter("Code", 'Q|%1', Held("N12762 Kind"::Alpha));
        Expect(Row.GetFilter("Code"), 'Q|ALPHA');
    end;

    [Test]
    procedure SetFilter_TwoValues()
    var
        Row: Record "N12762 Row";
    begin
        Row.SetFilter(Txt, '%1|%2', Held("N12762 Kind"::Alpha), Held("N12762 Kind"::Gamma));
        Expect(Row.GetFilter(Txt), 'Alpha|Second one');
    end;

    [Test]
    procedure SetFilter_Range()
    var
        Row: Record "N12762 Row";
    begin
        Row.SetFilter(Txt, '%1..%2', Held("N12762 Kind"::Alpha), Held("N12762 Kind"::Gamma));
        Expect(Row.GetFilter(Txt), 'Alpha..Second one');
    end;

    [Test]
    procedure SetFilter_NotEqual()
    var
        Row: Record "N12762 Row";
    begin
        Row.SetFilter(Txt, '<>%1', Held("N12762 Kind"::Gamma));
        Expect(Row.GetFilter(Txt), '<>Second one');
    end;

    [Test]
    procedure FieldRef_SetFilter()
    var
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        RecRef.Open(Database::"N12762 Row");
        FRef := RecRef.Field(2);
        FRef.SetFilter('%1', Held("N12762 Kind"::Gamma));
        Expect(FRef.GetFilter(), 'Second one');
    end;

    [Test]
    procedure Validate_Value()
    var
        Row: Record "N12762 Row";
    begin
        Row.Validate(Txt, Held("N12762 Kind"::Gamma));
        Expect(Row.Txt, 'Second one');
    end;

    [Test]
    procedure IntegerTarget()
    var
        Row: Record "N12762 Row";
    begin
        Row.SetRange(Num, Held("N12762 Kind"::Gamma));
        Expect(Row.GetFilter(Num), '2');
    end;

    [Test]
    procedure EnumTarget_EnumValue()
    var
        Row: Record "N12762 Row";
    begin
        Row.SetRange(Kind, "N12762 Kind"::Delta);
        Expect(Row.GetFilter(Kind), '3');
    end;

    [Test]
    procedure OptionVariant_CaptionIsName()
    var
        Row: Record "N12762 Row";
        V: Variant;
    begin
        Row.Opt := Row.Opt::Beta;
        V := Row.Opt;
        Row.SetFilter(Txt, '%1', V);
        Expect(Row.GetFilter(Txt), 'Beta');
    end;

    [Test]
    procedure TranslatedApp_German()
    var
        Row: Record "N12762 Row";
        Old: Integer;
    begin
        Old := GlobalLanguage();
        GlobalLanguage(1031);
        Row.SetFilter(Txt, '%1', Held("N12762 Translated"::One));
        GlobalLanguage(Old);
        Expect(Row.GetFilter(Txt), 'Eine Beschriftung');
    end;

    local procedure Held(Value: Variant) Result: Variant
    begin
        Result := Value;
    end;

    local procedure Expect(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] but got [%2]', Expected, Actual);
    end;
}
