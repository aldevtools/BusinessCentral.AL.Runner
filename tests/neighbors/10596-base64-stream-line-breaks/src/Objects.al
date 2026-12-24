// Neighbors of al-runner issue 10596: Base64 Convert ToBase64(InStream, true[, OutStream]) of streams next to the cells of
// corpus "STR B64 Blob Holders" and "STR B64 Blob Stream History". One test per shape.
table 98900 "N96 Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(2; Data; Blob) { } field(3; Len; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnInsert()
    var
        Base64: Codeunit "Base64 Convert";
        InS: InStream;
    begin
        Data.CreateInStream(InS);
        Len := StrLen(Base64.ToBase64(InS, true));
    end;
}

table 98901 "N96 Own Temporary"
{
    TableType = Temporary;
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(2; Data; Blob) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 98902 "N96 Helper"
{
    var
        Base64: Codeunit "Base64 Convert";

    procedure Hundred(): Text
    begin
        exit(PadStr('', 100, 'A'));
    end;

    procedure Fill(var Row: Record "N96 Row"; var InS: InStream)
    var
        OutS: OutStream;
    begin
        Row.Data.CreateOutStream(OutS);
        OutS.WriteText(Hundred());
        Row.Data.CreateInStream(InS);
    end;

    procedure ConvertStream(var InS: InStream): Integer
    begin
        exit(StrLen(Base64.ToBase64(InS, true)));
    end;

    procedure ConvertCopy(Row: Record "N96 Row"): Integer
    var
        InS: InStream;
    begin
        Row.Data.CreateInStream(InS);
        exit(StrLen(Base64.ToBase64(InS, true)));
    end;

    [TryFunction]
    procedure TryConvert(var InS: InStream; var Len: Integer)
    begin
        Len := StrLen(Base64.ToBase64(InS, true));
    end;

    [IntegrationEvent(false, false)]
    procedure OnConvert(var InS: InStream; var Len: Integer)
    begin
    end;

    procedure ConvertInEvent(var InS: InStream) Len: Integer
    begin
        OnConvert(InS, Len);
    end;

    procedure Check(Actual: Integer; Expected: Integer)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;
}

codeunit 98903 "N96 Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"N96 Helper", 'OnConvert', '', false, false)]
    local procedure Convert(var InS: InStream; var Len: Integer)
    var
        Base64: Codeunit "Base64 Convert";
    begin
        Len := StrLen(Base64.ToBase64(InS, true));
    end;
}

// Shapes served: the result is the one the corpus cell named in differences.tsv pins.
codeunit 98904 "N96 Served"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "N96 Helper";
        Base64: Codeunit "Base64 Convert";

    [Test]
    procedure WithoutLineBreaksAfterAReadConvertsTheRest()
    var
        Row: Record "N96 Row" temporary;
        InS: InStream;
        T: Text;
    begin
        H.Fill(Row, InS);
        InS.ReadText(T, 10);
        H.Check(StrLen(Base64.ToBase64(InS)), 120);
    end;

    [Test]
    procedure StreamHandedByVarToAnotherCodeunit()
    var
        Row: Record "N96 Row" temporary;
        InS: InStream;
    begin
        H.Fill(Row, InS);
        H.Check(H.ConvertStream(InS), 138);
    end;

    [Test]
    procedure RecordHandedByValue()
    var
        Row: Record "N96 Row" temporary;
        InS: InStream;
    begin
        H.Fill(Row, InS);
        H.Check(H.ConvertCopy(Row), 138);
    end;

    [Test]
    procedure TryFunctionCaller()
    var
        Row: Record "N96 Row" temporary;
        InS: InStream;
        Len: Integer;
    begin
        H.Fill(Row, InS);
        if not H.TryConvert(InS, Len) then
            Error('failed');
        H.Check(Len, 138);
    end;

    [Test]
    procedure EventSubscriberCaller()
    var
        Row: Record "N96 Row" temporary;
        InS: InStream;
    begin
        H.Fill(Row, InS);
        H.Check(H.ConvertInEvent(InS), 138);
    end;

    [Test]
    procedure TableTriggerCaller()
    var
        Row: Record "N96 Row" temporary;
        InS: InStream;
    begin
        H.Fill(Row, InS);
        Row.Insert(true);
        H.Check(Row.Len, 138);
    end;

    [Test]
    procedure ArrayElementRecord()
    var
        Rows: array[2] of Record "N96 Row" temporary;
        InS: InStream;
    begin
        H.Fill(Rows[2], InS);
        H.Check(StrLen(Base64.ToBase64(InS, true)), 138);
    end;

    [Test]
    procedure PositionAskedBefore()
    var
        Row: Record "N96 Row" temporary;
        InS: InStream;
    begin
        H.Fill(Row, InS);
        H.Check(InS.Position(), 1);
        H.Check(StrLen(Base64.ToBase64(InS, true)), 138);
    end;

    [Test]
    procedure SecondStreamAfterACallOnTheFirst()
    var
        Row: Record "N96 Row" temporary;
        InS: InStream;
        InS2: InStream;
    begin
        H.Fill(Row, InS);
        H.Check(StrLen(Base64.ToBase64(InS, true)), 138);
        Row.Data.CreateInStream(InS2);
        H.Check(StrLen(Base64.ToBase64(InS2, true)), 138);
    end;

    [Test]
    procedure BlobWrittenTwiceBeforeTheStream()
    var
        Row: Record "N96 Row" temporary;
        OutS: OutStream;
        InS: InStream;
    begin
        H.Fill(Row, InS);
        Row.Data.CreateOutStream(OutS);
        OutS.WriteText('B');
        Row.Data.CreateInStream(InS);
        H.Check(StrLen(Base64.ToBase64(InS, true)), 138);
    end;
}

