// CopyStream into a Blob that holds '0123456789abcdef', next to the shapes corpus pull request 2683 measures.
table 50100 "NB CC Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
        field(3; Data2; Blob) { }
        field(4; Picture; Media) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure CopyIn(var Ins: InStream)
    var
        Out: OutStream;
    begin
        Data.CreateOutStream(Out);
        CopyStream(Out, Ins);
    end;
}

query 50100 "NB CC Rows"
{
    elements
    {
        dataitem(Row; "NB CC Row")
        {
            column(Id; Id) { }
        }
    }
}

report 50100 "NB CC Report"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }
        }
    }
}

xmlport 50100 "NB CC Export"
{
    Direction = Export;
    UseRequestPage = false;

    schema
    {
        textelement(Root)
        {
            textelement(Item) { trigger OnBeforePassVariable() begin Item := 'x'; end; }
        }
    }
}

dotnet
{
    assembly(mscorlib)
    {
        type(System.IO.MemoryStream; "NB CC MemoryStream") { }
    }
}

codeunit 50101 "NB CC Publisher"
{
    [IntegrationEvent(false, false)]
    procedure OnCopy(var Out: OutStream; var Ins: InStream)
    begin
    end;
}

codeunit 50102 "NB CC Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB CC Publisher", 'OnCopy', '', false, false)]
    local procedure CopyIt(var Out: OutStream; var Ins: InStream)
    begin
        CopyStream(Out, Ins);
    end;
}

