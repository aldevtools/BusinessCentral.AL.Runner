// The target of a read is a Code by its declaration, also when an earlier ReadText left a Text in it, and a stream that
// came out of a return value or a Variant is not followed. Every test expects main's answer: each stream decodes as it says.
// The bytes 65 CC 81 78 are 101 769 120 as UTF-8 and 52325 30849 as UTF-16.
table 78625 "KD Code Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Target; Code[20]) { }
        field(3; "Text Target"; Text[20]) { }
    }
    keys { key(PK; Id) { } }
}

codeunit 78626 "KD Code Target Tests"
{
    Subtype = Test;

    var
        Utf16Codes: Label '52325 30849 ', Locked = true;
        Utf8Codes: Label '101 769 120 ', Locked = true;

    [Test]
    procedure Main_SwitchedReadText()
    begin
        Same(Utf16Codes, SwitchedRead(1, false, false));
        Same(Utf16Codes, SwitchedRead(1, false, true));
    end;

    [Test]
    procedure Main_SwitchedRead()
    begin
        Same(Utf16Codes, SwitchedRead(2, false, false));
        Same(Utf16Codes, SwitchedRead(2, false, true));
        Same(Utf16Codes, SwitchedRead(2, true, true));
    end;

    [Test]
    procedure Main_SwitchedReadLength()
    begin
        Same(Utf16Codes, SwitchedRead(3, false, false));
        Same(Utf16Codes, SwitchedRead(3, false, true));
        Same(Utf16Codes, SwitchedRead(3, true, true));
    end;

    [Test]
    procedure Main_SwitchedReadTextLength()
    begin
        Same(Utf16Codes, SwitchedRead(4, false, false));
        Same(Utf16Codes, SwitchedRead(4, false, true));
    end;

    [Test]
    procedure Main_FirstReadText()
    begin
        Same(Utf16Codes, FirstRead(1, false));
        Same(Utf16Codes, FirstRead(1, true));
    end;

    [Test]
    procedure Main_FirstReadLength()
    begin
        Same(Utf16Codes, FirstRead(3, false));
        Same(Utf16Codes, FirstRead(3, true));
    end;

    [Test]
    procedure Main_FirstReadTextLength()
    begin
        Same(Utf16Codes, FirstRead(4, false));
        Same(Utf16Codes, FirstRead(4, true));
    end;

    [Test]
    procedure Main_FieldElementAndParameter()
    var
        Blob: Record "KD Blob";
        Row: Record "KD Code Row";
        Codes: array[2] of Code[20];
        Filled: Code[20];
    begin
        Put(Blob);
        Fill(Blob, Row.Target);
        Fill(Blob, Codes[2]);
        Fill(Blob, Filled);
        Same(Utf16Codes, IntoField(Blob, Row));
        Same(Utf16Codes, IntoElement(Blob, Codes));
        Same(Utf16Codes, IntoParameter(Blob, Filled));
    end;

    [Test]
    procedure Served_TextField()
    var
        Blob: Record "KD Blob";
        Row: Record "KD Code Row";
        InS: InStream;
        T: Text;
    begin
        Put(Blob);
        Blob.Data.CreateInStream(InS, TextEncoding::UTF8);
        InS.ReadText(T);
        Blob.Data.CreateInStream(InS, TextEncoding::UTF16);
        InS.ReadText(Row."Text Target");
        Same(Utf8Codes, CodesOf(Row."Text Target"));
    end;

    local procedure SwitchedRead(Method: Integer; Written: Boolean; Filled: Boolean): Text
    var
        Blob: Record "KD Blob";
        InS: InStream;
        Target: Code[20];
        T: Text;
    begin
        if Written then
            Write(Blob)
        else
            Put(Blob);
        if Filled then
            Fill(Blob, Target);
        Blob.Data.CreateInStream(InS, TextEncoding::UTF8);
        InS.ReadText(T);
        Blob.Data.CreateInStream(InS, TextEncoding::UTF16);
        case Method of
            1:
                InS.ReadText(Target);
            2:
                InS.Read(Target);
            3:
                InS.Read(Target, 20);
            4:
                InS.ReadText(Target, 20);
        end;
        exit(CodesOf(Target));
    end;

    local procedure FirstRead(Method: Integer; Filled: Boolean): Text
    var
        Blob: Record "KD Blob";
        InS: InStream;
        Target: Code[20];
        T: Text;
    begin
        Put(Blob);
        if Filled then
            Fill(Blob, Target);
        Blob.Data.CreateInStream(InS, TextEncoding::UTF8);
        case Method of
            1:
                InS.ReadText(Target);
            3:
                InS.Read(Target, 20);
            4:
                InS.ReadText(Target, 20);
        end;
        Blob.Data.CreateInStream(InS, TextEncoding::UTF16);
        InS.ReadText(T);
        exit(CodesOf(T));
    end;

    local procedure IntoField(var Blob: Record "KD Blob"; var Row: Record "KD Code Row"): Text
    var
        InS: InStream;
        T: Text;
    begin
        Blob.Data.CreateInStream(InS, TextEncoding::UTF8);
        InS.ReadText(T);
        Blob.Data.CreateInStream(InS, TextEncoding::UTF16);
        InS.ReadText(Row.Target);
        exit(CodesOf(Row.Target));
    end;

    local procedure IntoElement(var Blob: Record "KD Blob"; var Codes: array[2] of Code[20]): Text
    var
        InS: InStream;
        T: Text;
    begin
        Blob.Data.CreateInStream(InS, TextEncoding::UTF8);
        InS.ReadText(T);
        Blob.Data.CreateInStream(InS, TextEncoding::UTF16);
        InS.ReadText(Codes[2]);
        exit(CodesOf(Codes[2]));
    end;

    local procedure IntoParameter(var Blob: Record "KD Blob"; var Target: Code[20]): Text
    var
        InS: InStream;
        T: Text;
    begin
        Blob.Data.CreateInStream(InS, TextEncoding::UTF8);
        InS.ReadText(T);
        Blob.Data.CreateInStream(InS, TextEncoding::UTF16);
        InS.ReadText(Target);
        exit(CodesOf(Target));
    end;

    // Another InStream reads the Blob into the Code.
    local procedure Fill(var Blob: Record "KD Blob"; var Target: Code[20])
    var
        Other: InStream;
    begin
        Blob.Data.CreateInStream(Other, TextEncoding::Windows);
        Other.ReadText(Target);
    end;

    local procedure Write(var Blob: Record "KD Blob")
    var
        OutS: OutStream;
        B: Byte;
    begin
        Blob.Data.CreateOutStream(OutS);
        foreach B in Bytes() do
            OutS.Write(B);
    end;

    local procedure Put(var Blob: Record "KD Blob")
    var
        Old: Record "KD Blob";
    begin
        Write(Blob);
        Old.DeleteAll();
        Blob.Insert();
        Blob.CalcFields(Data);
    end;

    local procedure Bytes() Result: List of [Byte]
    begin
        Result.Add(101);
        Result.Add(204);
        Result.Add(129);
        Result.Add(120);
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

codeunit 78627 "KD Return Tests"
{
    Subtype = Test;

    var
        Utf16Codes: Label '52325 30849 ', Locked = true;

    [Test]
    procedure Main_ReturnValueAsArgument()
    var
        Blob: Record "KD Blob";
    begin
        Put(Blob);
        Same(Utf16Codes, CreateAndRead(AfterUtf8Read(Blob), Blob));
    end;

    [Test]
    procedure Main_ReturnValueAssigned()
    var
        Blob: Record "KD Blob";
        InS: InStream;
    begin
        Put(Blob);
        InS := AfterUtf8Read(Blob);
        Same(Utf16Codes, CreateAndRead(InS, Blob));
    end;

    [Test]
    procedure Main_ReturnedAfterTheSwitch()
    var
        Blob: Record "KD Blob";
    begin
        Put(Blob);
        Same(Utf16Codes, ReadOnly(AfterSwitch(Blob)));
    end;

    [Test]
    procedure Main_ReturnedAfterTheSwitchReadDirectly()
    var
        Blob: Record "KD Blob";
        T: Text;
    begin
        Put(Blob);
        AfterSwitch(Blob).ReadText(T);
        Same(Utf16Codes, CodesOf(T));
    end;

    [Test]
    procedure Main_ReturnedParameter()
    var
        Blob: Record "KD Blob";
        InS: InStream;
        T: Text;
    begin
        Put(Blob);
        Blob.Data.CreateInStream(InS, TextEncoding::UTF8);
        InS.ReadText(T);
        Same(Utf16Codes, CreateAndRead(Same(InS), Blob));
    end;

    [Test]
    procedure Main_ReturnedAsVariant()
    var
        Blob: Record "KD Blob";
    begin
        Put(Blob);
        Same(Utf16Codes, ReadOnly(SwitchAsVariant(Blob)));
    end;

    [Test]
    procedure Main_ThroughAVariantParameter()
    var
        Blob: Record "KD Blob";
        InS: InStream;
        T: Text;
    begin
        Put(Blob);
        Blob.Data.CreateInStream(InS, TextEncoding::UTF8);
        InS.ReadText(T);
        Blob.Data.CreateInStream(InS, TextEncoding::UTF16);
        Same(Utf16Codes, FromVariant(InS));
    end;

    local procedure AfterUtf8Read(var Blob: Record "KD Blob"): InStream
    var
        InS: InStream;
        T: Text;
    begin
        Blob.Data.CreateInStream(InS, TextEncoding::UTF8);
        InS.ReadText(T);
        exit(InS);
    end;

    local procedure AfterSwitch(var Blob: Record "KD Blob"): InStream
    var
        InS: InStream;
        T: Text;
    begin
        Blob.Data.CreateInStream(InS, TextEncoding::UTF8);
        InS.ReadText(T);
        Blob.Data.CreateInStream(InS, TextEncoding::UTF16);
        exit(InS);
    end;

    local procedure SwitchAsVariant(var Blob: Record "KD Blob"): Variant
    var
        InS: InStream;
        T: Text;
    begin
        Blob.Data.CreateInStream(InS, TextEncoding::UTF8);
        InS.ReadText(T);
        Blob.Data.CreateInStream(InS, TextEncoding::UTF16);
        exit(InS);
    end;

    local procedure Same(InS: InStream): InStream
    begin
        exit(InS);
    end;

    local procedure FromVariant(Stream: Variant): Text
    begin
        exit(ReadOnly(Stream));
    end;

    local procedure CreateAndRead(InS: InStream; var Blob: Record "KD Blob"): Text
    var
        T: Text;
    begin
        Blob.Data.CreateInStream(InS, TextEncoding::UTF16);
        InS.ReadText(T);
        exit(CodesOf(T));
    end;

    local procedure ReadOnly(InS: InStream): Text
    var
        T: Text;
    begin
        InS.ReadText(T);
        exit(CodesOf(T));
    end;

    local procedure Put(var Blob: Record "KD Blob")
    var
        Old: Record "KD Blob";
        OutS: OutStream;
        B: Byte;
    begin
        Blob.Data.CreateOutStream(OutS);
        foreach B in Bytes() do
            OutS.Write(B);
        Old.DeleteAll();
        Blob.Insert();
        Blob.CalcFields(Data);
    end;

    local procedure Bytes() Result: List of [Byte]
    begin
        Result.Add(101);
        Result.Add(204);
        Result.Add(129);
        Result.Add(120);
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
