// The shapes review round 1 of runner PR 12801 named.
codeunit 50373 "N12762 Review R1 Tests"
{
    Subtype = Test;

    [Test]
    procedure Enum_UndeclaredOrdinal()
    var
        Row: Record "N12762 Row";
        Source: Record "N12762 Row";
        RecRef: RecordRef;
        FRef: FieldRef;
        V: Variant;
    begin
        RecRef.GetTable(Source);
        FRef := RecRef.Field(4);
        FRef.Value := 99;
        RecRef.SetTable(Source);
        V := Source.Kind;
        Row.SetRange(Txt, V);
        Expect(Row.GetFilter(Txt), '99');
    end;

    [Test]
    procedure Option_EmptyCaptionEntry()
    var
        Row: Record "N12762 Row";
        V: Variant;
    begin
        Row.Gap := Row.Gap::Beta;
        V := Row.Gap;
        Row.SetFilter(Txt, '%1', V);
        Expect(Row.GetFilter(Txt), 'Beta');
    end;

    [Test]
    procedure Option_UndeclaredOrdinal_Variant()
    var
        Row: Record "N12762 Row";
        Source: Record "N12762 Row";
        RecRef: RecordRef;
        FRef: FieldRef;
        V: Variant;
    begin
        RecRef.GetTable(Source);
        FRef := RecRef.Field(5);
        FRef.Value := 7;
        RecRef.SetTable(Source);
        V := Source.Opt;
        Row.SetRange(Txt, V);
        Expect(Row.GetFilter(Txt), '7');
    end;

    [Test]
    procedure Option_UndeclaredOrdinal_FieldRefValue()
    var
        Row: Record "N12762 Row";
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        RecRef.GetTable(Row);
        FRef := RecRef.Field(5);
        FRef.Value := 7;
        Row.SetFilter("Code", '%1', FRef.Value);
        Expect(Row.GetFilter("Code"), '7');
    end;

    // Review round 2: OptionCaption has an entry at an ordinal without a member.
    [Test]
    procedure Option_LongerCaption_Variant()
    var
        Row: Record "N12762 Row";
        Source: Record "N12762 Row";
        RecRef: RecordRef;
        FRef: FieldRef;
        V: Variant;
    begin
        RecRef.GetTable(Source);
        FRef := RecRef.Field(10);
        FRef.Value := 2;
        RecRef.SetTable(Source);
        V := Source.Longer;
        Row.SetRange(Txt, V);
        Expect(Row.GetFilter(Txt), '2');
    end;

    [Test]
    procedure Option_LongerCaption_FieldRefValue()
    var
        Row: Record "N12762 Row";
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        RecRef.GetTable(Row);
        FRef := RecRef.Field(11);
        FRef.Value := 3;
        Row.SetFilter("Code", '%1', FRef.Value);
        Expect(Row.GetFilter("Code"), '3');
    end;

    [Test]
    procedure Enum_TwoValues_SetRange()
    var
        Row: Record "N12762 Row";
        Low: Variant;
        High: Variant;
    begin
        Low := "N12762 Kind"::Beta;
        High := "N12762 Kind"::Gamma;
        Row.SetRange(Txt, Low, High);
        Expect(Row.GetFilter(Txt), 'Beta..Second one');
    end;

    [Test]
    procedure Option_TwoValues_SetRange()
    var
        Row: Record "N12762 Row";
        Low: Variant;
        High: Variant;
    begin
        Row.Opt := Row.Opt::Beta;
        Low := Row.Opt;
        Row.Opt := Row.Opt::Gamma;
        High := Row.Opt;
        Row.SetRange(Txt, Low, High);
        Expect(Row.GetFilter(Txt), 'Beta..Third');
    end;

    [Test]
    procedure Option_TwoPlaceholders_Range()
    var
        Row: Record "N12762 Row";
        Low: Variant;
        High: Variant;
    begin
        Row.Opt := Row.Opt::Beta;
        Low := Row.Opt;
        Row.Opt := Row.Opt::Gamma;
        High := Row.Opt;
        Row.SetFilter("Code", '%1..%2', Low, High);
        Expect(Row.GetFilter("Code"), 'BETA..THIRD');
    end;

    // Not measured: `%1|%2` on a Code field.
    [Test]
    procedure Enum_TwoPlaceholders_OrOnCode()
    var
        Row: Record "N12762 Row";
        Low: Variant;
        High: Variant;
    begin
        Low := "N12762 Kind"::Beta;
        High := "N12762 Kind"::Gamma;
        Row.SetFilter("Code", '%1|%2', Low, High);
        Expect(Row.GetFilter("Code"), 'BETA|SECOND ONE');
    end;

    // Refused: an Option variable and a returned Variant of a field look the same here.
    [Test]
    procedure OptionVariable_InVariant()
    var
        Row: Record "N12762 Row";
        Mine: Option Alpha,Beta,Gamma;
        V: Variant;
    begin
        Mine := Mine::Beta;
        V := Mine;
        Row.SetRange(Txt, V);
        Expect(Row.GetFilter(Txt), 'Beta');
    end;

    [Test]
    procedure Code_Tab()
    begin
        ExpectCode('A' + One(9) + 'B', 'A' + One(9) + 'B');
    end;

    [Test]
    procedure Code_LineFeed()
    begin
        ExpectCode('A' + One(10) + 'B', 'A|B');
    end;

    [Test]
    procedure Code_CarriageReturn()
    begin
        ExpectCode('A' + One(13) + 'B', 'A|B');
    end;

    // Not measured in a Code column.
    [Test]
    procedure Code_OtherControlCharacter()
    begin
        ExpectCode('A' + One(8) + 'B', 'A&#x8;B');
    end;

    [Test]
    procedure OptionCaptionColumn_Tab()
    var
        Row: Record "N12762 Row";
        Holder: Record "N12762 Row";
        OutS: OutStream;
    begin
        Row.DeleteAll();
        Row."Code" := 'A';
        Row.Insert();
        Holder.Body.CreateOutStream(OutS);
        Report.SaveAs(Report::"N12762 Option Caption", '', ReportFormat::Xml, OutS);
        ExpectXml(Holder, 'o' + One(9) + 'p');
    end;

    local procedure ExpectCode(Value: Text; Expected: Text)
    var
        Row: Record "N12762 Row";
        Holder: Record "N12762 Row";
        CodeRep: Report "N12762 Code Value";
        OutS: OutStream;
    begin
        Row.DeleteAll();
        Row."Code" := 'A';
        Row.Insert();
        CodeRep.SetValue(CopyStr(Value, 1, 20));
        Holder.Body.CreateOutStream(OutS);
        CodeRep.SaveAs('', ReportFormat::Xml, OutS);
        ExpectXml(Holder, Expected);
    end;

    // The column element of the dataset, its lines joined with a bar.
    local procedure ExpectXml(var Holder: Record "N12762 Row"; Expected: Text)
    var
        InS: InStream;
        Line: Text;
        Xml: Text;
        Start: Integer;
    begin
        Holder.Body.CreateInStream(InS);
        while not InS.EOS() do begin
            InS.ReadText(Line);
            if Xml = '' then
                Xml := Line
            else
                Xml := Xml + '|' + Line;
        end;
        Start := StrPos(Xml, '<Column name="V">');
        Xml := CopyStr(Xml, Start + 17);
        Xml := CopyStr(Xml, 1, StrPos(Xml, '</Column>') - 1);
        if Xml <> Expected then
            Error('expected [%1] but got [%2]', Expected, Xml);
    end;

    local procedure One(Number: Integer): Text
    var
        C: Char;
    begin
        C := Number;
        exit(Format(C));
    end;

    local procedure Expect(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] but got [%2]', Expected, Actual);
    end;
}
