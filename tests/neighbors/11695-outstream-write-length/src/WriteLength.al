// The shapes next to OutStream.Write(Text, Length) on a UTF-8 stream (al-runner issue 11695). The expected values are those of
// corpus PR 2817 and 2832 (codeunits "LT P89 Stream Text", "LT P110 File Streams" and "LT P89 Stream Events").

table 78690 "NWL Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
        field(3; Txt; Text[20]) { }
    }
    keys { key(PK; Id) { } }
}

codeunit 78691 "NWL Helper"
{
    procedure Hex(var Row: Record "NWL Row" temporary) Result: Text
    var
        Ins: InStream;
        B: Byte;
        Digits: Text;
    begin
        Digits := '0123456789ABCDEF';
        Row.Data.CreateInStream(Ins);
        while not Ins.EOS() do begin
            Ins.Read(B);
            Result += CopyStr(Digits, (B div 16) + 1, 1) + CopyStr(Digits, (B mod 16) + 1, 1);
        end;
    end;

    procedure Written(V: Text; Length: Integer; Encoding: TextEncoding): Text
    var
        Row: Record "NWL Row" temporary;
        Out: OutStream;
        N: Integer;
    begin
        Row.Data.CreateOutStream(Out, Encoding);
        N := Out.Write(V, Length);
        exit(Format(N) + ':' + Hex(Row));
    end;

    procedure Equal(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    procedure Pair() V: Text
    begin
        V := 'a--b';
        V[2] := 55357;
        V[3] := 56832;
    end;
}

codeunit 78692 "NWL Whole Text"
{
    Subtype = Test;

    var
        H: Codeunit "NWL Helper";

    [Test]
    procedure Utf8_LengthInside()
    begin
        H.Equal('6:616263646500', H.Written('abcde', 2, TextEncoding::UTF8));
    end;

    [Test]
    procedure Utf8_LengthZero()
    begin
        H.Equal('6:616263646500', H.Written('abcde', 0, TextEncoding::UTF8));
    end;

    [Test]
    procedure Utf16_LengthInside()
    begin
        H.Equal('12:610062006300640065000000', H.Written('abcde', 2, TextEncoding::UTF16));
    end;

    [Test]
    procedure Utf8_NonAscii()
    begin
        H.Equal('8:61C3A9E282AC6200', H.Written('aé€b', 2, TextEncoding::UTF8));
    end;

    [Test]
    procedure Utf8_Pair_LengthBetweenHalves()
    begin
        H.Equal('7:61F09F98806200', H.Written(H.Pair(), 2, TextEncoding::UTF8));
    end;

    [Test]
    procedure Utf8_ZeroCharacterInside()
    var
        Builder: TextBuilder;
    begin
        Builder.Append('ab');
        Builder.Length(4);
        Builder.Append('cd');
        H.Equal('7:61620000636400', H.Written(Builder.ToText(), 3, TextEncoding::UTF8));
    end;

    [Test]
    procedure Utf8_Variant()
    var
        Row: Record "NWL Row" temporary;
        Out: OutStream;
        V: Variant;
    begin
        V := 'abcde';
        Row.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Out.Write(V, 2);
        H.Equal('616263646500', H.Hex(Row));
    end;

    [Test]
    procedure Utf8_TextField()
    var
        Row: Record "NWL Row" temporary;
        Out: OutStream;
    begin
        Row.Txt := 'abcde';
        Row.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Out.Write(Row.Txt, 2);
        H.Equal('616263646500', H.Hex(Row));
    end;

    [Test]
    procedure Utf8_SeveralWrites()
    var
        Row: Record "NWL Row" temporary;
        Out: OutStream;
    begin
        Row.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Out.Write('abc', 2);
        Out.Write('de');
        Out.WriteText('fg');
        Out.Write('hij', 1);
        H.Equal('61626300646500666768696A00', H.Hex(Row));
    end;

    [Test]
    procedure Utf8_InTryFunction_ResultUnused()
    var
        Row: Record "NWL Row" temporary;
        Out: OutStream;
    begin
        Row.Data.CreateOutStream(Out, TextEncoding::UTF8);
        TryWrite(Out);
        H.Equal('616263646500', H.Hex(Row));
    end;

    [TryFunction]
    local procedure TryWrite(var Out: OutStream)
    begin
        Out.Write('abcde', 2);
    end;
}

codeunit 78693 "NWL Code Pages"
{
    Subtype = Test;

    var
        H: Codeunit "NWL Helper";

    [Test]
    procedure Windows_Pair_LengthBetweenHalves()
    begin
        H.Equal('3:613F00', H.Written(H.Pair(), 2, TextEncoding::Windows));
    end;

    [Test]
    procedure MsDos_Pair_LengthAfterPair()
    begin
        H.Equal('4:613F3F00', H.Written(H.Pair(), 3, TextEncoding::MSDos));
    end;

    [Test]
    procedure Default_Pair_LengthBetweenHalves()
    var
        Row: Record "NWL Row" temporary;
        Out: OutStream;
    begin
        Row.Data.CreateOutStream(Out);
        Out.Write(H.Pair(), 2);
        H.Equal('613F00', H.Hex(Row));
    end;
}

codeunit 78694 "NWL As Before"
{
    Subtype = Test;

    var
        H: Codeunit "NWL Helper";

    [Test]
    procedure Windows_LengthInside()
    begin
        H.Equal('3:616200', H.Written('abcde', 2, TextEncoding::Windows));
    end;

    [Test]
    procedure MsDos_LengthZero()
    begin
        H.Equal('1:00', H.Written('abcde', 0, TextEncoding::MSDos));
    end;

    [Test]
    procedure Windows_Pair_LengthBeforePair()
    begin
        H.Equal('2:6100', H.Written(H.Pair(), 1, TextEncoding::Windows));
    end;

    [Test]
    procedure Windows_Pair_LengthOfText()
    begin
        H.Equal('5:613F3F6200', H.Written(H.Pair(), 4, TextEncoding::Windows));
    end;

    [Test]
    procedure Utf8_LengthOfText()
    begin
        H.Equal('6:616263646500', H.Written('abcde', 5, TextEncoding::UTF8));
    end;

    [Test]
    procedure Utf8_NegativeLength()
    begin
        H.Equal('6:616263646500', H.Written('abcde', -1, TextEncoding::UTF8));
    end;

    [Test]
    procedure Utf8_EmptyText()
    begin
        H.Equal('1:00', H.Written('', 0, TextEncoding::UTF8));
    end;

    [Test]
    procedure Code_Utf8_And_Windows()
    var
        Row: Record "NWL Row" temporary;
        Out: OutStream;
        C: Code[10];
    begin
        C := 'ABCDE';
        Row.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Out.Write(C, 2);
        H.Equal('414243444500', H.Hex(Row));
        Clear(Row);
        Row.Data.CreateOutStream(Out, TextEncoding::Windows);
        Out.Write(C, 2);
        H.Equal('414243444500', H.Hex(Row));
    end;

    [Test]
    procedure WriteText_Utf8_And_Windows()
    var
        Row: Record "NWL Row" temporary;
        Out: OutStream;
    begin
        Row.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Out.WriteText('abcde', 2);
        H.Equal('6162636465', H.Hex(Row));
        Clear(Row);
        Row.Data.CreateOutStream(Out, TextEncoding::Windows);
        Out.WriteText('abcde', 2);
        H.Equal('6162', H.Hex(Row));
    end;

    [Test]
    procedure Integer_Utf8()
    var
        Row: Record "NWL Row" temporary;
        Out: OutStream;
        I: Integer;
    begin
        I := 258;
        Row.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Out.Write(I, 4);
        H.Equal('02010000', H.Hex(Row));
    end;
}

codeunit 78695 "NWL Lone Half"
{
    Subtype = Test;

    var
        H: Codeunit "NWL Helper";

    [Test]
    procedure Utf8_LoneHalf_StaysRefused()
    var
        V: Text;
    begin
        V := 'abc';
        V[2] := 55357;
        H.Equal('6:61EFBFBD6300', H.Written(V, 2, TextEncoding::UTF8));
    end;
}

codeunit 78696 "NWL Accent"
{
    Subtype = Test;

    var
        H: Codeunit "NWL Helper";

    [Test]
    procedure Windows_Accent_StaysRefused()
    var
        V: Text;
    begin
        V := 'abc';
        V[2] := 769;
        H.Equal('3:61B400', H.Written(V, 2, TextEncoding::Windows));
    end;
}

// A Char keeps the answer main gives, which is not BC's: both tests hold BC's value and fail on both sides alike.
codeunit 78697 "NWL Char"
{
    Subtype = Test;

    var
        H: Codeunit "NWL Helper";

    [Test]
    procedure Utf8_Char_KeepsMainsAnswer()
    begin
        H.Equal('E900', WriteChar(1));
    end;

    [Test]
    procedure Utf8_Char_LengthZero_KeepsMainsAnswer()
    begin
        asserterror WriteChar(0);
        H.Equal('InvalidStreamLength', GetLastErrorCode());
    end;

    local procedure WriteChar(Length: Integer): Text
    var
        Row: Record "NWL Row" temporary;
        Out: OutStream;
        C: Char;
    begin
        C := 233;
        Row.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Out.Write(C, Length);
        exit(H.Hex(Row));
    end;
}

codeunit 78698 "NWL File Streams"
{
    Subtype = Test;

    var
        H: Codeunit "NWL Helper";

    [Test]
    procedure File_Utf8()
    begin
        H.Equal('6', Created(TextEncoding::UTF8));
    end;

    [Test]
    procedure File_Utf16()
    begin
        H.Equal('12', Created(TextEncoding::UTF16));
    end;

    [Test]
    procedure File_Windows()
    begin
        H.Equal('3', Created(TextEncoding::Windows));
    end;

    [Test]
    procedure File_AfterSeek()
    var
        F: File;
        Out: OutStream;
    begin
        F.CreateTempFile(TextEncoding::UTF8);
        F.Seek(0);
        F.CreateOutStream(Out);
        Out.Write('abcde', 2);
        H.Equal('6', Format(F.Len()));
        F.Close();
    end;

    [Test]
    procedure File_Temporary()
    var
        F: File;
        Out: OutStream;
    begin
        F.CreateTempFile(TextEncoding::UTF8);
        F.CreateOutStream(Out);
        Out.Write('abcde', 2);
        H.Equal('6', Format(F.Len()));
        F.Close();
    end;

    [Test]
    procedure File_Opened_Utf8()
    begin
        H.Equal('10:6162636465005A5A5A5A', Opened(TextEncoding::UTF8));
    end;

    [Test]
    procedure File_Opened_Utf16()
    begin
        H.Equal('12:610062006300640065000000', Opened(TextEncoding::UTF16));
    end;

    [Test]
    procedure File_Opened_Windows()
    begin
        H.Equal('10:6162005A5A5A5A5A5A5A', Opened(TextEncoding::Windows));
    end;

    local procedure Opened(Encoding: TextEncoding) Result: Text
    var
        Row: Record "NWL Row" temporary;
        F: File;
        Ins: InStream;
        Out: OutStream;
        Name: Text;
    begin
        Name := 'nwl-write-length.txt';
        F.Create(Name, TextEncoding::Windows);
        F.CreateOutStream(Out);
        Out.WriteText('ZZZZZZZZZZ');
        F.Close();
        F.WriteMode(true);
        F.Open(Name, Encoding);
        F.CreateOutStream(Out);
        Out.Write('abcde', 2);
        Result := Format(F.Len()) + ':';
        F.Seek(0);
        F.CreateInStream(Ins);
        Row.Data.CreateOutStream(Out);
        CopyStream(Out, Ins);
        F.Close();
        Erase(Name);
        exit(Result + H.Hex(Row));
    end;

    local procedure Created(Encoding: TextEncoding) Length: Text
    var
        F: File;
        Out: OutStream;
        Name: Text;
    begin
        Name := 'nwl-write-length.txt';
        F.Create(Name, Encoding);
        F.CreateOutStream(Out);
        Out.Write('abcde', 2);
        Length := Format(F.Len());
        F.Close();
        Erase(Name);
    end;
}

// The streams two report events hand to their subscriber. BC cuts there (default encoding), as main does; they are written as
// UTF-8 here, a fault of its own, so only ASCII texts.
report 78700 "NWL Custom"
{
    DefaultRenderingLayout = Custom;
    dataset { dataitem(I; Integer) { DataItemTableView = where(Number = const(1)); column(No; Number) { } } }
    rendering { layout(Custom) { Type = Custom; LayoutFile = './src/Custom.nwl'; MimeType = 'application/x-nwl'; } }
}

report 78701 "NWL Rdlc"
{
    DefaultRenderingLayout = Rdlc;
    dataset { dataitem(I; Integer) { DataItemTableView = where(Number = const(1)); column(No; Number) { } } }
    rendering { layout(Rdlc) { Type = RDLC; LayoutFile = './src/Rdlc.rdl'; } }
}

codeunit 78702 "NWL Event Writer"
{
    EventSubscriberInstance = Manual;

    var
        ToCopy: Boolean;

    procedure WriteToCopy()
    begin
        ToCopy := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'CustomDocumentMergerEx', '', false, false)]
    local procedure OnMerge(ObjectID: Integer; ReportAction: Option SaveAsPdf,SaveAsWord,SaveAsExcel,Preview,Print,SaveAsHtml; ObjectPayload: JsonObject; XmlData: InStream; LayoutData: InStream; var DocumentStream: OutStream; var Success: Boolean)
    begin
        WriteOne(DocumentStream);
        Success := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentReady', '', false, false)]
    local procedure OnReady(ObjectId: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var TargetStream: OutStream; var Success: Boolean)
    begin
        WriteOne(TargetStream);
        Success := true;
    end;

    local procedure WriteOne(var Out: OutStream)
    var
        Copied: OutStream;
    begin
        if ToCopy then begin
            Copied := Out;
            Copied.Write('abcde', 2);
        end else
            Out.Write('abcde', 2);
    end;
}

