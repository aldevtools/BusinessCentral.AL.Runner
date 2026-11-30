// OutStream.WriteText of U+0301 to an MS-DOS (default) stream (stream_msdos_acute.rs). The pin:
// corpus tests/al-language/json/JsonYamlUtf8.al:836-850 (ReadFromYaml of a persisted Blob, 'e' + U+0301 + ' ').
table 58700 "PBCB Blob"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 58700 "PBCB Acute Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Chr(Code: Integer): Text
    var
        C: Text[1];
    begin
        C[1] := Code;
        exit(C);
    end;

    local procedure WriteMsDos(var Rec: Record "PBCB Blob"; Txt: Text)
    var
        OutS: OutStream;
    begin
        Rec.Id := 1;
        Rec.Data.CreateOutStream(OutS);
        OutS.WriteText(Txt);
    end;

    local procedure Persist(var Rec: Record "PBCB Blob"; Txt: Text)
    begin
        Rec.DeleteAll();
        WriteMsDos(Rec, Txt);
        Rec.Insert();
        Rec.CalcFields(Data);
    end;

    local procedure YamlQ(var Rec: Record "PBCB Blob"; Utf8: Boolean): Text
    var
        InS: InStream;
        JO: JsonObject;
        T: JsonToken;
    begin
        if Utf8 then
            Rec.Data.CreateInStream(InS, TextEncoding::UTF8)
        else
            Rec.Data.CreateInStream(InS);
        if not JO.ReadFromYaml(InS) then
            Error('no yaml');
        JO.Get('q', T);
        exit(T.AsValue().AsText());
    end;

    [Test]
    procedure Yaml_MsDosAcute_Persisted_Default()
    var
        Rec: Record "PBCB Blob";
    begin
        Persist(Rec, 'q: e' + Chr(769) + ' x');
        if YamlQ(Rec, false) <> 'e' + Chr(65533) + ' x' then
            Error('got %1', YamlQ(Rec, false));
    end;

    [Test]
    procedure Yaml_MsDosAcute_Persisted_Utf8()
    var
        Rec: Record "PBCB Blob";
    begin
        Persist(Rec, 'q: e' + Chr(769) + ' x');
        if YamlQ(Rec, true) <> 'e' + Chr(65533) + ' x' then
            Error('got %1', YamlQ(Rec, true));
    end;

    [Test]
    procedure Yaml_MsDosAcute_TempRow()
    var
        Rec: Record "PBCB Blob" temporary;
    begin
        WriteMsDos(Rec, 'q: e' + Chr(769) + ' x');
        if YamlQ(Rec, false) <> 'e' + Chr(65533) + ' x' then
            Error('got %1', YamlQ(Rec, false));
    end;

    [Test]
    procedure Yaml_MsDosAcute_RecordCopy()
    var
        Rec: Record "PBCB Blob";
        Copy: Record "PBCB Blob";
    begin
        Persist(Rec, 'q: e' + Chr(769) + ' x');
        Copy := Rec;
        if YamlQ(Copy, false) <> 'e' + Chr(65533) + ' x' then
            Error('got %1', YamlQ(Copy, false));
    end;

    [Test]
    procedure Yaml_WindowsAcute()
    var
        Rec: Record "PBCB Blob" temporary;
        OutS: OutStream;
        InS: InStream;
        JO: JsonObject;
    begin
        Rec.Data.CreateOutStream(OutS, TextEncoding::Windows);
        OutS.WriteText('q: e' + Chr(769) + ' x');
        Rec.Data.CreateInStream(InS);
        if not JO.ReadFromYaml(InS) then
            Error('no yaml');
    end;

    [Test]
    procedure ReadText_MsDosAcute()
    var
        Rec: Record "PBCB Blob" temporary;
        InS: InStream;
        T: Text;
    begin
        WriteMsDos(Rec, 'q: e' + Chr(769) + ' x');
        Rec.Data.CreateInStream(InS);
        InS.ReadText(T);
    end;

    [Test]
    procedure HasValue_MsDosAcute()
    var
        Rec: Record "PBCB Blob" temporary;
    begin
        WriteMsDos(Rec, 'q: e' + Chr(769) + ' x');
        if not Rec.Data.HasValue() then
            Error('no value');
    end;

    [Test]
    procedure Length_MsDosAcute()
    var
        Rec: Record "PBCB Blob" temporary;
    begin
        WriteMsDos(Rec, 'q: e' + Chr(769) + ' x');
        if Rec.Data.Length() = 0 then
            Error('empty');
    end;

    [Test]
    procedure Write_AcuteAtTextEnd()
    var
        Rec: Record "PBCB Blob" temporary;
    begin
        WriteMsDos(Rec, 'q: e' + Chr(769));
    end;

    [Test]
    procedure Write_AcuteNextToNonAscii()
    var
        Rec: Record "PBCB Blob" temporary;
    begin
        WriteMsDos(Rec, 'q: ' + Chr(233) + Chr(769) + ' x');
    end;
}
