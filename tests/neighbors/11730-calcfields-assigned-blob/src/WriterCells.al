// The cells of the second corpus probe for al-runner issue 11730 (corpus PR 2900, codeunit "NCB Writer Tests", tests CalcFields_*):
// what CalcFields leaves in a Blob field, by what wrote the value and by where the record came from. Every expected value is what
// BC 28.5 gave. '-' is a Blob without a value, 'written' is what the writer wrote.
table 50120 "NCB Writer Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; "Description"; Text[100]) { }
        field(3; "Data"; Blob) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

codeunit 50124 "NCB Writer Failing Run"
{
    TableNo = "NCB Writer Row";

    trigger OnRun()
    begin
        Error('fails');
    end;
}

page 50125 "NCB Writer Page"
{
    PageType = Card;
    SourceTable = "NCB Writer Row";
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(CodeField; Rec."Code") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        if StepsInTrigger <> '' then
            DoSteps(StepsInTrigger);
        StepsInTrigger := '';
    end;

    var
        StepsInTrigger: Text;

    procedure SetStepsInTrigger(Steps: Text)
    begin
        StepsInTrigger := Steps;
    end;

    // 'read' gets the row again, 'load' runs CalcFields, 'write' writes 'new' without saving it.
    procedure DoSteps(Steps: Text)
    var
        OS: OutStream;
        Step: Text;
    begin
        foreach Step in Steps.Split(' ') do
            case Step of
                'read':
                    Rec.Get(Rec."Code");
                'load':
                    Rec.CalcFields(Data);
                'write':
                    begin
                        Rec.Data.CreateOutStream(OS);
                        OS.WriteText('new');
                    end;
            end;
    end;
}

page 50126 "NCB Writer Temporary Page"
{
    PageType = Card;
    SourceTable = "NCB Writer Row";
    SourceTableTemporary = true;
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(CodeField; Rec."Code") { ApplicationArea = All; }
        }
    }

    procedure Fill(Steps: Text)
    var
        OS: OutStream;
    begin
        Rec."Code" := 'A';
        Rec.Data.CreateOutStream(OS);
        OS.WriteText('new');
        Rec.Insert();
        if Steps = 'load' then begin
            Rec.Get('A');
            Rec.CalcFields(Data);
        end;
    end;
}

report 50127 "NCB Writer Report"
{
    ApplicationArea = All;
    UsageCategory = None;
    ProcessingOnly = false;

    dataset
    {
        dataitem(Line; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(LineNumber; Number) { }
        }
    }
}

xmlport 50128 "NCB Writer XmlPort"
{
    Direction = Export;
    Format = Xml;

    schema
    {
        textelement(Root)
        {
            textelement(Value)
            {
                trigger OnBeforePassVariable()
                begin
                    Value := 'new';
                end;
            }
        }
    }
}

query 50129 "NCB Writer Query"
{
    QueryType = Normal;

    elements
    {
        dataitem(Row; "NCB Writer Row")
        {
            column(RowCode; "Code") { }
        }
    }
}