codeunit 78703 "NWL Report Streams"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "NWL Helper";

    [Test]
    procedure MergerStream()
    begin
        H.Equal('616200', Saved(Report::"NWL Custom", ReportFormat::Pdf, false));
    end;

    [Test]
    procedure MergerStream_Copied()
    begin
        H.Equal('616200', Saved(Report::"NWL Custom", ReportFormat::Pdf, true));
    end;

    [Test]
    procedure DocumentReadyStream()
    begin
        H.Equal('616200', Saved(Report::"NWL Rdlc", ReportFormat::Xml, false));
    end;

    [Test]
    procedure DocumentReadyStream_Copied()
    begin
        H.Equal('616200', Saved(Report::"NWL Rdlc", ReportFormat::Xml, true));
    end;

    [Test]
    procedure MergerStream_ThenOwnStream()
    // The mark belongs to the event's stream, not to the blob the report is saved to.
    var
        Row: Record "NWL Row" temporary;
        Out: OutStream;
    begin
        SaveTo(Row, Report::"NWL Custom", ReportFormat::Pdf, false);
        Row.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Out.Write('abcde', 2);
        H.Equal('616263646500', H.Hex(Row));
    end;

    local procedure Saved(ReportId: Integer; Fmt: ReportFormat; ToCopy: Boolean): Text
    var
        Row: Record "NWL Row" temporary;
    begin
        SaveTo(Row, ReportId, Fmt, ToCopy);
        exit(H.Hex(Row));
    end;

    local procedure SaveTo(var Row: Record "NWL Row" temporary; ReportId: Integer; Fmt: ReportFormat; ToCopy: Boolean)
    var
        Writer: Codeunit "NWL Event Writer";
        Out: OutStream;
    begin
        if ToCopy then
            Writer.WriteToCopy();
        BindSubscription(Writer);
        Row.Data.CreateOutStream(Out);
        Report.SaveAs(ReportId, '', Fmt, Out);
    end;
}
