// Neighbors of OutStream.WriteText of U+0301 (assumption write-text-accent-bytes): the bytes it writes on each stream
// encoding. Pinned: ReadFromYaml_Utf8InStream_Read (corpus JsonYamlUtf8.al:840), which reads the text back, not the bytes.
table 97910 "NB YA Blob"
{
    fields { field(1; "No."; Integer) { } field(2; Data; Blob) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 97911 "NB YA Tests"
{
    Subtype = Test;

    local procedure Accent(): Text
    var
        T: Text;
    begin
        T := 'exx';
        T[2] := 769;
        exit(T);
    end;

    local procedure Bytes(Encoding: Option Default,MsDos,Windows,Utf8,Utf16; Len: Integer; Plain: Boolean): Text
    var
        B: Record "NB YA Blob";
        O: OutStream;
        I: InStream;
        V: Byte;
        N: Integer;
        R: Text;
        T: Text;
    begin
        if Plain then
            T := 'eéx'
        else
            T := Accent();
        case Encoding of
            Encoding::Default:
                B.Data.CreateOutStream(O);
            Encoding::MsDos:
                B.Data.CreateOutStream(O, TextEncoding::MSDos);
            Encoding::Windows:
                B.Data.CreateOutStream(O, TextEncoding::Windows);
            Encoding::Utf8:
                B.Data.CreateOutStream(O, TextEncoding::UTF8);
            Encoding::Utf16:
                B.Data.CreateOutStream(O, TextEncoding::UTF16);
        end;
        if Len > 0 then
            O.WriteText(T, Len)
        else
            O.WriteText(T);
        B.Data.CreateInStream(I);
        while not I.EOS do begin
            I.Read(V);
            N := V;
            R += Format(N) + ' ';
        end;
        exit(R);
    end;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('bytes %1, expected %2', Actual, Expected);
    end;

    [Test]
    procedure Default_WriteText()
    begin
        Expect('101 214 120 ', Bytes(0, 0, false));
    end;

    [Test]
    procedure MsDos_WriteText()
    begin
        Expect('101 214 120 ', Bytes(1, 0, false));
    end;

    [Test]
    procedure Windows_WriteText()
    begin
        Expect('101 180 120 ', Bytes(2, 0, false));
    end;

    [Test]
    procedure Utf8_WriteText()
    begin
        Expect('101 204 129 120 ', Bytes(3, 0, false));
    end;

    [Test]
    procedure Utf16_WriteText()
    begin
        Expect('101 0 1 3 120 0 ', Bytes(4, 0, false));
    end;

    [Test]
    procedure Default_WriteTextWithLength()
    begin
        Expect('101 214 120 ', Bytes(0, 3, false));
    end;

    [Test]
    procedure MsDos_WriteTextWithLength()
    begin
        Expect('101 214 120 ', Bytes(1, 3, false));
    end;

    [Test]
    procedure Default_OtherAccentedCharacter()
    begin
        Expect('101 233 120 ', Bytes(0, 0, true));
    end;
}