codeunit 50123 "NCB Writer Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Seen: List of [Text];
        Expected: List of [Text];

    [Test]
    procedure WrittenBy_WriteText()
    // Content written by OutStream.WriteText.
    begin
        Initialize();
        StoredWriterCells('writetext');
        Expect('none=-');
        Expect('inserted=written');
        Expect('get=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_WriteText_Temporary()
    // Content written by OutStream.WriteText.
    begin
        Initialize();
        TemporaryWriterCells('writetext');
        Expect('none=-');
        Expect('inserted=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_Write()
    // Content written by OutStream.Write(Text).
    begin
        Initialize();
        StoredWriterCells('write');
        Expect('none=-');
        Expect('inserted=written');
        Expect('get=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_Write_Temporary()
    // Content written by OutStream.Write(Text).
    begin
        Initialize();
        TemporaryWriterCells('write');
        Expect('none=-');
        Expect('inserted=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_BigTextWrite()
    // Content written by BigText.Write.
    begin
        Initialize();
        StoredWriterCells('bigtext');
        Expect('none=-');
        Expect('inserted=written');
        Expect('get=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_BigTextWrite_Temporary()
    // Content written by BigText.Write.
    begin
        Initialize();
        TemporaryWriterCells('bigtext');
        Expect('none=-');
        Expect('inserted=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_CopyStream()
    // Content written by CopyStream.
    begin
        Initialize();
        StoredWriterCells('copystream');
        Expect('none=-');
        Expect('inserted=written');
        Expect('get=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_CopyStream_Temporary()
    // Content written by CopyStream.
    begin
        Initialize();
        TemporaryWriterCells('copystream');
        Expect('none=-');
        Expect('inserted=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_XmlAttributeWriteTo()
    // Content written by XmlAttribute.WriteTo.
    begin
        Initialize();
        StoredWriterCells('xmlattribute');
        Expect('none=-');
        Expect('inserted=written');
        Expect('get=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_XmlAttributeWriteTo_Temporary()
    // Content written by XmlAttribute.WriteTo.
    begin
        Initialize();
        TemporaryWriterCells('xmlattribute');
        Expect('none=-');
        Expect('inserted=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_XmlElementWriteTo()
    // Content written by XmlElement.WriteTo.
    begin
        Initialize();
        StoredWriterCells('xmlelement');
        Expect('none=-');
        Expect('inserted=written');
        Expect('get=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_XmlElementWriteTo_Temporary()
    // Content written by XmlElement.WriteTo.
    begin
        Initialize();
        TemporaryWriterCells('xmlelement');
        Expect('none=-');
        Expect('inserted=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_XmlDocumentWriteTo()
    // Content written by XmlDocument.WriteTo.
    begin
        Initialize();
        StoredWriterCells('xmldocument');
        Expect('none=-');
        Expect('inserted=written');
        Expect('get=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_XmlDocumentWriteTo_Temporary()
    // Content written by XmlDocument.WriteTo.
    begin
        Initialize();
        TemporaryWriterCells('xmldocument');
        Expect('none=-');
        Expect('inserted=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_JsonObjectWriteTo()
    // Content written by JsonObject.WriteTo.
    begin
        Initialize();
        StoredWriterCells('json');
        Expect('none=-');
        Expect('inserted=written');
        Expect('get=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_JsonObjectWriteTo_Temporary()
    // Content written by JsonObject.WriteTo.
    begin
        Initialize();
        TemporaryWriterCells('json');
        Expect('none=-');
        Expect('inserted=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_GZip()
    // Content written by the gzip stream of codeunit "Data Compression".
    begin
        Initialize();
        StoredWriterCells('gzip');
        Expect('none=-');
        Expect('inserted=written');
        Expect('get=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_GZip_Temporary()
    // Content written by the gzip stream of codeunit "Data Compression".
    begin
        Initialize();
        TemporaryWriterCells('gzip');
        Expect('none=-');
        Expect('inserted=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_ZipArchive()
    // Content written by a zip archive of codeunit "Data Compression".
    begin
        Initialize();
        StoredWriterCells('zip');
        Expect('none=-');
        Expect('inserted=written');
        Expect('get=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_ZipArchive_Temporary()
    // Content written by a zip archive of codeunit "Data Compression".
    begin
        Initialize();
        TemporaryWriterCells('zip');
        Expect('none=-');
        Expect('inserted=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_Base64()
    // Content written by codeunit "Base64 Convert", which writes to an OutStream.
    begin
        Initialize();
        StoredWriterCells('base64');
        Expect('none=-');
        Expect('inserted=written');
        Expect('get=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_Base64_Temporary()
    // Content written by codeunit "Base64 Convert", which writes to an OutStream.
    begin
        Initialize();
        TemporaryWriterCells('base64');
        Expect('none=-');
        Expect('inserted=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_ReportSaveAsXml()
    // Content written by Report.SaveAs as XML.
    begin
        Initialize();
        StoredWriterCells('report');
        Expect('none=-');
        Expect('inserted=written');
        Expect('get=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_ReportSaveAsXml_Temporary()
    // Content written by Report.SaveAs as XML.
    begin
        Initialize();
        TemporaryWriterCells('report');
        Expect('none=-');
        Expect('inserted=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_XmlPortExport()
    // Content written by XmlPort.Export.
    begin
        Initialize();
        StoredWriterCells('xmlport');
        Expect('none=-');
        Expect('inserted=written');
        Expect('get=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_XmlPortExport_Temporary()
    // Content written by XmlPort.Export.
    begin
        Initialize();
        TemporaryWriterCells('xmlport');
        Expect('none=-');
        Expect('inserted=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_QuerySaveAsXml()
    // Content written by Query.SaveAsXml.
    begin
        Initialize();
        StoredWriterCells('query');
        Expect('none=-');
        Expect('inserted=written');
        Expect('get=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WrittenBy_QuerySaveAsXml_Temporary()
    // Content written by Query.SaveAsXml.
    begin
        Initialize();
        TemporaryWriterCells('query');
        Expect('none=-');
        Expect('inserted=written');
        Expect('filled=old');
        Check();
    end;

    [Test]
    procedure WriteAfterSplit_NoStep_Temporary()
    // Between the assignment and the write: nothing.
    begin
        Initialize();
        SplitCells('');
        Expect('0 writes=new');
        Expect('0 writes, CalcFields again=new');
        Expect('0 writes, Get=new');
        Expect('1 writes=late');
        Expect('1 writes, CalcFields again=late');
        Expect('1 writes, Get=late');
        Expect('2 writes=later');
        Expect('2 writes, CalcFields again=later');
        Expect('2 writes, Get=later');
        Expect('1 writes, Modify=late');
        Expect('Get without CalcFields before=new');
        Check();
    end;

    [Test]
    procedure WriteAfterSplit_KeyChanged_Temporary()
    // Between the assignment and the write: another key value by := and back.
    begin
        Initialize();
        SplitCells('key');
        Expect('0 writes=new');
        Expect('0 writes, CalcFields again=new');
        Expect('0 writes, Get=new');
        Expect('1 writes=new');
        Expect('1 writes, CalcFields again=new');
        Expect('1 writes, Get=new');
        Expect('2 writes=new');
        Expect('2 writes, CalcFields again=new');
        Expect('2 writes, Get=new');
        Expect('1 writes, Modify=late');
        Expect('Get without CalcFields before=new');
        Check();
    end;

    [Test]
    procedure WriteAfterSplit_KeyValidated_Temporary()
    // Between the assignment and the write: another key value by Validate and back.
    begin
        Initialize();
        SplitCells('validate');
        Expect('0 writes=new');
        Expect('0 writes, CalcFields again=new');
        Expect('0 writes, Get=new');
        Expect('1 writes=new');
        Expect('1 writes, CalcFields again=new');
        Expect('1 writes, Get=new');
        Expect('2 writes=new');
        Expect('2 writes, CalcFields again=new');
        Expect('2 writes, Get=new');
        Expect('1 writes, Modify=late');
        Expect('Get without CalcFields before=new');
        Check();
    end;

    [Test]
    procedure WriteAfterSplit_KeyEvaluated_Temporary()
    // Between the assignment and the write: another key value by Evaluate and back.
    begin
        Initialize();
        SplitCells('evaluate');
        Expect('0 writes=new');
        Expect('0 writes, CalcFields again=new');
        Expect('0 writes, Get=new');
        Expect('1 writes=new');
        Expect('1 writes, CalcFields again=new');
        Expect('1 writes, Get=new');
        Expect('2 writes=new');
        Expect('2 writes, CalcFields again=new');
        Expect('2 writes, Get=new');
        Expect('1 writes, Modify=late');
        Expect('Get without CalcFields before=new');
        Check();
    end;

    [Test]
    procedure WriteAfterSplit_PositionSet_Temporary()
    // Between the assignment and the write: SetPosition to another key and back.
    begin
        Initialize();
        SplitCells('position');
        Expect('0 writes=new');
        Expect('0 writes, CalcFields again=new');
        Expect('0 writes, Get=new');
        Expect('1 writes=new');
        Expect('1 writes, CalcFields again=new');
        Expect('1 writes, Get=new');
        Expect('2 writes=new');
        Expect('2 writes, CalcFields again=new');
        Expect('2 writes, Get=new');
        Expect('1 writes, Modify=late');
        Expect('Get without CalcFields before=new');
        Check();
    end;

    [Test]
    procedure WriteAfterSplit_FailedInsert_Temporary()
    // Between the assignment and the write: a second Insert that fails.
    begin
        Initialize();
        SplitCells('failed insert');
        Expect('0 writes=new');
        Expect('0 writes, CalcFields again=new');
        Expect('0 writes, Get=new');
        Expect('1 writes=new');
        Expect('1 writes, CalcFields again=new');
        Expect('1 writes, Get=new');
        Expect('2 writes=new');
        Expect('2 writes, CalcFields again=new');
        Expect('2 writes, Get=new');
        Expect('1 writes, Modify=late');
        Expect('Get without CalcFields before=new');
        Check();
    end;

    [Test]
    procedure WriteAfterSplit_FailedRun_Temporary()
    // Between the assignment and the write: a Codeunit.Run with the record that fails.
    begin
        Initialize();
        SplitCells('failed run');
        Expect('0 writes=new');
        Expect('0 writes, CalcFields again=new');
        Expect('0 writes, Get=new');
        Expect('1 writes=new');
        Expect('1 writes, CalcFields again=new');
        Expect('1 writes, Get=new');
        Expect('2 writes=new');
        Expect('2 writes, CalcFields again=new');
        Expect('2 writes, Get=new');
        Expect('1 writes, Modify=late');
        Expect('Get without CalcFields before=new');
        Check();
    end;

    [Test]
    procedure WriteAfterSplit_FailedRename_Temporary()
    // Between the assignment and the write: a Rename to a taken key that fails.
    begin
        Initialize();
        SplitCells('failed rename');
        Expect('0 writes=new');
        Expect('0 writes, CalcFields again=new');
        Expect('0 writes, Get=new');
        Expect('1 writes=new');
        Expect('1 writes, CalcFields again=new');
        Expect('1 writes, Get=new');
        Expect('2 writes=new');
        Expect('2 writes, CalcFields again=new');
        Expect('2 writes, Get=new');
        Expect('1 writes, Modify=late');
        Expect('Get without CalcFields before=new');
        Check();
    end;

    [Test]
    procedure WriteAfterSplit_RecordRefRoundTrip_Temporary()
    // Between the assignment and the write: RecordRef.GetTable and SetTable.
    begin
        Initialize();
        SplitCells('recordref');
        Expect('0 writes=new');
        Expect('0 writes, CalcFields again=new');
        Expect('0 writes, Get=new');
        Expect('1 writes=new');
        Expect('1 writes, CalcFields again=new');
        Expect('1 writes, Get=new');
        Expect('2 writes=new');
        Expect('2 writes, CalcFields again=new');
        Expect('2 writes, Get=new');
        Expect('1 writes, Modify=late');
        Expect('Get without CalcFields before=new');
        Check();
    end;

    [Test]
    procedure WriteAfterSplit_OtherKeyValidatedByFieldRef_Temporary()
    // Between the assignment and the write: another key value by a FieldRef and back, then SetTable.
    begin
        Initialize();
        SplitCells('fieldref');
        Expect('0 writes=new');
        Expect('0 writes, CalcFields again=new');
        Expect('0 writes, Get=new');
        Expect('1 writes=new');
        Expect('1 writes, CalcFields again=new');
        Expect('1 writes, Get=new');
        Expect('2 writes=new');
        Expect('2 writes, CalcFields again=new');
        Expect('2 writes, Get=new');
        Expect('1 writes, Modify=late');
        Expect('Get without CalcFields before=new');
        Check();
    end;

    [Test]
    procedure StreamAcrossSplit_NoStep_Temporary()
    // Streams opened before and after the step: nothing.
    begin
        Initialize();
        StreamSplitCells('');
        Expect('OutStream opened before, value=late');
        Expect('OutStream opened before, CalcFields=late');
        Expect('OutStream opened before, write after CalcFields=late');
        Expect('OutStream opened before, Get=lateZZ');
        Expect('InStream opened before=late');
        Expect('OutStream opened after, write after CalcFields=late');
        Expect('OutStream opened after, CalcFields again=lateZZ');
        Expect('InStream opened after=late');
        Check();
    end;

    [Test]
    procedure StreamAcrossSplit_KeyChanged_Temporary()
    // Streams opened before and after the step: another key value by := and back.
    begin
        Initialize();
        StreamSplitCells('key');
        Expect('OutStream opened before, value=');
        Expect('OutStream opened before, CalcFields=late');
        Expect('OutStream opened before, write after CalcFields=late');
        Expect('OutStream opened before, Get=lateZZ');
        Expect('InStream opened before=new');
        Expect('OutStream opened after, write after CalcFields=neweZZ');
        Expect('OutStream opened after, CalcFields again=new');
        Expect('InStream opened after=new');
        Check();
    end;

    [Test]
    procedure StreamAcrossSplit_KeyValidated_Temporary()
    // Streams opened before and after the step: another key value by Validate and back.
    begin
        Initialize();
        StreamSplitCells('validate');
        Expect('OutStream opened before, value=');
        Expect('OutStream opened before, CalcFields=late');
        Expect('OutStream opened before, write after CalcFields=late');
        Expect('OutStream opened before, Get=lateZZ');
        Expect('InStream opened before=new');
        Expect('OutStream opened after, write after CalcFields=neweZZ');
        Expect('OutStream opened after, CalcFields again=new');
        Expect('InStream opened after=new');
        Check();
    end;

    [Test]
    procedure StreamAcrossSplit_KeyEvaluated_Temporary()
    // Streams opened before and after the step: another key value by Evaluate and back.
    begin
        Initialize();
        StreamSplitCells('evaluate');
        Expect('OutStream opened before, value=');
        Expect('OutStream opened before, CalcFields=late');
        Expect('OutStream opened before, write after CalcFields=late');
        Expect('OutStream opened before, Get=lateZZ');
        Expect('InStream opened before=new');
        Expect('OutStream opened after, write after CalcFields=neweZZ');
        Expect('OutStream opened after, CalcFields again=new');
        Expect('InStream opened after=new');
        Check();
    end;

    [Test]
    procedure StreamAcrossSplit_PositionSet_Temporary()
    // Streams opened before and after the step: SetPosition to another key and back.
    begin
        Initialize();
        StreamSplitCells('position');
        Expect('OutStream opened before, value=');
        Expect('OutStream opened before, CalcFields=late');
        Expect('OutStream opened before, write after CalcFields=late');
        Expect('OutStream opened before, Get=lateZZ');
        Expect('InStream opened before=new');
        Expect('OutStream opened after, write after CalcFields=neweZZ');
        Expect('OutStream opened after, CalcFields again=new');
        Expect('InStream opened after=new');
        Check();
    end;

    [Test]
    procedure StreamAcrossSplit_FailedInsert_Temporary()
    // Streams opened before and after the step: a second Insert that fails.
    begin
        Initialize();
        StreamSplitCells('failed insert');
        Expect('OutStream opened before, value=');
        Expect('OutStream opened before, CalcFields=late');
        Expect('OutStream opened before, write after CalcFields=late');
        Expect('OutStream opened before, Get=lateZZ');
        Expect('InStream opened before=new');
        Expect('OutStream opened after, write after CalcFields=neweZZ');
        Expect('OutStream opened after, CalcFields again=new');
        Expect('InStream opened after=new');
        Check();
    end;

    [Test]
    procedure StreamAcrossSplit_FailedRun_Temporary()
    // Streams opened before and after the step: a Codeunit.Run with the record that fails.
    begin
        Initialize();
        StreamSplitCells('failed run');
        Expect('OutStream opened before, value=new');
        Expect('OutStream opened before, CalcFields=late');
        Expect('OutStream opened before, write after CalcFields=late');
        Expect('OutStream opened before, Get=lateZZ');
        Expect('InStream opened before=new');
        Expect('OutStream opened after, write after CalcFields=neweZZ');
        Expect('OutStream opened after, CalcFields again=new');
        Expect('InStream opened after=new');
        Check();
    end;

    [Test]
    procedure StreamAcrossSplit_RecordRefRoundTrip_Temporary()
    // Streams opened before and after the step: RecordRef.GetTable and SetTable.
    begin
        Initialize();
        StreamSplitCells('recordref');
        Expect('OutStream opened before, value=new');
        Expect('OutStream opened before, CalcFields=late');
        Expect('OutStream opened before, write after CalcFields=late');
        Expect('OutStream opened before, Get=lateZZ');
        Expect('InStream opened before=new');
        Expect('OutStream opened after, write after CalcFields=neweZZ');
        Expect('OutStream opened after, CalcFields again=new');
        Expect('InStream opened after=new');
        Check();
    end;

    [Test]
    procedure StreamAcrossSplit_OtherKeyValidatedByFieldRef_Temporary()
    // Streams opened before and after the step: another key value by a FieldRef and back, then SetTable.
    begin
        Initialize();
        StreamSplitCells('fieldref');
        Expect('OutStream opened before, value=new');
        Expect('OutStream opened before, CalcFields=late');
        Expect('OutStream opened before, write after CalcFields=late');
        Expect('OutStream opened before, Get=lateZZ');
        Expect('InStream opened before=new');
        Expect('OutStream opened after, write after CalcFields=neweZZ');
        Expect('OutStream opened after, CalcFields again=new');
        Expect('InStream opened after=new');
        Check();
    end;

    [Test]
    procedure NoRow_ValueAlsoIn_RecordRef()
    // Another holder of the unsaved value: RecordRef.GetTable of the record. CalcFields of one, then both.
    begin
        Initialize();
        OtherHolderCells('recordref');
        Expect('CalcFields of the first, first=-');
        Expect('CalcFields of the first, second=new');
        Expect('CalcFields of the second, first=new');
        Expect('CalcFields of the second, second=-');
        Check();
    end;

    [Test]
    procedure NoRow_ValueAlsoIn_Assigned()
    // Another holder of the unsaved value: another record by :=. CalcFields of one, then both.
    begin
        Initialize();
        OtherHolderCells('assign');
        Expect('CalcFields of the first, first=-');
        Expect('CalcFields of the first, second=new');
        Expect('CalcFields of the second, first=new');
        Expect('CalcFields of the second, second=-');
        Check();
    end;

    [Test]
    procedure NoRow_ValueAlsoIn_Copied()
    // Another holder of the unsaved value: another record by Copy. CalcFields of one, then both.
    begin
        Initialize();
        OtherHolderCells('copy');
        Expect('CalcFields of the first, first=-');
        Expect('CalcFields of the first, second=new');
        Expect('CalcFields of the second, first=new');
        Expect('CalcFields of the second, second=-');
        Check();
    end;

    [Test]
    procedure NoRow_ValueAlsoIn_Variant()
    // Another holder of the unsaved value: a record by way of a Variant. CalcFields of one, then both.
    begin
        Initialize();
        OtherHolderCells('variant');
        Expect('CalcFields of the first, first=-');
        Expect('CalcFields of the first, second=new');
        Expect('CalcFields of the second, first=new');
        Expect('CalcFields of the second, second=-');
        Check();
    end;

    [Test]
    procedure EmptyBlob_StreamOpenedBefore()
    // A stream opened on an empty Blob before CalcFields.
    begin
        Initialize();
        EmptyStreamCells(false);
        Expect('none OutStream=-');
        Expect('none InStream=');
        Expect('inserted OutStream=ZZ');
        Expect('inserted InStream=ZZ');
        Expect('get OutStream=ZZ');
        Expect('get InStream=ZZ');
        Expect('filled OutStream=ZZd');
        Expect('filled InStream=ZZd');
        Check();
    end;

    [Test]
    procedure EmptyBlob_StreamOpenedBefore_Temporary()
    // A stream opened on an empty Blob before CalcFields.
    begin
        Initialize();
        EmptyStreamCells(true);
        Expect('none OutStream=ZZ');
        Expect('none InStream=ZZ');
        Expect('inserted OutStream=-');
        Expect('inserted InStream=');
        Expect('get OutStream=ZZ');
        Expect('get InStream=ZZ');
        Expect('filled OutStream=ZZd');
        Expect('filled InStream=ZZd');
        Check();
    end;

    [Test]
    procedure PageGetRecord_EmptyRow_Direct()
    // The record itself, for comparison.
    begin
        Initialize();
        PageCells('', 'direct');
        Expect('none, HasValue=false');
        Expect('none, content=');
        Expect('none, CalcFields=-');
        Expect('none, stored=-');
        Expect('read, HasValue=false');
        Expect('read, content=');
        Expect('read, CalcFields=-');
        Expect('read, stored=-');
        Expect('load, HasValue=false');
        Expect('load, content=');
        Expect('load, CalcFields=-');
        Expect('load, stored=-');
        Expect('write, HasValue=true');
        Expect('write, content=new');
        Expect('write, CalcFields=new');
        Expect('write, stored=-');
        Expect('load write, HasValue=true');
        Expect('load write, content=new');
        Expect('load write, CalcFields=new');
        Expect('load write, stored=-');
        Expect('read load write, HasValue=true');
        Expect('read load write, content=new');
        Expect('read load write, CalcFields=new');
        Expect('read load write, stored=-');
        Check();
    end;

    [Test]
    [HandlerFunctions('OkHandler')]
    procedure PageGetRecord_EmptyRow_AfterRun()
    // The page did the steps after RunModal ended.
    begin
        Initialize();
        PageCells('', 'after run');
        Expect('none, HasValue=false');
        Expect('none, content=');
        Expect('none, CalcFields=-');
        Expect('none, stored=-');
        Expect('read, HasValue=false');
        Expect('read, content=');
        Expect('read, CalcFields=-');
        Expect('read, stored=-');
        Expect('load, HasValue=false');
        Expect('load, content=');
        Expect('load, CalcFields=-');
        Expect('load, stored=-');
        Expect('write, HasValue=true');
        Expect('write, content=new');
        Expect('write, CalcFields=new');
        Expect('write, stored=-');
        Expect('load write, HasValue=true');
        Expect('load write, content=new');
        Expect('load write, CalcFields=new');
        Expect('load write, stored=-');
        Expect('read load write, HasValue=true');
        Expect('read load write, content=new');
        Expect('read load write, CalcFields=new');
        Expect('read load write, stored=-');
        Check();
    end;

    [Test]
    [HandlerFunctions('OkHandler')]
    procedure PageGetRecord_EmptyRow_InTrigger()
    // The page did the steps in OnAfterGetCurrRecord.
    begin
        Initialize();
        PageCells('', 'trigger');
        Expect('none, HasValue=false');
        Expect('none, content=');
        Expect('none, CalcFields=-');
        Expect('none, stored=-');
        Expect('read, HasValue=false');
        Expect('read, content=');
        Expect('read, CalcFields=-');
        Expect('read, stored=-');
        Expect('load, HasValue=false');
        Expect('load, content=');
        Expect('load, CalcFields=-');
        Expect('load, stored=-');
        Expect('write, HasValue=true');
        Expect('write, content=new');
        Expect('write, CalcFields=new');
        Expect('write, stored=-');
        Expect('load write, HasValue=true');
        Expect('load write, content=new');
        Expect('load write, CalcFields=new');
        Expect('load write, stored=-');
        Expect('read load write, HasValue=true');
        Expect('read load write, content=new');
        Expect('read load write, CalcFields=new');
        Expect('read load write, stored=-');
        Check();
    end;

    [Test]
    procedure PageGetRecord_FilledRow_Direct()
    // The record itself, for comparison.
    begin
        Initialize();
        PageCells('old', 'direct');
        Expect('none, HasValue=true');
        Expect('none, content=');
        Expect('none, CalcFields=old');
        Expect('none, stored=old');
        Expect('read, HasValue=true');
        Expect('read, content=');
        Expect('read, CalcFields=old');
        Expect('read, stored=old');
        Expect('load, HasValue=true');
        Expect('load, content=old');
        Expect('load, CalcFields=old');
        Expect('load, stored=old');
        Expect('write, HasValue=true');
        Expect('write, content=new');
        Expect('write, CalcFields=old');
        Expect('write, stored=old');
        Expect('load write, HasValue=true');
        Expect('load write, content=new');
        Expect('load write, CalcFields=old');
        Expect('load write, stored=old');
        Expect('read load write, HasValue=true');
        Expect('read load write, content=new');
        Expect('read load write, CalcFields=old');
        Expect('read load write, stored=old');
        Check();
    end;

    [Test]
    [HandlerFunctions('OkHandler')]
    procedure PageGetRecord_FilledRow_AfterRun()
    // The page did the steps after RunModal ended.
    begin
        Initialize();
        PageCells('old', 'after run');
        Expect('none, HasValue=true');
        Expect('none, content=');
        Expect('none, CalcFields=old');
        Expect('none, stored=old');
        Expect('read, HasValue=true');
        Expect('read, content=');
        Expect('read, CalcFields=old');
        Expect('read, stored=old');
        Expect('load, HasValue=true');
        Expect('load, content=old');
        Expect('load, CalcFields=old');
        Expect('load, stored=old');
        Expect('write, HasValue=true');
        Expect('write, content=new');
        Expect('write, CalcFields=old');
        Expect('write, stored=old');
        Expect('load write, HasValue=true');
        Expect('load write, content=new');
        Expect('load write, CalcFields=old');
        Expect('load write, stored=old');
        Expect('read load write, HasValue=true');
        Expect('read load write, content=new');
        Expect('read load write, CalcFields=old');
        Expect('read load write, stored=old');
        Check();
    end;

    [Test]
    [HandlerFunctions('OkHandler')]
    procedure PageGetRecord_FilledRow_InTrigger()
    // The page did the steps in OnAfterGetCurrRecord.
    begin
        Initialize();
        PageCells('old', 'trigger');
        Expect('none, HasValue=true');
        Expect('none, content=');
        Expect('none, CalcFields=old');
        Expect('none, stored=old');
        Expect('read, HasValue=true');
        Expect('read, content=');
        Expect('read, CalcFields=old');
        Expect('read, stored=old');
        Expect('load, HasValue=true');
        Expect('load, content=old');
        Expect('load, CalcFields=old');
        Expect('load, stored=old');
        Expect('write, HasValue=true');
        Expect('write, content=new');
        Expect('write, CalcFields=old');
        Expect('write, stored=old');
        Expect('load write, HasValue=true');
        Expect('load write, content=new');
        Expect('load write, CalcFields=old');
        Expect('load write, stored=old');
        Expect('read load write, HasValue=true');
        Expect('read load write, content=new');
        Expect('read load write, CalcFields=old');
        Expect('read load write, stored=old');
        Check();
    end;

    [Test]
    procedure StreamAcrossSplit_FailedRename_Temporary()
    // Streams opened before and after the step: a Rename to a taken key that fails.
    begin
        Initialize();
        StreamSplitCells('failed rename');
        Expect('OutStream opened before, value=new');
        Expect('OutStream opened before, CalcFields=late');
        Expect('OutStream opened before, write after CalcFields=late');
        Expect('OutStream opened before, Get=lateZZ');
        Expect('InStream opened before=new');
        Expect('OutStream opened after, write after CalcFields=neweZZ');
        Expect('OutStream opened after, CalcFields again=new');
        Expect('InStream opened after=new');
        Check();
    end;

    [Test]
    procedure PageGetRecord_EmptyRow_NeverRun()
    // The page got the record by SetRecord and never ran.
    begin
        Initialize();
        PageCells('', 'never run');
        Expect('none, HasValue=false');
        Expect('none, content=');
        Expect('none, CalcFields=-');
        Expect('none, stored=-');
        Expect('read, HasValue=false');
        Expect('read, content=');
        Expect('read, CalcFields=-');
        Expect('read, stored=-');
        Expect('load, HasValue=false');
        Expect('load, content=');
        Expect('load, CalcFields=-');
        Expect('load, stored=-');
        Expect('write, HasValue=true');
        Expect('write, content=new');
        Expect('write, CalcFields=new');
        Expect('write, stored=-');
        Expect('load write, HasValue=true');
        Expect('load write, content=new');
        Expect('load write, CalcFields=new');
        Expect('load write, stored=-');
        Expect('read load write, HasValue=true');
        Expect('read load write, content=new');
        Expect('read load write, CalcFields=new');
        Expect('read load write, stored=-');
        Check();
    end;

    [Test]
    procedure PageGetRecord_FilledRow_NeverRun()
    // The page got the record by SetRecord and never ran.
    begin
        Initialize();
        PageCells('old', 'never run');
        Expect('none, HasValue=true');
        Expect('none, content=');
        Expect('none, CalcFields=old');
        Expect('none, stored=old');
        Expect('read, HasValue=true');
        Expect('read, content=');
        Expect('read, CalcFields=old');
        Expect('read, stored=old');
        Expect('load, HasValue=true');
        Expect('load, content=old');
        Expect('load, CalcFields=old');
        Expect('load, stored=old');
        Expect('write, HasValue=true');
        Expect('write, content=new');
        Expect('write, CalcFields=old');
        Expect('write, stored=old');
        Expect('load write, HasValue=true');
        Expect('load write, content=new');
        Expect('load write, CalcFields=old');
        Expect('load write, stored=old');
        Expect('read load write, HasValue=true');
        Expect('read load write, content=new');
        Expect('read load write, CalcFields=old');
        Expect('read load write, stored=old');
        Check();
    end;

    [Test]
    procedure PageGetRecord_TemporaryPage()
    // The page has a temporary source table with one row.
    begin
        Initialize();
        TemporaryPageCells();
        Expect('insert, row none=-');
        Expect('insert, row get=new');
        Expect('insert, row filled=old');
        Expect('load, row none=-');
        Expect('load, row get=new');
        Expect('load, row filled=old');
        Check();
    end;

    local procedure Initialize()
    var
        Row: Record "NCB Writer Row";
    begin
        Clear(Seen);
        Clear(Expected);
        Row.DeleteAll();
    end;

    local procedure Observe(Name: Text; Value: Text)
    begin
        Seen.Add(Name + '=' + Value);
    end;

    local procedure Expect(Line: Text)
    begin
        Expected.Add(Line);
    end;

    // Every line that differs, not only the first.
    local procedure Check()
    var
        Differences: Text;
        I: Integer;
    begin
        for I := 1 to Expected.Count() do
            if Seen.Get(I) <> Expected.Get(I) then
                Differences += Seen.Get(I) + ' (expected ' + Expected.Get(I) + '); ';
        if (Differences <> '') or (Seen.Count() <> Expected.Count()) then
            Error('%1', Differences);
    end;

    [ModalPageHandler]
    procedure OkHandler(var Page: TestPage "NCB Writer Page")
    begin
        Page.OK().Invoke();
    end;

    // none: never inserted; inserted: by the record itself, with an empty Blob; get: stored with an empty Blob, read with Get;
    // filled: stored with 'old', read with Get.
    local procedure StoredWriterCells(Writer: Text)
    var
        Row: Record "NCB Writer Row";
        Target: Text;
    begin
        foreach Target in 'none,inserted,get,filled'.Split(',') do
            WriterCell(Row, Target, Writer);
    end;

    local procedure TemporaryWriterCells(Writer: Text)
    var
        Row: Record "NCB Writer Row" temporary;
        Target: Text;
    begin
        foreach Target in 'none,inserted,filled'.Split(',') do
            WriterCell(Row, Target, Writer);
    end;

    // The Blob after CalcFields: '-' has no value, 'old' is the row's content, 'written' is what the writer wrote.
    local procedure WriterCell(var Row: Record "NCB Writer Row"; Target: Text; Writer: Text)
    var
        OS: OutStream;
        Written: Text;
    begin
        Prepare(Row, Target);
        Clear(Row.Data);
        Row.Data.CreateOutStream(OS);
        WriteWith(Writer, OS);
        Written := ContentOf(Row);
        if (Written = '') or (Written = 'old') then
            Error('the writer wrote nothing');
        Row.CalcFields(Data);
        Observe(Target, StateOf(Row, Written));
    end;

    local procedure StateOf(var Row: Record "NCB Writer Row"; Written: Text): Text
    begin
        if not Row.Data.HasValue() then
            exit('-');
        if ContentOf(Row) = Written then
            exit('written');
        exit(ContentOf(Row));
    end;

    local procedure ValueOf(var Row: Record "NCB Writer Row"): Text
    begin
        if not Row.Data.HasValue() then
            exit('-');
        exit(ContentOf(Row));
    end;

    local procedure ContentOf(var Row: Record "NCB Writer Row") Content: Text
    var
        IS: InStream;
        Part: Text;
    begin
        Row.Data.CreateInStream(IS);
        while not IS.EOS() do begin
            IS.ReadText(Part);
            Content += Part;
        end;
    end;

    local procedure Prepare(var Row: Record "NCB Writer Row"; Target: Text)
    begin
        Row.Reset();
        Row.DeleteAll();
        Clear(Row);
        Row."Code" := 'A';
        if Target = 'none' then
            exit;
        if Target = 'filled' then
            WriteInto(Row, 'old');
        Row.Insert();
        if Target = 'inserted' then
            exit;
        Clear(Row);
        Row.Get('A');
    end;

    local procedure WriteInto(var Row: Record "NCB Writer Row"; Value: Text)
    var
        OS: OutStream;
    begin
        Row.Data.CreateOutStream(OS);
        OS.WriteText(Value);
    end;

    local procedure WriteWith(Writer: Text; var OS: OutStream)
    var
        Source: Record "NCB Writer Row" temporary;
        DataCompression: Codeunit "Data Compression";
        Base64Convert: Codeunit "Base64 Convert";
        Big: BigText;
        IS: InStream;
        Attribute: XmlAttribute;
        Element: XmlElement;
        Document: XmlDocument;
        Json: JsonObject;
        Output: XmlPort "NCB Writer XmlPort";
    begin
        WriteInto(Source, 'new');
        Source.Data.CreateInStream(IS);
        case Writer of
            'writetext':
                OS.WriteText('new');
            'write':
                OS.Write('new');
            'bigtext':
                begin
                    Big.AddText('new');
                    Big.Write(OS);
                end;
            'copystream':
                CopyStream(OS, IS);
            'xmlattribute':
                begin
                    Attribute := XmlAttribute.Create('a', 'new');
                    Attribute.WriteTo(OS);
                end;
            'xmlelement':
                begin
                    Element := XmlElement.Create('a', '', 'new');
                    Element.WriteTo(OS);
                end;
            'xmldocument':
                begin
                    Document := XmlDocument.Create();
                    Document.Add(XmlElement.Create('a', '', 'new'));
                    Document.WriteTo(OS);
                end;
            'json':
                begin
                    Json.Add('a', 'new');
                    Json.WriteTo(OS);
                end;
            'gzip':
                DataCompression.GZipCompress(IS, OS);
            'zip':
                begin
                    DataCompression.CreateZipArchive();
                    DataCompression.AddEntry(IS, 'new.txt');
                    DataCompression.SaveZipArchive(OS);
                end;
            'base64':
                Base64Convert.FromBase64('bmV3', OS);
            'report':
                Report.SaveAs(Report::"NCB Writer Report", '', ReportFormat::Xml, OS);
            'xmlport':
                begin
                    Output.SetDestination(OS);
                    Output.Export();
                end;
            'query':
                Query.SaveAsXml(Query::"NCB Writer Query", OS);
        end;
    end;

    // A temporary record inserted with an empty Blob gets 'new' by assignment, then the step, then maybe a stream write of 'late'.
    local procedure SplitCells(Step: Text)
    var
        Row: Record "NCB Writer Row" temporary;
        Writes: Integer;
    begin
        for Writes := 0 to 2 do begin
            Prepare(Row, 'none');
            Row.Insert();
            AssignNew(Row);
            SplitStep(Row, Step);
            if Writes > 0 then
                WriteInto(Row, 'late');
            if Writes > 1 then
                WriteInto(Row, 'later');
            Row.CalcFields(Data);
            Observe(StrSubstNo('%1 writes', Writes), ValueOf(Row));
            Row.CalcFields(Data);
            Observe(StrSubstNo('%1 writes, CalcFields again', Writes), ValueOf(Row));
            Row.Get('A');
            Row.CalcFields(Data);
            Observe(StrSubstNo('%1 writes, Get', Writes), ValueOf(Row));
        end;
        Prepare(Row, 'none');
        Row.Insert();
        AssignNew(Row);
        SplitStep(Row, Step);
        WriteInto(Row, 'late');
        Row.Modify();
        Row.Get('A');
        Row.CalcFields(Data);
        Observe('1 writes, Modify', ValueOf(Row));
        Prepare(Row, 'none');
        Row.Insert();
        AssignNew(Row);
        SplitStep(Row, Step);
        Row.Get('A');
        Row.CalcFields(Data);
        Observe('Get without CalcFields before', ValueOf(Row));
    end;

    // The same with streams that are opened before the step, or that stay open across CalcFields.
    local procedure StreamSplitCells(Step: Text)
    var
        Row: Record "NCB Writer Row" temporary;
        OS: OutStream;
        IS: InStream;
        Part: Text;
    begin
        AssignedRow(Row);
        Row.Data.CreateOutStream(OS);
        SplitStep(Row, Step);
        OS.WriteText('late');
        Observe('OutStream opened before, value', ValueOf(Row));
        Row.CalcFields(Data);
        Observe('OutStream opened before, CalcFields', ValueOf(Row));
        OS.WriteText('ZZ');
        Observe('OutStream opened before, write after CalcFields', ValueOf(Row));
        Row.Get('A');
        Row.CalcFields(Data);
        Observe('OutStream opened before, Get', ValueOf(Row));

        AssignedRow(Row);
        Row.Data.CreateInStream(IS);
        SplitStep(Row, Step);
        WriteInto(Row, 'late');
        Row.CalcFields(Data);
        IS.ReadText(Part);
        Observe('InStream opened before', Part);

        AssignedRow(Row);
        SplitStep(Row, Step);
        Row.Data.CreateOutStream(OS);
        OS.WriteText('late');
        Row.CalcFields(Data);
        OS.WriteText('ZZ');
        Observe('OutStream opened after, write after CalcFields', ValueOf(Row));
        Row.CalcFields(Data);
        Observe('OutStream opened after, CalcFields again', ValueOf(Row));

        AssignedRow(Row);
        SplitStep(Row, Step);
        WriteInto(Row, 'late');
        Row.Data.CreateInStream(IS);
        Row.CalcFields(Data);
        Clear(Part);
        IS.ReadText(Part);
        Observe('InStream opened after', Part);
    end;

    local procedure AssignedRow(var Row: Record "NCB Writer Row" temporary)
    begin
        Prepare(Row, 'none');
        Row.Insert();
        AssignNew(Row);
    end;

    // A record that is not stored and another holder of its unsaved value: CalcFields of the one, then the value of both.
    local procedure OtherHolderCells(Way: Text)
    var
        Row: Record "NCB Writer Row";
        Other: Record "NCB Writer Row";
        Ref: RecordRef;
        Holder: Variant;
        Called: Text;
    begin
        foreach Called in 'first,second'.Split(',') do begin
            Prepare(Row, 'none');
            Clear(Other);
            Clear(Ref);
            WriteInto(Row, 'new');
            case Way of
                'recordref':
                    Ref.GetTable(Row);
                'assign':
                    Other := Row;
                'copy':
                    Other.Copy(Row);
                'variant':
                    begin
                        Holder := Row;
                        Other := Holder;
                    end;
            end;
            if Called = 'first' then
                Row.CalcFields(Data)
            else
                if Way = 'recordref' then
                    Ref.Field(3).CalcField()
                else
                    Other.CalcFields(Data);
            if Way = 'recordref' then
                Ref.SetTable(Other);
            Observe('CalcFields of the ' + Called + ', first', ValueOf(Row));
            Observe('CalcFields of the ' + Called + ', second', ValueOf(Other));
        end;
    end;

    local procedure AssignNew(var Row: Record "NCB Writer Row" temporary)
    var
        Source: Record "NCB Writer Row" temporary;
    begin
        WriteInto(Source, 'new');
        Row.Data := Source.Data;
    end;

    local procedure SplitStep(var Row: Record "NCB Writer Row" temporary; Step: Text)
    var
        Other: Record "NCB Writer Row" temporary;
        Ref: RecordRef;
        Field: FieldRef;
        Position: Text;
    begin
        case Step of
            'key':
                begin
                    Row."Code" := 'B';
                    Row."Code" := 'A';
                end;
            'validate':
                begin
                    Row.Validate("Code", 'B');
                    Row.Validate("Code", 'A');
                end;
            'evaluate':
                begin
                    Evaluate(Row."Code", 'B');
                    Evaluate(Row."Code", 'A');
                end;
            'position':
                begin
                    Position := Row.GetPosition(false);
                    Other."Code" := 'B';
                    Row.SetPosition(Other.GetPosition(false));
                    Row.SetPosition(Position);
                end;
            'failed insert':
                if Row.Insert() then;
            'failed run':
                begin
                    Commit();
                    if Codeunit.Run(Codeunit::"NCB Writer Failing Run", Row) then;
                end;
            'failed rename':
                begin
                    Other.Copy(Row, true);
                    Other."Code" := 'B';
                    Other.Insert();
                    Commit();
                    asserterror Row.Rename('B');
                end;
            'recordref':
                begin
                    Ref.GetTable(Row);
                    Ref.SetTable(Row);
                end;
            'fieldref':
                begin
                    Ref.GetTable(Row);
                    Field := Ref.Field(1);
                    Field.Validate('B');
                    Field.Validate('A');
                    Ref.SetTable(Row);
                end;
        end;
    end;

    // An InStream or an OutStream opened on the empty Blob before CalcFields: what is written after it, read after it.
    local procedure EmptyStreamCells(IsTemporary: Boolean)
    var
        Stored: Record "NCB Writer Row";
        Temp: Record "NCB Writer Row" temporary;
        Target: Text;
    begin
        foreach Target in 'none,inserted,get,filled'.Split(',') do
            if IsTemporary then
                EmptyStreamCell(Temp, Target)
            else
                EmptyStreamCell(Stored, Target);
    end;

    local procedure EmptyStreamCell(var Row: Record "NCB Writer Row"; Target: Text)
    var
        OS: OutStream;
        IS: InStream;
        Part: Text;
    begin
        Prepare(Row, Target);
        Clear(Row.Data);
        Row.Data.CreateOutStream(OS);
        Row.CalcFields(Data);
        OS.WriteText('ZZ');
        Observe(Target + ' OutStream', ValueOf(Row));
        Prepare(Row, Target);
        Clear(Row.Data);
        Row.Data.CreateInStream(IS);
        Row.CalcFields(Data);
        WriteInto(Row, 'ZZ');
        IS.ReadText(Part);
        Observe(Target + ' InStream', Part);
    end;

    // The record GetRecord gave, before and after CalcFields. The page did the steps on its Rec and saved nothing.
    local procedure PageCells(Stored: Text; How: Text)
    var
        Row: Record "NCB Writer Row";
        Given: Record "NCB Writer Row";
        Steps: Text;
    begin
        foreach Steps in 'none,read,load,write,load write,read load write'.Split(',') do begin
            if Stored = '' then
                Prepare(Row, 'get')
            else
                Prepare(Row, 'filled');
            Commit();
            Clear(Given);
            GetFromPage(Row, Given, Steps, How);
            Observe(Steps + ', HasValue', Format(Given.Data.HasValue(), 0, 9));
            Observe(Steps + ', content', ContentOf(Given));
            Given.CalcFields(Data);
            Observe(Steps + ', CalcFields', ValueOf(Given));
            Given.Get('A');
            Given.CalcFields(Data);
            Observe(Steps + ', stored', ValueOf(Given));
        end;
    end;

    local procedure GetFromPage(var Row: Record "NCB Writer Row"; var Given: Record "NCB Writer Row"; Steps: Text; How: Text)
    var
        WriterPage: Page "NCB Writer Page";
    begin
        if How = 'direct' then begin
            Given.Get('A');
            if Steps in ['load', 'load write', 'read load write'] then
                Given.CalcFields(Data);
            if Steps.Contains('write') then
                WriteInto(Given, 'new');
            exit;
        end;
        WriterPage.SetRecord(Row);
        case How of
            'never run':
                WriterPage.DoSteps(Steps);
            'after run':
                begin
                    WriterPage.RunModal();
                    WriterPage.DoSteps(Steps);
                end;
            'trigger':
                begin
                    WriterPage.SetStepsInTrigger(Steps);
                    WriterPage.RunModal();
                end;
        end;
        WriterPage.GetRecord(Given);
    end;

    // The page's temporary row holds 'new'; the row under the key in the database is missing, empty or holds 'old'.
    local procedure TemporaryPageCells()
    var
        Row: Record "NCB Writer Row";
        Given: Record "NCB Writer Row";
        TemporaryPage: Page "NCB Writer Temporary Page";
        Steps: Text;
        Target: Text;
    begin
        foreach Steps in 'insert,load'.Split(',') do
            foreach Target in 'none,get,filled'.Split(',') do begin
                Prepare(Row, Target);
                Clear(TemporaryPage);
                TemporaryPage.Fill(Steps);
                Clear(Given);
                TemporaryPage.GetRecord(Given);
                Given.CalcFields(Data);
                Observe(Steps + ', row ' + Target, ValueOf(Given));
            end;
    end;
}
