// The OutStream form, which System Application has from BC 28 on: on BC 27 this file does not compile, so its tests are refused there.
codeunit 98906 "N96 OutStream Form"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "N96 Helper";
        Base64: Codeunit "Base64 Convert";

    [Test]
    procedure DatabaseRecordSourceIntoATempBlob()
    var
        Row: Record "N96 Row";
        Target: Codeunit "Temp Blob";
        InS: InStream;
        OutS: OutStream;
    begin
        H.Fill(Row, InS);
        Target.CreateOutStream(OutS);
        Base64.ToBase64(InS, true, OutS);
        H.Check(Target.Length(), 138);
    end;

    [Test]
    procedure TemporaryVariableOfANormalTableAsTarget()
    var
        Row: Record "N96 Row" temporary;
        Target: Record "N96 Row" temporary;
        InS: InStream;
        OutS: OutStream;
    begin
        H.Fill(Row, InS);
        Target.Data.CreateOutStream(OutS);
        Base64.ToBase64(InS, true, OutS);
    end;

    [Test]
    procedure InsertedTemporaryTableRecordAsTarget()
    var
        Row: Record "N96 Row" temporary;
        Target: Record "N96 Own Temporary";
        InS: InStream;
        OutS: OutStream;
    begin
        H.Fill(Row, InS);
        Target.Data.CreateOutStream(OutS);
        Target.Insert();
        Base64.ToBase64(InS, true, OutS);
    end;

    [Test]
    procedure SourceReadBefore()
    var
        Row: Record "N96 Row" temporary;
        Target: Codeunit "Temp Blob";
        InS: InStream;
        OutS: OutStream;
        T: Text;
    begin
        H.Fill(Row, InS);
        InS.ReadText(T, 10);
        Target.CreateOutStream(OutS);
        Base64.ToBase64(InS, true, OutS);
    end;

    [Test]
    procedure SourceConvertedBefore()
    var
        Row: Record "N96 Row" temporary;
        Target: Codeunit "Temp Blob";
        InS: InStream;
        OutS: OutStream;
    begin
        H.Fill(Row, InS);
        Base64.ToBase64(InS, true);
        Target.CreateOutStream(OutS);
        Base64.ToBase64(InS, true, OutS);
    end;

    [Test]
    procedure Utf8Source()
    var
        Row: Record "N96 Row" temporary;
        Target: Codeunit "Temp Blob";
        InS: InStream;
        OutS: OutStream;
    begin
        H.Fill(Row, InS);
        Row.Data.CreateInStream(InS, TextEncoding::UTF8);
        Target.CreateOutStream(OutS);
        Base64.ToBase64(InS, true, OutS);
    end;

    [Test]
    procedure SourceEosAfterTheCall()
    var
        Row: Record "N96 Row" temporary;
        Target: Codeunit "Temp Blob";
        InS: InStream;
        OutS: OutStream;
    begin
        H.Fill(Row, InS);
        Target.CreateOutStream(OutS);
        Base64.ToBase64(InS, true, OutS);
        if InS.EOS() then;
    end;
}
