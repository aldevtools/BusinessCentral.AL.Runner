// Neighbors of al-runner issue 10897: the order in which AL sees the values of an enum with several enum extensions of one app. The answers
// are the rule of corpus PR 2338 (ExtensionListOrder.al): by the object id of the extension. GetEnumValueCaption by index has no cell there.
codeunit 51150 "NEO Tests"
{
    Subtype = Test;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected %1 but was %2', Expected, Actual);
    end;

    local procedure Join(Numbers: List of [Integer]) Joined: Text
    var
        Number: Integer;
    begin
        foreach Number in Numbers do
            Joined += Format(Number, 0, 9) + ';';
    end;

    local procedure Join(Names: List of [Text]) Joined: Text
    var
        Name: Text;
    begin
        foreach Name in Names do
            Joined += Name + ';';
    end;

    local procedure ByIndex(FieldNo: Integer) Joined: Text
    var
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        RR.Open(Database::"NEO Row");
        FR := RR.Field(FieldNo);
        for I := 1 to FR.EnumValueCount() do
            Joined += Format(FR.GetEnumValueOrdinal(I), 0, 9) + '=' + FR.GetEnumValueName(I) + '=' + FR.GetEnumValueCaption(I) + ';';
    end;

    // Three extensions in one file.
    [Test]
    procedure Ordinals_OneFile()
    begin
        Check(Join(Enum::"NEO One File".Ordinals()), '20;5;41;40;11;31;30;');
    end;

    // Two extensions in two files.
    [Test]
    procedure Ordinals_Files()
    begin
        Check(Join(Enum::"NEO Files".Ordinals()), '0;1;2;');
    end;

    // Names() lists the values in the order of Ordinals().
    [Test]
    procedure Names_OneFile()
    begin
        Check(Join(Enum::"NEO One File".Names()), 'V20;V5;V41;V40;V11;V31;V30;');
    end;

    // The ids go with the places: nothing is assumed.
    [Test]
    procedure Ordinals_SameOrder()
    begin
        Check(Join(Enum::"NEO Same Order".Ordinals()), '0;2;1;');
    end;

    // GetEnumValueOrdinal, GetEnumValueName and GetEnumValueCaption count the same list.
    [Test]
    procedure FieldRef_ByIndex()
    begin
        Check(ByIndex(2), '20=V20=V20;5=V5=V5;41=V41=V41;40=V40=V40;11=V11=V11;31=V31=V31;30=V30=V30;');
    end;

    // The lists of names and captions of a field.
    [Test]
    procedure FieldRef_Lists()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NEO Row");
        Check(RR.Field(3).OptionMembers() + '|' + RR.Field(3).OptionCaption(), 'V0,V1,V2|V0,V1,V2');
    end;

    // A read by the ordinal does not depend on the order.
    [Test]
    procedure FieldRef_ByOrdinal()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NEO Row");
        Check(RR.Field(2).GetEnumValueNameFromOrdinalValue(31) + RR.Field(2).GetEnumValueCaptionFromOrdinalValue(41), 'V31V41');
    end;

    // The options of a page control.
    [Test]
    procedure Page_Options()
    var
        Card: TestPage "NEO Card";
        Options: Text;
        I: Integer;
    begin
        Card.OpenNew();
        for I := 1 to Card.OneFile.OptionCount() do
            Options += Card.OneFile.GetOption(I) + ';';
        Card.Close();
        Check(Options, 'V20;V5;V41;V40;V11;V31;V30;');
    end;

    // A value found by its name or its ordinal does not depend on the order.
    [Test]
    procedure Evaluate_Format()
    var
        OneFile: Enum "NEO One File";
    begin
        Evaluate(OneFile, 'V31');
        Check(Format(OneFile) + Format(OneFile.AsInteger(), 0, 9) + Format(Enum::"NEO One File".FromInteger(40)), 'V3131V40');
    end;

    // A condition on an enum whose ordinals are 0, 1, 2, 3 in the order of the places: the value 2 is V2 in any order.
    [Test]
    procedure Relation_Condition()
    var
        Row: Record "NEO Row";
    begin
        Row.Validate(Positions, Row.Positions::V3);
        Row.Validate(Target, 'ANY');
        Row.Validate(Positions, Row.Positions::V2);
        asserterror Row.Validate(Target, 'OTHER');
    end;
}
