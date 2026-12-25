table 78620 "NB BSS Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
        field(3; Plain; Blob) { Compressed = false; }
        field(4; "Stored Size"; Integer) { }
    }
    keys
    {
        key(PK; Id) { }
    }
}

page 78621 "NB BSS Part"
{
    PageType = ListPart;
    SourceTable = "NB BSS Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Size; StoredSize) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        StoredSize := Rec.Data.Length;
    end;

    var
        StoredSize: Integer;
}

page 78622 "NB BSS Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB BSS Part") { ApplicationArea = All; }
        }
    }
}

codeunit 78623 "NB BSS Tests"
{
    Subtype = Test;

    // The exact numbers are those of corpus pull request 2813 (LTPnABlobLength.Codeunit.al) for the same content, except where a
    // comment says otherwise.

    // The next four answer on every version. They stand before the first test that refuses on BC 27 and 28.

    [Test]
    procedure ComparedWithZeroDirectly()
    var
        Row: Record "NB BSS Row";
    begin
        StoreText('This is a sample Error.');
        Row.Get(1);
        if Row.Data.Length = 0 then
            Error('empty');
    end;

    [Test]
    procedure UncompressedFiveBytesThroughRecordRef()
    var
        Row: Record "NB BSS Row";
        Back: Record "NB BSS Row";
        Ref: RecordRef;
    begin
        StorePlain('hello');
        Row.Get(1);
        Ref.GetTable(Row);
        Ref.SetTable(Back);
        AreEqual(5, Back.Plain.Length);
    end;

    [Test]
    procedure UncompressedFieldThroughRecordRef()
    var
        Row: Record "NB BSS Row";
        Back: Record "NB BSS Row";
        Ref: RecordRef;
    begin
        StorePlain('This is a sample Error.');
        Row.Get(1);
        Ref.GetTable(Row);
        Ref.SetTable(Back);
        AreEqual(23, Back.Plain.Length);
    end;

    [Test]
    procedure ComparedWithZeroThroughVariable()
    var
        Size: Integer;
    begin
        StoreText('This is a sample Error.');
        Size := SizeOf(1);
        if not (Size > 0) then
            Error('empty');
        if Size < 7 then
            Error('too small');
    end;

    [Test]
    procedure SmallText()
    begin
        StoreText('This is a sample Error.');
        AreEqual(29, SizeOf(1));
    end;

    [Test]
    procedure RepeatedText()
    begin
        StoreText(XmlText(600));
        AreEqual(133, SizeOf(1));
    end;

    [Test]
    procedure SameLetterThousandTimes()
    begin
        StoreText(PadStr('', 1000, 'x'));
        AreEqual(16, SizeOf(1));
    end;

    [Test]
    procedure RandomLikeBytes()
    var
        Row: Record "NB BSS Row";
        OutS: OutStream;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Data.CreateOutStream(OutS);
        WriteBytes(OutS, 1000);
        Row.Insert();
        AreEqual(1009, SizeOf(1));
    end;

    [Test]
    procedure TextWithoutRepeat()
    begin
        // Cell NoRepeat6. No three bytes occur twice, so BC 27 and 28 give the number too.
        StoreText('ABCDEF');
        AreEqual(12, SizeOf(1));
    end;

    [Test]
    procedure OneByte()
    var
        Row: Record "NB BSS Row";
        OutS: OutStream;
    begin
        // Cell Bytes1, on every version.
        Row.DeleteAll();
        Row.Id := 1;
        Row.Data.CreateOutStream(OutS);
        WriteBytes(OutS, 1);
        Row.Insert();
        AreEqual(7, SizeOf(1));
    end;

    [Test]
    procedure EightBytesWithRepeat()
    begin
        // No corpus cell: a local BC of the 28.5 series (Linux) gives 14, the number of the rule and of main.
        StoreText('abcxyabc');
        AreEqual(14, SizeOf(1));
    end;

    [Test]
    procedure LargeMixedText()
    begin
        // No corpus cell: a local BC of the 28.5 series (Linux) gives 60615 for these 100000 letters.
        StoreText(Letters(100000));
        AreEqual(60615, SizeOf(1));
    end;

    [Test]
    procedure ThreeMegabytes()
    var
        Size: Integer;
    begin
        // No cell for this content: only that it is far smaller than the content (the pin with 7 more letters is 3072).
        StoreText(PadStr('', 3 * 1024 * 1024, 'x'));
        Size := SizeOf(1);
        if (Size < 1000) or (Size > 10000) then
            Error('%1', Size);
    end;

    [Test]
    procedure ThreeMegabytesPinned()
    begin
        StoreText(PadStr('', 3 * 1024 * 1024, 'x') + 'yyyyyyy');
        AreEqual(3072, SizeOf(1));
    end;

    [Test]
    procedure EmptyBlob()
    var
        Row: Record "NB BSS Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        AreEqual(0, SizeOf(1));
    end;

    [Test]
    procedure WrittenInTwoParts()
    var
        Row: Record "NB BSS Row";
        OutS: OutStream;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Data.CreateOutStream(OutS);
        OutS.WriteText('This is a ');
        OutS.WriteText('sample Error.');
        Row.Insert();
        AreEqual(29, SizeOf(1));
    end;

    [Test]
    procedure CopiedFromTemporaryRecord()
    var
        Row: Record "NB BSS Row";
        TempRow: Record "NB BSS Row" temporary;
        OutS: OutStream;
    begin
        Row.DeleteAll();
        TempRow.Data.CreateOutStream(OutS);
        OutS.WriteText('This is a sample Error.');
        Row.Id := 1;
        Row.Data := TempRow.Data;
        Row.Insert();
        AreEqual(29, SizeOf(1));
    end;

    [Test]
    procedure CopiedFromStoredRecord()
    var
        Row: Record "NB BSS Row";
        Other: Record "NB BSS Row";
    begin
        StoreText('This is a sample Error.');
        Row.Get(1);
        Row.CalcFields(Data);
        Other.Id := 2;
        Other.Data := Row.Data;
        Other.Insert();
        AreEqual(29, SizeOf(2));
    end;

    [Test]
    procedure CopiedWithCopyStream()
    var
        Row: Record "NB BSS Row";
        Other: Record "NB BSS Row";
        InS: InStream;
        OutS: OutStream;
    begin
        StoreText('This is a sample Error.');
        Row.Get(1);
        Row.CalcFields(Data);
        Row.Data.CreateInStream(InS);
        Other.Id := 2;
        Other.Data.CreateOutStream(OutS);
        CopyStream(OutS, InS);
        Other.Insert();
        AreEqual(29, SizeOf(2));
    end;

    [Test]
    procedure WrittenByBigText()
    var
        Row: Record "NB BSS Row";
        Big: BigText;
        OutS: OutStream;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Big.AddText('This is a sample Error.');
        Row.Data.CreateOutStream(OutS);
        Big.Write(OutS);
        Row.Insert();
        AreEqual(29, SizeOf(1));
    end;

    [Test]
    procedure ReplacedByModify()
    var
        Row: Record "NB BSS Row";
        OutS: OutStream;
    begin
        StoreText(XmlText(600));
        Row.Get(1);
        Clear(Row.Data);
        Row.Data.CreateOutStream(OutS);
        OutS.WriteText('This is a sample Error.');
        Row.Modify();
        AreEqual(29, SizeOf(1));
    end;

    [Test]
    procedure ReadByFindSet()
    var
        Row: Record "NB BSS Row";
    begin
        StoreText('This is a sample Error.');
        Row.FindSet();
        AreEqual(29, Row.Data.Length);
    end;

    [Test]
    procedure SameLetterTwelveTimes()
    begin
        // No corpus cell for 12: a local BC of the 28.5 series (Linux) gives 9. main answers 18, its number for every content of 12 bytes.
        StoreText(PadStr('', 12, 'x'));
        AreEqual(9, SizeOf(1));
    end;

    [Test]
    procedure TwelveDifferentBytes()
    begin
        StoreText('stored value');
        AreEqual(18, SizeOf(1));
    end;

    [Test]
    procedure FourBytes()
    begin
        StoreText('xxxx');
        AreEqual(10, SizeOf(1));
    end;

    [Test]
    procedure UncompressedField()
    var
        Row: Record "NB BSS Row";
        OutS: OutStream;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Plain.CreateOutStream(OutS);
        OutS.WriteText('This is a sample Error.');
        Row.Insert();
        Row.Get(1);
        AreEqual(23, Row.Plain.Length);
    end;

    [Test]
    procedure UncompressedFieldOfAssignedRecord()
    var
        Row: Record "NB BSS Row";
        Copy: Record "NB BSS Row";
    begin
        StorePlain('This is a sample Error.');
        Row.Get(1);
        Copy := Row;
        AreEqual(23, Copy.Plain.Length);
    end;

    [Test]
    procedure CompressedFieldThroughRecordRef()
    var
        Row: Record "NB BSS Row";
        Back: Record "NB BSS Row";
        Ref: RecordRef;
    begin
        StoreText('This is a sample Error.');
        Row.Get(1);
        Ref.GetTable(Row);
        Ref.SetTable(Back);
        AreEqual(29, Back.Data.Length);
    end;

    [Test]
    procedure UncompressedEmptyBlob()
    var
        Row: Record "NB BSS Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Row.Get(1);
        AreEqual(0, Row.Plain.Length);
    end;

    [Test]
    procedure ClearedBlob()
    var
        Row: Record "NB BSS Row";
    begin
        StoreText('This is a sample Error.');
        Row.Get(1);
        Clear(Row.Data);
        Row.Modify();
        AreEqual(0, SizeOf(1));
    end;

    [Test]
    procedure TemporaryRow()
    var
        TempRow: Record "NB BSS Row" temporary;
        OutS: OutStream;
    begin
        TempRow.Id := 1;
        TempRow.Data.CreateOutStream(OutS);
        OutS.WriteText('This is a sample Error.');
        TempRow.Insert();
        TempRow.Get(1);
        AreEqual(23, TempRow.Data.Length);
    end;

    [Test]
    procedure AfterCalcFields()
    var
        Row: Record "NB BSS Row";
    begin
        StoreText('This is a sample Error.');
        Row.Get(1);
        Row.CalcFields(Data);
        AreEqual(23, Row.Data.Length);
    end;

    [Test]
    procedure ComparedWithTen()
    begin
        StoreText('This is a sample Error.');
        if SizeOf(1) < 10 then
            Error('too small');
    end;

    [Test]
    procedure HeldInIntegerField()
    var
        Row: Record "NB BSS Row";
    begin
        StoreText('This is a sample Error.');
        Row.Get(1);
        Row."Stored Size" := Row.Data.Length;
        Row.Modify();
        Row.SetRange("Stored Size", 29);
        AreEqual(1, Row.Count());
    end;

    [Test]
    procedure ShownInMessageText()
    begin
        StoreText('This is a sample Error.');
        if StrSubstNo('%1 bytes', SizeOf(1)) <> '29 bytes' then
            Error('other text');
    end;

    [Test]
    procedure ShownInPagePart()
    var
        Host: TestPage "NB BSS Host";
    begin
        StoreText('This is a sample Error.');
        Host.OpenView();
        Host.Lines.First();
        if Host.Lines.Size.Value <> '29' then
            Error('%1', Host.Lines.Size.Value);
    end;

    [Test]
    procedure EmptyBlobInPagePart()
    var
        Row: Record "NB BSS Row";
        Host: TestPage "NB BSS Host";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Host.OpenView();
        Host.Lines.First();
        if Host.Lines.Size.Value <> '0' then
            Error('%1', Host.Lines.Size.Value);
    end;

    local procedure StoreText(Content: Text)
    var
        Row: Record "NB BSS Row";
        OutS: OutStream;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Data.CreateOutStream(OutS);
        OutS.WriteText(Content);
        Row.Insert();
    end;

    local procedure StorePlain(Content: Text)
    var
        Row: Record "NB BSS Row";
        OutS: OutStream;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Plain.CreateOutStream(OutS);
        OutS.WriteText(Content);
        Row.Insert();
    end;

    local procedure SizeOf(Id: Integer): Integer
    var
        Row: Record "NB BSS Row";
    begin
        Row.Get(Id);
        exit(Row.Data.Length);
    end;

    local procedure WriteBytes(var OutS: OutStream; N: Integer)
    var
        Big: BigInteger;
        Value: Integer;
        Single: Byte;
        I: Integer;
    begin
        Big := 12345;
        for I := 1 to N do begin
            Big := (Big * 16807) mod 2147483647;
            Value := Big mod 256;
            Single := Value;
            OutS.Write(Single);
        end;
    end;

    local procedure Letters(N: Integer): Text
    var
        Tb: TextBuilder;
        Big: BigInteger;
        Letter: Integer;
        I: Integer;
    begin
        Big := 12345;
        for I := 1 to N do begin
            Big := (Big * 16807) mod 2147483647;
            Letter := Big mod 26;
            Tb.Append(CopyStr('abcdefghijklmnopqrstuvwxyz', Letter + 1, 1));
        end;
        exit(Tb.ToText());
    end;

    local procedure XmlText(Target: Integer): Text
    var
        Tb: TextBuilder;
        I: Integer;
    begin
        Tb.Append('<?xml version="1.0" encoding="utf-8"?><Import>');
        while Tb.Length() < Target - 9 do begin
            I += 1;
            Tb.Append('<Line><No>' + PadStr('', 5 - StrLen(Format(I)), '0') + Format(I) + '</No><Desc>Item description</Desc></Line>');
        end;
        Tb.Append('</Import>');
        exit(Tb.ToText());
    end;

    local procedure AreEqual(Expected: Integer; Actual: Integer)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;
}
