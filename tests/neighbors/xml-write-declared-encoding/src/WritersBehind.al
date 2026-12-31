// What a writer other than OutStream.Write does behind the last write into the Blob, and an XML WriteTo over the stored content of
// a Blob field that was read without CalcFields. One rule per test; every expected value is BC's (corpus PR 2976), except in the
// first test and the two FromBase64 refusals: no cell measures that writer.
codeunit 79610 "WDE Writers Behind"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Main's bytes so far, so main's answer. First, so that no refused test of main's runs before it.
    [Test]
    procedure UnmeasuredWriter_BehindMainsBytes_MainsAnswer()
    begin
        Cell('D8,64', '51:' + Utf8() + '<r />abc');
        Cell('Q,64', '876:~EF~BB~BF[Q]abc');
    end;

    [Test]
    procedure PortBehindText_NoMark()
    begin
        Cell('T,P,P', '338:12[P][P]');
        Cell('T,O,P,P', '338:~FF~FE[P][P]');
        Cell('T,B,P', '174:12DCBA[P]');
        Cell('T,C,P', '176:12ABCDEF[P]');
        Cell('T,Dn,P', '170:12[P]');
        Cell('T,E,P', '170:12[P]');
    end;

    [Test]
    procedure PortBehindDocument_NoMark()
    begin
        Cell('Dn,P', '170:~FF~FE[P]');
        Cell('D8,P', '211:' + Utf8() + '[P]');
        Cell('D8,P,P', '379:' + Utf8() + '[P][P]');
        Cell('X8,P', '225:' + BuiltUtf8() + '[P]');
        Cell('X8,P,P', '393:' + BuiltUtf8() + '[P][P]');
        Cell('X1,P', '227:' + BuiltIso() + '[P]');
        Cell('Dw,P,P', '383:' + W1252() + '[P][P]');
        Cell('Dw,O,P,P', '338:~FF~FE[P][P]');
        Cell('Dw,B,P', '219:' + W1252() + 'DCBA[P]');
        Cell('Dw,W,P', '218:' + W1252() + 'ABC[P]');
        Cell('Dw,J,P', '215:' + W1252() + '[P]');
    end;

    [Test]
    procedure QueryBehindTextOrDocument_NoMark()
    begin
        Cell('T,P,Q', '1040:12[P][Q]');
        Cell('Dw,P,Q', '1085:' + W1252() + '[P][Q]');
        Cell('D8,Q', '913:' + Utf8() + '[Q]');
        Cell('X8,Q', '927:' + BuiltUtf8() + '[Q]');
        Cell('X1,Q', '929:' + BuiltIso() + '[Q]');
    end;

    [Test]
    procedure QueryXml_StreamStays_PlainBlob()
    begin
        Cell('Q,Q', '873:~EF~BB~BF[Q]');
        Cell('Q,P', '873:~FF~FE[P]t-com:xml-msdata">...');
    end;

    [Test]
    procedure QueryXml_StreamStays_BehindTextOrDocument()
    begin
        Cell('T,Q,Q', '872:12[Q]');
        Cell('T,O,Q,Q', '873:~EF~BB~BF[Q]');
        Cell('T,Q,P', '872:12[P]-com:xml-msdata">...');
        Cell('Dw,Q,Q', '917:' + W1252() + '[Q]');
        Cell('Dw,Q,W', '917:' + W1252() + 'ABC...');
    end;

    [Test]
    procedure ReportXml_StreamStays_PlainBlob()
    begin
        Cell('R,R', '~EF~BB~BF[R]');
    end;

    [Test]
    procedure ReportXml_StreamStays_BehindTextOrDocument()
    begin
        Cell('T,R,W', '12ABC[R]');
        Cell('Dw,R,W', W1252() + 'ABC[R]');
        Cell('D8,R,W', Utf8() + 'ABC[R]');
        Cell('D16,R,W', Utf16() + 'ABC[R]');
        Cell('X8,R,W', BuiltUtf8() + 'ABC[R]');
        Cell('Dw,R,P', W1252() + '[P]...');
    end;

    [Test]
    procedure MediaExportStream_StreamStays()
    begin
        Cell('T,M,W', '7:12ABCIA');
        Cell('Dw,M,W', '52:' + W1252() + 'ABCIA');
        Cell('D8,M,W', '48:' + Utf8() + 'ABCIA');
        Cell('D16,M,W', '94:' + Utf16() + 'ABCIA~00/~00>~00');
        Cell('X8,M,W', '62:' + BuiltUtf8() + 'ABCIA');
        Cell('Dw,M,P', '215:' + W1252() + '[P]');
    end;

    [Test]
    procedure XmlPort_StreamGoesBehind()
    begin
        Cell('Dw,P,W', '218:' + W1252() + '[P]ABC');
    end;

    [Test]
    procedure CsvPort_StreamGoesBehind()
    begin
        Cell('T,CSV,W', '10:12"val"ABC');
        Cell('Dw,CSV,W', '55:' + W1252() + '"val"ABC');
        Cell('D8,CSV,W', '51:' + Utf8() + '"val"ABC');
    end;

    [Test]
    procedure FixedPort_StreamGoesBehind()
    begin
        Cell('T,FIX,W', '10:12val  ABC');
        Cell('Dw,FIX,W', '55:' + W1252() + 'val  ABC');
        Cell('D8,FIX,W', '51:' + Utf8() + 'val  ABC');
    end;

    [Test]
    procedure StoredContentWithoutCalcFields_IsNoOldContent()
    begin
        Stored(200, 'D8', '48:' + Utf8() + '<r />');
        Stored(20, 'D8', '48:' + Utf8() + '<r />');
        Stored(200, 'Dw', '52:' + W1252() + '<r />');
        Stored(20, 'Dw', '52:' + W1252() + '<r />');
        Stored(200, 'Dw,W', '52:' + W1252() + 'ABC/>');
        Stored(200, 'X8', '62:' + BuiltUtf8() + '<r />');
        Stored(200, 'X1', '64:' + BuiltIso() + '<r />');
        Stored(200, 'Dn', '48:' + Utf8() + '<r />');
    end;

    [Test]
    procedure TemporaryStoredContent_IsNoOldContent()
    begin
        StoredTemp(20, 'D8', '48:' + Utf8() + '<r />');
        StoredTemp(20, 'Dw', '52:' + W1252() + '<r />');
    end;

    [Test]
    procedure XmlCommentOverDocumentRoot_Served()
    begin
        Cell('Dw,K', '55:' + W1252() + '<!--c-->');
    end;

    // The writer matrix (corpus PR 2976): one row per rule and per writer no test above has, then the same into a File.
    [Test]
    procedure NodeWriters_StreamStays()
    begin
        Cell('D8,TX', '48:' + Utf8() + 'tr />');
        Cell('D8,CD', '56:' + Utf8() + '<![CDATA[d]]>');
        Cell('D8,PI', '50:' + Utf8() + '<?i n?>');
        Cell('D8,E', '48:' + Utf8() + '<r />');
    end;

    [Test]
    procedure Attribute_StreamGoesBehind()
    begin
        Cell('D8,AT,W', '51:' + Utf8() + 'a="u"ABC');
    end;

    [Test]
    procedure DocumentSecond_DeclarationAtThePositionRootAtTheEnd()
    begin
        Cell('T,D8', '47:12<?xml version="1.0" encoding="utf-8"?>~0D~0A<r />');
        Cell('D8,D8', '88:' + Utf8() + '<?xml version="1.0" encoding="utf-8"?>~0D~0A<r />');
        Cell('Q,D8', '878:' + Utf8() + '...');
        Cell('DO,W', '46:~EF~BB~BF<?xml version="1.0" encoding="utf-8"?>ABC/>');
    end;

    [Test]
    procedure IntoAFile_TheBlobBytes()
    begin
        FileCell('Dw,W', '52:' + W1252() + 'ABC/>');
        FileCell('D8,K', '51:' + Utf8() + '<!--c-->');
        FileCell('D8,D8', '88:' + Utf8() + '<?xml version="1.0" encoding="utf-8"?>~0D~0A<r />');
    end;

    [Test]
    procedure QueryCsvIntoAFile_TheNextWriteTextFails()
    var
        F: File;
        OutS: OutStream;
    begin
        F.Create(TemporaryPath() + 'wde-closed.bin');
        F.CreateOutStream(OutS);
        Write('QC', OutS);
        asserterror OutS.WriteText('ABC');
        if GetLastErrorText() <> 'Unable to write data to stream.' then
            Error('expected the write to fail, was <<%1>>', GetLastErrorText());
        F.Close();
    end;

    // Main wrote the second query behind the first, BC over it: no answer of main's is left to give.
    [Test]
    procedure Base64BehindTwoQueries_Refused()
    begin
        Cell('Q,Q,64', '');
    end;

    [Test]
    procedure Base64BehindWindows1252Document_Refused()
    begin
        Cell('Dw,64', '');
    end;

    // Query.SaveAsCsv behind content that a writer put there is refused.
    [Test]
    procedure QueryCsvBehindUnmeasuredWriter_Refused()
    begin
        Cell('64,QC', '');
    end;

    [Test]
    procedure QueryCsvBehindUnmeasuredWriterAndText_Refused()
    begin
        Cell('64,W,QC', '');
    end;

    // A second OutStream on old content has its own position, which no cell measures.
    [Test]
    procedure QueryCsvBehindSecondOutStreamAndQuery_Refused()
    begin
        Cell('W,O,Q,QC', '');
    end;

    // Behind two writers, where the receiver's own kept-position path does not reach: XmlWriteOptions and XmlNode as the
    // receiver's own type.
    [Test]
    procedure XmlNodeBehindTwoWriters_Served()
    begin
        Cell('Q,Q,oK', '873:~EF~BB~BF<!--c-->...');
        Cell('D8,Q,nK', '913:' + Utf8() + '<!--c-->...');
        Cell('D8,Q,oK', '913:' + Utf8() + '<!--c-->...');
        Cell('W,M,oK', '11:ABC<!--c-->');
    end;

    // The nodes through XmlNode, with and without XmlWriteOptions, leave the stream where their own types do.
    [Test]
    procedure XmlNodeBehindQueryXml_Served()
    begin
        Cell('Q,nK', '873:~EF~BB~BF<!--c-->...');
        Cell('Q,nTX', '873:~EF~BB~BFt...');
        Cell('Q,nCD', '873:~EF~BB~BF<![CDATA[d]]>...');
        Cell('Q,nPI', '873:~EF~BB~BF<?i n?>...');
        Cell('Q,nAT,W', '873:a="u"ABC...');
        Cell('Q,oK', '873:~EF~BB~BF<!--c-->...');
    end;

    [Test]
    procedure XmlNodeBehindReportXml_Served()
    begin
        Cell('R,nK', '~EF~BB~BF<!--c-->...');
        Cell('R,nTX', '~EF~BB~BFt...');
        Cell('R,nCD', '~EF~BB~BF<![CDATA[d]]>...');
        Cell('R,nPI', '~EF~BB~BF<?i n?>...');
        Cell('R,nAT,W', 'a="u"ABC...');
        Cell('R,oK', '~EF~BB~BF<!--c-->...');
    end;

    [Test]
    procedure XmlNodeBehindMediaExport_Served()
    begin
        Cell('M,nK', '11:~EF~BB~BF<!--c-->');
        Cell('M,nTX', '5:~EF~BB~BFtA');
        Cell('M,nCD', '16:~EF~BB~BF<![CDATA[d]]>');
        Cell('M,nPI', '10:~EF~BB~BF<?i n?>');
        Cell('M,nAT,W', '8:a="u"ABC');
        Cell('M,oK', '11:~EF~BB~BF<!--c-->');
    end;

    // Refused tests run last: a test behind a refused one is flagged.
    [Test]
    procedure QueryCsv_StreamStays()
    begin
        Cell('T,QC,W', '15:12ABCTxt~0D~0A5,q~0D~0A');
        Cell('Dw,QC,W', '60:' + W1252() + 'ABCTxt~0D~0A5,q~0D~0A');
        Cell('D8,QC,W', '56:' + Utf8() + 'ABCTxt~0D~0A5,q~0D~0A');
    end;

    [Test]
    procedure QueryCsvBehindMeasuredWriter_Refused()
    begin
        Cell('W,QC', '16:ABCPK,Txt~0D~0A5,q~0D~0A');
        Cell('B,QC', '17:DCBAPK,Txt~0D~0A5,q~0D~0A');
        Cell('C,QC', '19:ABCDEFPK,Txt~0D~0A5,q~0D~0A');
        Cell('J,QC', '13:PK,Txt~0D~0A5,q~0D~0A');
        Cell('Q,QC', '873:PK,Txt~0D~0A5,q~0D~0A...');
    end;

    local procedure WriteNode(Step: Text; var Target: OutStream)
    var
        Node: XmlNode;
        Options: XmlWriteOptions;
    begin
        case Step of
            'nK', 'oK':
                Node := XmlComment.Create('c').AsXmlNode();
            'nTX':
                Node := XmlText.Create('t').AsXmlNode();
            'nCD':
                Node := XmlCData.Create('d').AsXmlNode();
            'nPI':
                Node := XmlProcessingInstruction.Create('i', 'n').AsXmlNode();
            'nAT':
                Node := XmlAttribute.Create('a', 'u').AsXmlNode();
            else
                Error('no step %1', Step);
        end;
        if Step = 'oK' then begin
            Options.PreserveWhitespace(true);
            Node.WriteTo(Options, Target);
        end else
            Node.WriteTo(Target);
    end;

    local procedure W1252(): Text
    begin
        exit('<?xml version="1.0" encoding="windows-1252"?>~0D~0A');
    end;

    local procedure Utf8(): Text
    begin
        exit('~EF~BB~BF<?xml version="1.0" encoding="utf-8"?>~0D~0A');
    end;

    local procedure BuiltUtf8(): Text
    begin
        exit('~EF~BB~BF<?xml version="1.0" encoding="utf-8" standalone=""?>~0D~0A');
    end;

    local procedure BuiltIso(): Text
    begin
        exit('<?xml version="1.0" encoding="iso-8859-1" standalone=""?>~0D~0A');
    end;

    local procedure Utf16() Result: Text
    var
        Declaration: Text;
        I: Integer;
    begin
        Declaration := '<?xml version="1.0" encoding="utf-16"?>';
        Result := '~FF~FE';
        for I := 1 to StrLen(Declaration) do
            Result += CopyStr(Declaration, I, 1) + '~00';
        exit(Result + '~0D~00~0A~00');
    end;

    local procedure WriteDoc(Step: Text; var Target: OutStream)
    var
        Doc: XmlDocument;
    begin
        case Step of
            'Dw':
                XmlDocument.ReadFrom('<?xml version="1.0" encoding="windows-1252"?><r/>', Doc);
            'D8':
                XmlDocument.ReadFrom('<?xml version="1.0" encoding="utf-8"?><r/>', Doc);
            'D16':
                XmlDocument.ReadFrom('<?xml version="1.0" encoding="utf-16"?><r/>', Doc);
            'Dn':
                XmlDocument.ReadFrom('<r/>', Doc);
            'X8', 'X1':
                begin
                    Doc := XmlDocument.Create();
                    if Step = 'X8' then
                        Doc.SetDeclaration(XmlDeclaration.Create('1.0', 'utf-8', ''))
                    else
                        Doc.SetDeclaration(XmlDeclaration.Create('1.0', 'iso-8859-1', ''));
                    Doc.Add(XmlElement.Create('r'));
                end;
            else
                Error('no step %1', Step);
        end;
        Doc.WriteTo(Target);
    end;

    // T, W: WriteText. B: Write(Integer). J: JsonObject. C: CopyStream. E, K: an XmlElement, an XmlComment. 64: FromBase64.
    // P, CSV, FIX: an XMLport as Xml, VariableText, FixedText. Q, QC: a query as Xml, Csv. R: a report as Xml. M: Media.ExportStream.
    // AT, TX, CD, PI: an XmlAttribute, XmlText, XmlCData, XmlProcessingInstruction. DO: a document with XmlWriteOptions.
    // D*, X*: an XmlDocument that was read, built.
    local procedure Write(Step: Text; var Target: OutStream)
    var
        Rec: Record "WDE Rec";
        Source: Codeunit "Temp Blob";
        Base64: Codeunit "Base64 Convert";
        SourceOut: OutStream;
        SourceIn: InStream;
        Element: XmlElement;
        Comment: XmlComment;
        Q: Query "WDE Query";
        J: JsonObject;
        Doc: XmlDocument;
        Options: XmlWriteOptions;
    begin
        Rec.DeleteAll();
        Rec.PK := 5;
        Rec.Txt := 'q';
        if Step in ['CSV', 'FIX'] then
            Rec.Txt := 'val';
        Rec.Insert();
        case Step of
            'T':
                Target.WriteText('12');
            'W':
                Target.WriteText('ABC');
            'B':
                Target.Write(1094861636);
            'J':
                begin
                    J.Add('k', 7);
                    J.WriteTo(Target);
                end;
            'C':
                begin
                    Source.CreateOutStream(SourceOut);
                    SourceOut.WriteText('ABCDEF');
                    Source.CreateInStream(SourceIn);
                    CopyStream(Target, SourceIn);
                end;
            'E':
                begin
                    Element := XmlElement.Create('r');
                    Element.WriteTo(Target);
                end;
            'K':
                begin
                    Comment := XmlComment.Create('c');
                    Comment.WriteTo(Target);
                end;
            '64':
                Base64.FromBase64('YWJj', Target);
            'P':
                Xmlport.Export(Xmlport::"WDE Port", Target);
            'CSV':
                Xmlport.Export(Xmlport::"WDE Csv Port", Target);
            'FIX':
                Xmlport.Export(Xmlport::"WDE Fixed Port", Target);
            'Q':
                Q.SaveAsXml(Target);
            'QC':
                Q.SaveAsCsv(Target);
            'R':
                Report.SaveAs(Report::"WDE Report", '', ReportFormat::Xml, Target);
            'M':
                begin
                    Source.CreateOutStream(SourceOut);
                    SourceOut.WriteText('MEDIA');
                    Source.CreateInStream(SourceIn);
                    Rec.Pic.ImportStream(SourceIn, 'm', 'text/plain');
                    Rec.Pic.ExportStream(Target);
                end;
            'AT':
                XmlAttribute.Create('a', 'u').WriteTo(Target);
            'TX':
                XmlText.Create('t').WriteTo(Target);
            'CD':
                XmlCData.Create('d').WriteTo(Target);
            'PI':
                XmlProcessingInstruction.Create('i', 'n').WriteTo(Target);
            'DO':
                begin
                    XmlDocument.ReadFrom('<?xml version="1.0" encoding="utf-8"?><r/>', Doc);
                    Options.PreserveWhitespace(true);
                    Doc.WriteTo(Options, Target);
                end;
            'nK', 'oK', 'nTX', 'nCD', 'nPI', 'nAT':
                WriteNode(Step, Target);
            else
                WriteDoc(Step, Target);
        end;
    end;

    local procedure FileCell(Steps: Text; Expected: Text)
    var
        F: File;
        OutS: OutStream;
        InS: InStream;
        Path: Text;
        Step: Text;
        Actual: Text;
    begin
        Path := TemporaryPath() + 'wde-matrix.bin';
        if File.Exists(Path) then
            File.Erase(Path);
        F.Create(Path);
        F.CreateOutStream(OutS);
        foreach Step in Steps.Split(',') do
            Write(Step, OutS);
        F.Close();
        F.Open(Path);
        F.CreateInStream(InS);
        Actual := Format(F.Len()) + ':' + Dump(InS);
        F.Close();
        File.Erase(Path);
        Same(Steps, Expected, Actual);
    end;

    // The bytes the writer Step leaves in an empty Blob, without a byte order mark.
    local procedure Alone(Step: Text) Result: Text
    var
        Own: Codeunit "Temp Blob";
        OwnOut: OutStream;
        InS: InStream;
    begin
        Own.CreateOutStream(OwnOut);
        Write(Step, OwnOut);
        Own.CreateInStream(InS);
        Result := Dump(InS);
        exit(Result.Replace('~FF~FE', '').Replace('~EF~BB~BF', ''));
    end;

    // Every byte: a printable character as it is, any other as ~XX.
    local procedure Dump(var InS: InStream) Result: Text
    var
        B: Byte;
        C: Char;
    begin
        while not InS.EOS() do begin
            InS.Read(B);
            C := B;
            if (B >= 32) and (B < 126) then
                Result += Format(C)
            else
                Result += '~' + CopyStr('0123456789ABCDEF', B div 16 + 1, 1) + CopyStr('0123456789ABCDEF', B mod 16 + 1, 1);
        end;
    end;

    // The length and the bytes, with the output of an XMLport, a query and a report as [P], [Q], [R]. No length with a report: its own
    // Xml is 52 bytes shorter here than in BC. O: a second OutStream. Expected ending in ... is a prefix.
    local procedure Cell(Steps: Text; Expected: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        InS: InStream;
        Step: Text;
        Actual: Text;
    begin
        TempBlob.CreateOutStream(OutS);
        foreach Step in Steps.Split(',') do
            if Step = 'O' then
                TempBlob.CreateOutStream(OutS)
            else
                Write(Step, OutS);
        TempBlob.CreateInStream(InS);
        Actual := Dump(InS);
        foreach Step in Steps.Split(',') do
            if Step in ['P', 'Q', 'R'] then
                Actual := Actual.Replace(Alone(Step), '[' + Step + ']');
        if not Steps.Contains('R') then
            Actual := Format(TempBlob.Length()) + ':' + Actual;
        Same(Steps, Expected, Actual);
    end;

    local procedure Stored(Length: Integer; Steps: Text; Expected: Text)
    var
        Rec: Record "WDE Rec";
    begin
        StoredIn(Rec, Length, Steps, Expected);
    end;

    local procedure StoredTemp(Length: Integer; Steps: Text; Expected: Text)
    var
        TempRec: Record "WDE Rec" temporary;
    begin
        StoredIn(TempRec, Length, Steps, Expected);
    end;

    // Data holds Length bytes; the record is read without CalcFields, written and modified.
    local procedure StoredIn(var Rec: Record "WDE Rec"; Length: Integer; Steps: Text; Expected: Text)
    var
        RecOut: OutStream;
        InS: InStream;
        Step: Text;
    begin
        Rec.DeleteAll();
        Rec.Init();
        Rec.PK := 1;
        Rec.Data.CreateOutStream(RecOut);
        RecOut.WriteText(PadStr('', Length, 'o'));
        Rec.Insert();
        Clear(Rec);
        Rec.Get(1);
        Rec.Data.CreateOutStream(RecOut);
        foreach Step in Steps.Split(',') do
            if Step = 'W' then
                RecOut.WriteText('ABC')
            else
                WriteDoc(Step, RecOut);
        Rec.Modify();
        Clear(Rec);
        Rec.Get(1);
        Rec.CalcFields(Data);
        Rec.Data.CreateInStream(InS);
        Same(Steps, Expected, Format(Rec.Data.Length()) + ':' + Dump(InS));
    end;

    local procedure Same(Steps: Text; Expected: Text; Actual: Text)
    begin
        if Expected.EndsWith('...') then
            if Actual.StartsWith(Expected.TrimEnd('.')) then
                exit;
        if Expected <> Actual then
            Error('%1: expected <<%2>>, was <<%3>>', Steps, Expected, CopyStr(Actual, 1, 200));
    end;
}
xmlport 79611 "WDE Csv Port"
{
    Direction = Export;
    Format = VariableText;
    schema
    {
        textelement(port)
        {
            tableelement(Rec; "WDE Rec")
            {
                fieldelement(Txt; Rec.Txt) { }
            }
        }
    }
}
xmlport 79612 "WDE Fixed Port"
{
    Direction = Export;
    Format = FixedText;
    schema
    {
        textelement(port)
        {
            tableelement(Rec; "WDE Rec")
            {
                fieldelement(Txt; Rec.Txt) { Width = 5; }
            }
        }
    }
}
report 79613 "WDE Report"
{
    UseRequestPage = false;
    dataset
    {
        dataitem(Line; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }
        }
    }
}
