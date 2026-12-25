// A value that is no member of the Enum or Option, in every kind of column: BC 28.5 writes the number.
codeunit 50225 "LT RLN No Member"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NoMember_Language_2067()
    begin
        CheckNumbers(2067, 'Kind be');
    end;

    [Test]
    procedure NoMember_SessionOnly_1033()
    begin
        CheckNumbers(0, 'Kind en');
    end;

    local procedure CheckNumbers(LanguageId: Integer; Caption: Text)
    var
        Row: Record "LT RLE Row";
        Mode: Codeunit "LT RLE Mode";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        FRef: FieldRef;
        InS: InStream;
        OutS: OutStream;
        Line: Text;
        All: Text;
        Name: Text;
        Want: Text;
    begin
        Row.DeleteAll(false);
        Row."Entry No." := 1;
        Row.Opt := 77;
        Row.OptPlain := 77;
        Row.OptBare := 77;
        RecRef.GetTable(Row);
        FRef := RecRef.Field(2);
        FRef.Value := 77;
        RecRef.SetTable(Row);
        Row.Insert(false);
        if LanguageId <> 0 then
            Mode.SetMode('pre', LanguageId);
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Report.SaveAs(Report::"LT RLE Rpt", '', ReportFormat::Xml, OutS);
        Mode.SetMode('', 0);
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        while not InS.EOS() do begin
            InS.ReadText(Line);
            if Line.Trim().StartsWith('<Column name="') then
                All += Line.Trim();
        end;
        foreach Name in 'EnumF,EnumV,EnumT,OptF,OptC,OptP,OptB,OptT'.Split(',') do
            Want += '<Column name="' + Name + '">77</Column>';
        Want += '<Column name="Cap">' + Caption + '</Column><Column name="EnumK">77</Column>';
        if All <> Want then
            Error('want [%1] got [%2]', Want, All);
    end;
}