codeunit 50100 "NB CC Tests"
{
    Subtype = Test;

    local procedure Fill(var Row: Record "NB CC Row"; Content: Text)
    var
        Out: OutStream;
    begin
        Clear(Row.Data);
        Row.Data.CreateOutStream(Out);
        Out.WriteText(Content);
    end;

    local procedure Prepare(var Target: Record "NB CC Row"; var Source: Record "NB CC Row"; var Out: OutStream; var Ins: InStream)
    begin
        Fill(Target, '0123456789abcdef');
        Fill(Source, 'XYZ');
        Source.Data.CreateInStream(Ins);
        Target.Data.CreateOutStream(Out);
    end;

    local procedure Expect(var Row: Record "NB CC Row"; Expected: Text)
    var
        Ins: InStream;
        Found: Text;
    begin
        Row.Data.CreateInStream(Ins);
        Ins.ReadText(Found);
        if Found <> Expected then
            Error('expected %1, found %2', Expected, Found);
    end;

    // Served: who calls.
    [Test]
    procedure Served_Codeunit()
    var
        Target, Source : Record "NB CC Row";
        Out: OutStream;
        Ins: InStream;
    begin
        Prepare(Target, Source, Out, Ins);
        CopyStream(Out, Ins);
        Expect(Target, 'XYZ');
    end;

    [Test]
    procedure Served_TableProcedure()
    var
        Target, Source : Record "NB CC Row";
        Out: OutStream;
        Ins: InStream;
    begin
        Prepare(Target, Source, Out, Ins);
        Target.CopyIn(Ins);
        Expect(Target, 'XYZ');
    end;

    [Test]
    procedure Served_Subscriber()
    var
        Target, Source : Record "NB CC Row";
        Publisher: Codeunit "NB CC Publisher";
        Out: OutStream;
        Ins: InStream;
    begin
        Prepare(Target, Source, Out, Ins);
        Publisher.OnCopy(Out, Ins);
        Expect(Target, 'XYZ');
    end;

    [TryFunction]
    local procedure TryCopy(var Out: OutStream; var Ins: InStream)
    begin
        CopyStream(Out, Ins);
    end;

    [Test]
    procedure Served_TryFunction()
    var
        Target, Source : Record "NB CC Row";
        Out: OutStream;
        Ins: InStream;
    begin
        Prepare(Target, Source, Out, Ins);
        if TryCopy(Out, Ins) then;
        Expect(Target, 'XYZ');
    end;

    [Test]
    procedure Served_OtherFieldOfTheRow()
    var
        Target: Record "NB CC Row";
        Out: OutStream;
        Ins: InStream;
    begin
        Fill(Target, '0123456789abcdef');
        Target.Data2.CreateOutStream(Out);
        Out.WriteText('XYZ');
        Target.Data2.CreateInStream(Ins);
        Target.Data.CreateOutStream(Out);
        CopyStream(Out, Ins);
        Expect(Target, 'XYZ');
    end;

    [Test]
    procedure Served_SecondCopyAfterNewContent()
    var
        Target, Source : Record "NB CC Row";
        Out: OutStream;
        Ins: InStream;
    begin
        Prepare(Target, Source, Out, Ins);
        CopyStream(Out, Ins);
        Out.WriteText('0123456789');
        Source.Data.CreateInStream(Ins);
        Target.Data.CreateOutStream(Out);
        CopyStream(Out, Ins);
        Expect(Target, 'XYZ');
    end;

    [Test]
    procedure Served_TempRowStored()
    var
        Target: Record "NB CC Row" temporary;
        Source: Record "NB CC Row";
        Out: OutStream;
        Ins: InStream;
    begin
        Target.Id := 1;
        Target.Insert();
        Prepare(Target, Source, Out, Ins);
        CopyStream(Out, Ins);
        Target.Modify();
        Target.Get(1);
        Target.CalcFields(Data);
        Expect(Target, 'XYZ');
    end;

    // Kept: writes that are no whole copy.
    [Test]
    procedure Kept_Count()
    var
        Target, Source : Record "NB CC Row";
        Out: OutStream;
        Ins: InStream;
    begin
        Prepare(Target, Source, Out, Ins);
        CopyStream(Out, Ins, 3);
        Expect(Target, 'XYZ3456789abcdef');
    end;

    [Test]
    procedure Kept_WriteText()
    var
        Target, Source : Record "NB CC Row";
        Out: OutStream;
        Ins: InStream;
    begin
        Prepare(Target, Source, Out, Ins);
        Out.WriteText('XYZ');
        Expect(Target, 'XYZ3456789abcdef');
    end;

    [Test]
    procedure Kept_JsonWriteTo()
    var
        Target, Source : Record "NB CC Row";
        Out: OutStream;
        Ins: InStream;
        Json: JsonArray;
    begin
        Prepare(Target, Source, Out, Ins);
        Json.WriteTo(Out);
        Expect(Target, '[]23456789abcdef');
    end;

    // Kept: more than one OutStream of the Blob (one position per Blob on main; BC keeps one per stream).
    [Test]
    procedure Kept_CopyThroughOlderOutStream()
    var
        Target, Source : Record "NB CC Row";
        Out, Newer : OutStream;
        Ins: InStream;
    begin
        Prepare(Target, Source, Out, Ins);
        Target.Data.CreateOutStream(Newer);
        CopyStream(Out, Ins);
        Expect(Target, 'XYZ3456789abcdef');
    end;

    [Test]
    procedure Kept_OlderOutStreamWroteBefore()
    var
        Target, Source : Record "NB CC Row";
        Out, Newer : OutStream;
        Ins: InStream;
    begin
        Prepare(Target, Source, Out, Ins);
        Target.Data.CreateOutStream(Newer);
        Out.WriteText('12');
        CopyStream(Newer, Ins);
        Expect(Target, '12XYZ56789abcdef');
    end;

    // Kept: an OutStream that is a copy: assigned or passed by value. No probe measures them.
    [Test]
    procedure Kept_OutStreamAssigned()
    var
        Target, Source : Record "NB CC Row";
        Out, Same : OutStream;
        Ins: InStream;
    begin
        Prepare(Target, Source, Out, Ins);
        Same := Out;
        CopyStream(Same, Ins);
        Expect(Target, 'XYZ3456789abcdef');
    end;

    local procedure CopyByValue(Out: OutStream; var Ins: InStream)
    begin
        CopyStream(Out, Ins);
    end;

    [Test]
    procedure Kept_OutStreamByValue()
    var
        Target, Source : Record "NB CC Row";
        Out: OutStream;
        Ins: InStream;
    begin
        Prepare(Target, Source, Out, Ins);
        CopyByValue(Out, Ins);
        Expect(Target, 'XYZ3456789abcdef');
    end;

    // Kept: the source reads the Blob the copy writes.
    [Test]
    procedure Kept_SameBlob()
    var
        Target, Source : Record "NB CC Row";
        Out: OutStream;
        Ins: InStream;
    begin
        Prepare(Target, Source, Out, Ins);
        Target.Data.CreateInStream(Ins);
        CopyStream(Out, Ins);
        Expect(Target, '0123456789abcdef0123456789abcdef');
    end;

    // Kept: a File as the target.
    [Test]
    procedure Kept_FileTarget()
    var
        Target, Source : Record "NB CC Row";
        F: File;
        Out: OutStream;
        Ins: InStream;
        Name: Text;
    begin
        Prepare(Target, Source, Out, Ins);
        Name := TemporaryPath() + 'nbcc.txt';
        F.Create(Name);
        F.CreateOutStream(Out);
        Out.WriteText('0123456789abcdef');
        F.Seek(0);
        F.CreateOutStream(Out);
        CopyStream(Out, Ins);
        if F.Len() <> 16 then
            Error('found %1', F.Len());
        F.Close();
    end;

    // Kept: the Blob got other content since the OutStream was opened.
    [Test]
    procedure Kept_OutStreamOfReplacedContent()
    var
        Target, Source, Other : Record "NB CC Row";
        Out, Newer : OutStream;
        Ins: InStream;
    begin
        Prepare(Target, Source, Out, Ins);
        Fill(Other, 'ABCDEFGHIJKLMNOP');
        Target.Data := Other.Data;
        Target.Data.CreateOutStream(Newer);
        CopyStream(Out, Ins);
        Expect(Target, 'XYZDEFGHIJKLMNOP');
    end;

    [Test]
    procedure Kept_ReplacedContentOutStreamWroteBefore()
    var
        Target, Source, Other : Record "NB CC Row";
        Out, Newer : OutStream;
        Ins: InStream;
    begin
        Prepare(Target, Source, Out, Ins);
        Fill(Other, 'ABCDEFGHIJKLMNOP');
        Target.Data := Other.Data;
        Target.Data.CreateOutStream(Newer);
        Out.WriteText('12');
        CopyStream(Newer, Ins);
        Expect(Target, '12XYZFGHIJKLMNOP');
    end;

    [Test]
    procedure Kept_CalcFieldsAfterOutStream_Stored()
    var
        Target, Source : Record "NB CC Row";
        Out: OutStream;
        Ins: InStream;
    begin
        Target.Id := 1;
        Fill(Target, '0123456789abcdef');
        Target.Insert();
        Target.Get(1);
        Target.CalcFields(Data);
        Fill(Source, 'XYZ');
        Source.Data.CreateInStream(Ins);
        Target.Data.CreateOutStream(Out);
        Target.CalcFields(Data);
        CopyStream(Out, Ins);
        Expect(Target, 'XYZ3456789abcdef');
    end;

    [Test]
    procedure Kept_CalcFieldsAfterOutStream_Temporary()
    var
        Target: Record "NB CC Row" temporary;
        Source: Record "NB CC Row";
        Out: OutStream;
        Ins: InStream;
    begin
        Target.Id := 1;
        Fill(Target, '0123456789abcdef');
        Target.Insert();
        Target.Modify();
        Target.Get(1);
        Target.CalcFields(Data);
        Fill(Source, 'XYZ');
        Source.Data.CreateInStream(Ins);
        Target.Data.CreateOutStream(Out);
        Target.CalcFields(Data);
        CopyStream(Out, Ins);
        Expect(Target, 'XYZ3456789abcdef');
    end;

    // Kept: another writer than an AL stream method used an older OutStream.
    [Test]
    procedure Kept_QueryWroteThroughOlderOutStream()
    var
        Target, Source : Record "NB CC Row";
        Rows: Query "NB CC Rows";
        Out, Newer : OutStream;
        Ins, Read : InStream;
        Found: Text;
    begin
        Source.DeleteAll();
        Source.Id := 7;
        Source.Insert();
        Prepare(Target, Source, Out, Ins);
        Target.Data.CreateOutStream(Newer);
        Rows.SaveAsCsv(Out);
        CopyStream(Newer, Ins);
        Newer.WriteText('!');
        Target.Data.CreateInStream(Read);
        Read.Read(Found);
        if not Found.EndsWith('!bcdef') then
            Error('found %1', Found);
    end;

    local procedure PrepareLong(var Target: Record "NB CC Row"; var Source: Record "NB CC Row"; var Older: OutStream; var Newer: OutStream; var Ins: InStream)
    begin
        Prepare(Target, Source, Older, Ins);
        Older.WriteText(PadStr('', 5000, '#'));
        Target.Data.CreateOutStream(Older);
        Target.Data.CreateOutStream(Newer);
    end;

    local procedure ExpectRestKept(var Target: Record "NB CC Row")
    begin
        if Target.Data.Length() <> 5000 then
            Error('found %1 bytes', Target.Data.Length());
    end;

    [Test]
    procedure Kept_XmlPortWroteThroughOlderOutStream()
    var
        Target, Source : Record "NB CC Row";
        Out, Newer : OutStream;
        Ins: InStream;
        Export: XmlPort "NB CC Export";
    begin
        PrepareLong(Target, Source, Out, Newer, Ins);
        Export.SetDestination(Out);
        Export.Export();
        CopyStream(Newer, Ins);
        ExpectRestKept(Target);
    end;

    [Test]
    procedure Kept_MediaWroteThroughOlderOutStream()
    var
        Target, Source : Record "NB CC Row";
        Out, Newer : OutStream;
        Ins: InStream;
        MediaSource: InStream;
        MediaOut: OutStream;
    begin
        PrepareLong(Target, Source, Out, Newer, Ins);
        Source.Data2.CreateOutStream(MediaOut);
        MediaOut.WriteText('a text');
        Source.Data2.CreateInStream(MediaSource);
        Source.Picture.ImportStream(MediaSource, 'a.txt', 'text/plain');
        Source.Picture.ExportStream(Out);
        CopyStream(Newer, Ins);
        ExpectRestKept(Target);
    end;

    [Test]
    procedure Kept_ReportWroteThroughOlderOutStream()
    var
        Target, Source : Record "NB CC Row";
        Out, Newer : OutStream;
        Ins: InStream;
    begin
        PrepareLong(Target, Source, Out, Newer, Ins);
        Report.SaveAs(Report::"NB CC Report", '', ReportFormat::Xml, Out);
        CopyStream(Newer, Ins);
        ExpectRestKept(Target);
    end;

    [Test]
    procedure Kept_DotNetWroteThroughOlderOutStream()
    var
        Target, Source : Record "NB CC Row";
        Out, Newer : OutStream;
        Ins: InStream;
        Memory: DotNet "NB CC MemoryStream";
        MemoryIns: InStream;
    begin
        PrepareLong(Target, Source, Out, Newer, Ins);
        Memory := Memory.MemoryStream();
        Source.Data.CreateInStream(MemoryIns);
        CopyStream(Memory, MemoryIns);
        Memory.Position := 0;
        CopyStream(Out, Memory);
        CopyStream(Newer, Ins);
        ExpectRestKept(Target);
    end;

    // Kept: `Blob.Import` gave the Blob its content after the OutStream was opened.
    local procedure ImportLonger(var Target: Record "NB CC Row")
    var
        F: File;
        Name: Text;
    begin
        Name := TemporaryPath() + 'nbccimport.txt';
        F.TextMode(true);
        F.Create(Name);
        F.Write('ABCDEFGHIJKLMNOP');
        F.Close();
        Target.Data.Import(Name);
    end;

    [Test]
    procedure Kept_ImportAfterOutStream()
    var
        Target, Source : Record "NB CC Row";
        Out: OutStream;
        Ins: InStream;
    begin
        Prepare(Target, Source, Out, Ins);
        ImportLonger(Target);
        CopyStream(Out, Ins);
        Expect(Target, 'XYZDEFGHIJKLMNOP');
    end;

    [Test]
    procedure Kept_ImportBetweenWriteTextAndCopy()
    var
        Target, Source : Record "NB CC Row";
        Out: OutStream;
        Ins: InStream;
    begin
        Prepare(Target, Source, Out, Ins);
        Out.WriteText('12');
        ImportLonger(Target);
        CopyStream(Out, Ins);
        Expect(Target, 'XYZDEFGHIJKLMNOP');
    end;

    // Refused as on main: a normal record that got the unloaded Blob of a temporary one.
    [Test]
    procedure Kept_NormalRecordFromUnloadedTemporary()
    var
        Temp: Record "NB CC Row" temporary;
        Target, Source : Record "NB CC Row";
        Out: OutStream;
        Ins: InStream;
    begin
        Temp.Id := 1;
        Fill(Temp, '0123456789abcdef');
        Temp.Insert();
        Temp.Modify();
        Temp.Get(1);
        Target.Copy(Temp);
        Fill(Source, 'XYZ');
        Source.Data.CreateInStream(Ins);
        Target.Data.CreateOutStream(Out);
        CopyStream(Out, Ins);
        Expect(Target, 'XYZ');
    end;

    // Refused: what a stream made before reads beyond the new end is freed memory in BC. Last, as every
    // test after a refused one is flagged.
    [Test]
    procedure Refused_ReadBeyondTheNewEnd()
    var
        Target, Source : Record "NB CC Row";
        Out: OutStream;
        Ins, Before : InStream;
        Part: Text;
    begin
        Prepare(Target, Source, Out, Ins);
        Target.Data.CreateInStream(Before);
        Before.ReadText(Part, 5);
        CopyStream(Out, Ins);
        Before.ReadText(Part);
        if Part <> '56789abcdef' then
            Error('found %1', Part);
    end;
}
