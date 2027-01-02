// A call that no cell makes between two text reads takes the stream: the variable is not followed any more. Every Main_ test
// expects main's answer, the bytes as UTF-16; the Refused_ tests read a Blob that is not saved, which main refuses.
dotnet
{
    assembly(mscorlib)
    {
        type(System.IO.StreamReader; "KD StreamReader") { }
    }
}

codeunit 78628 "KD Other Call Tests"
{
    Subtype = Test;

    var
        // <a>é1</a> and {"a":"é"} in UTF-8, read as UTF-16.
        XmlCodes: Label '24892 49982 12713 12092 15969 ', Locked = true;
        JsonCodes: Label '8827 8801 8762 43459 32034 ', Locked = true;

    [Test]
    procedure Main_XmlReadFrom()
    begin
        Same(XmlCodes, SwitchedRead('XML', true));
    end;

    [Test]
    procedure Main_JsonReadFrom()
    begin
        Same(JsonCodes, SwitchedRead('JSON', true));
    end;

    [Test]
    procedure Main_DotNetStreamReader()
    begin
        Same(XmlCodes, SwitchedRead('DOTNET', true));
    end;

    [Test]
    procedure Main_HttpContentWriteFrom()
    begin
        Same(XmlCodes, SwitchedRead('HTTP', true));
    end;

    [Test]
    procedure Main_Length()
    begin
        Same(XmlCodes, SwitchedRead('LENGTH', true));
    end;

    [Test]
    procedure Main_PositionIsRead()
    begin
        Same(XmlCodes, SwitchedRead('POSITION', true));
    end;

    [Test]
    procedure Main_ReadIntoInteger()
    begin
        Same(XmlCodes, SwitchedRead('INTEGER', true));
    end;

    [Test]
    procedure Main_CopyStreamWithACount()
    begin
        Same(XmlCodes, SwitchedRead('COPY', true));
    end;

    [Test]
    procedure Refused_XmlReadFrom()
    begin
        Same(XmlCodes, SwitchedRead('XML', false));
    end;

    [Test]
    procedure Refused_JsonReadFrom()
    begin
        Same(JsonCodes, SwitchedRead('JSON', false));
    end;

    [Test]
    procedure Refused_DotNetStreamReader()
    begin
        Same(XmlCodes, SwitchedRead('DOTNET', false));
    end;

    [Test]
    procedure Main_ConditionalExpression()
    var
        Blob: Record "KD Blob";
        InS: InStream;
        Other: InStream;
        T: Text;
    begin
        Put(Blob, '<a>é1</a>', true);
        Blob.Data.CreateInStream(InS, TextEncoding::UTF8);
        InS.ReadText(T);
        Same(XmlCodes, CreateAndRead(StrLen(T) > 0 ? InS : Other, Blob));
    end;

    [Test]
    procedure Main_VariantTargetThatHoldsANumber()
    var
        Blob: Record "KD Blob";
        InS: InStream;
        V: Variant;
        T: Text;
    begin
        Put(Blob, '<a>é1</a>', true);
        Blob.Data.CreateInStream(InS, TextEncoding::UTF8);
        InS.ReadText(T, 1);
        V := 5;
        InS.ReadText(V);
        Blob.Data.CreateInStream(InS, TextEncoding::UTF16);
        InS.ReadText(T);
        Same(XmlCodes, CodesOf(T));
    end;

    local procedure SwitchedRead(Call: Text; Saved: Boolean): Text
    var
        Blob: Record "KD Blob";
        Copy: Record "KD Blob";
        InS: InStream;
        OutS: OutStream;
        Doc: XmlDocument;
        Json: JsonObject;
        Reader: DotNet "KD StreamReader";
        Content: HttpContent;
        N: Integer;
        T: Text;
    begin
        if Call = 'JSON' then
            Put(Blob, '{"a":"é"}', Saved)
        else
            Put(Blob, '<a>é1</a>', Saved);
        Blob.Data.CreateInStream(InS, TextEncoding::UTF8);
        InS.ReadText(T);
        Blob.Data.CreateInStream(InS, TextEncoding::UTF8);
        case Call of
            'XML':
                XmlDocument.ReadFrom(InS, Doc);
            'JSON':
                Json.ReadFrom(InS);
            'DOTNET':
                begin
                    Reader := Reader.StreamReader(InS);
                    T := Reader.ReadToEnd();
                end;
            'HTTP':
                Content.WriteFrom(InS);
            'LENGTH':
                N := InS.Length();
            'POSITION':
                N := InS.Position();
            'INTEGER':
                InS.Read(N);
            'COPY':
                begin
                    Copy.Data.CreateOutStream(OutS);
                    CopyStream(OutS, InS, 3);
                end;
        end;
        exit(CreateAndRead(InS, Blob));
    end;

    local procedure CreateAndRead(InS: InStream; var Blob: Record "KD Blob"): Text
    var
        T: Text;
    begin
        Blob.Data.CreateInStream(InS, TextEncoding::UTF16);
        InS.ReadText(T);
        exit(CodesOf(T));
    end;

    local procedure Put(var Blob: Record "KD Blob"; Content: Text; Saved: Boolean)
    var
        Old: Record "KD Blob";
        OutS: OutStream;
    begin
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText(Content);
        if not Saved then
            exit;
        Old.DeleteAll();
        Blob.Insert();
        Blob.CalcFields(Data);
    end;

    local procedure CodesOf(T: Text) Result: Text
    var
        U: Integer;
        i: Integer;
    begin
        for i := 1 to StrLen(T) do begin
            U := T[i];
            Result += Format(U) + ' ';
        end;
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('Expected %1, got %2', Expected, Actual);
    end;
}