// Shapes no cell measured: main refuses them and the head keeps refusing them, so none has an entry.
codeunit 98905 "N96 Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "N96 Helper";
        Base64: Codeunit "Base64 Convert";

    [Test]
    procedure ReadTextStoppedAtALineFeed()
    var
        Row: Record "N96 Row" temporary;
        OutS: OutStream;
        InS: InStream;
        T: Text;
    begin
        Row.Data.CreateOutStream(OutS);
        OutS.WriteText('one');
        OutS.WriteText();
        OutS.WriteText(H.Hundred());
        Row.Data.CreateInStream(InS);
        InS.ReadText(T);
        Base64.ToBase64(InS, true);
    end;

    [Test]
    procedure ByteReadBefore()
    var
        Row: Record "N96 Row" temporary;
        InS: InStream;
        B: Byte;
    begin
        H.Fill(Row, InS);
        InS.Read(B);
        Base64.ToBase64(InS, true);
    end;

    [Test]
    procedure ResetPositionBefore()
    var
        Row: Record "N96 Row" temporary;
        InS: InStream;
        T: Text;
    begin
        H.Fill(Row, InS);
        InS.ReadText(T, 10);
        InS.ResetPosition();
        Base64.ToBase64(InS, true);
    end;

    [Test]
    procedure Utf16InStream()
    var
        Row: Record "N96 Row" temporary;
        InS: InStream;
    begin
        H.Fill(Row, InS);
        Row.Data.CreateInStream(InS, TextEncoding::UTF16);
        Base64.ToBase64(InS, true);
    end;

    [Test]
    procedure WindowsInStream()
    var
        Row: Record "N96 Row" temporary;
        InS: InStream;
    begin
        H.Fill(Row, InS);
        Row.Data.CreateInStream(InS, TextEncoding::Windows);
        Base64.ToBase64(InS, true);
    end;

    [Test]
    procedure Utf8InStreamReadBefore()
    var
        Row: Record "N96 Row" temporary;
        InS: InStream;
        T: Text;
    begin
        H.Fill(Row, InS);
        Row.Data.CreateInStream(InS, TextEncoding::UTF8);
        InS.ReadText(T, 10);
        Base64.ToBase64(InS, true);
    end;

    [Test]
    procedure RecordClearedAfterTheStream()
    var
        Row: Record "N96 Row" temporary;
        InS: InStream;
    begin
        H.Fill(Row, InS);
        Clear(Row);
        Base64.ToBase64(InS, true);
    end;

    [Test]
    procedure BlobOpenedForWritingAfterTheStream()
    var
        Row: Record "N96 Row" temporary;
        OutS: OutStream;
        InS: InStream;
    begin
        H.Fill(Row, InS);
        Row.Data.CreateOutStream(OutS);
        Base64.ToBase64(InS, true);
    end;

    [Test]
    procedure HttpContentStream()
    var
        Content: HttpContent;
        InS: InStream;
    begin
        Content.WriteFrom(H.Hundred());
        Content.ReadAs(InS);
        Base64.ToBase64(InS, true);
    end;

    [Test]
    procedure ReadTextAfterTheCall()
    var
        Row: Record "N96 Row" temporary;
        InS: InStream;
        T: Text;
    begin
        H.Fill(Row, InS);
        Base64.ToBase64(InS, true);
        InS.ReadText(T);
    end;

    [Test]
    procedure PositionAfterTheCall()
    var
        Row: Record "N96 Row" temporary;
        InS: InStream;
    begin
        H.Fill(Row, InS);
        Base64.ToBase64(InS, true);
        if InS.Position() > 0 then;
    end;

    [Test]
    procedure WithoutLineBreaksAfterTheCall()
    var
        Row: Record "N96 Row" temporary;
        InS: InStream;
    begin
        H.Fill(Row, InS);
        Base64.ToBase64(InS, true);
        Base64.ToBase64(InS, false);
    end;

    [Test]
    procedure EosAfterTheCallOnABlobWrittenSince()
    var
        Row: Record "N96 Row" temporary;
        OutS: OutStream;
        InS: InStream;
    begin
        H.Fill(Row, InS);
        Base64.ToBase64(InS, true);
        Row.Data.CreateOutStream(OutS);
        OutS.WriteText('B');
        if InS.EOS() then;
    end;

    [Test]
    procedure Utf8SecondCall()
    var
        Row: Record "N96 Row" temporary;
        OutS: OutStream;
        InS: InStream;
    begin
        Row.Data.CreateOutStream(OutS);
        OutS.WriteText(H.Hundred());
        Row.Data.CreateInStream(InS, TextEncoding::UTF8);
        Base64.ToBase64(InS, true);
        Base64.ToBase64(InS, true);
    end;

    [Test]
    procedure Utf8EosAfterTheCall()
    var
        Row: Record "N96 Row" temporary;
        OutS: OutStream;
        InS: InStream;
    begin
        Row.Data.CreateOutStream(OutS);
        OutS.WriteText(H.Hundred());
        Row.Data.CreateInStream(InS, TextEncoding::UTF8);
        Base64.ToBase64(InS, true);
        if InS.EOS() then;
    end;

    [Test]
    procedure Utf8LengthAfterTheCall()
    var
        Row: Record "N96 Row" temporary;
        OutS: OutStream;
        InS: InStream;
    begin
        Row.Data.CreateOutStream(OutS);
        OutS.WriteText(H.Hundred());
        Row.Data.CreateInStream(InS, TextEncoding::UTF8);
        Base64.ToBase64(InS, true);
        if InS.Length() > 0 then;
    end;
}
