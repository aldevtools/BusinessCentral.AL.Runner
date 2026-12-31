// The stream states of `stream_state.rs` that no cell of corpus PR 2976 measures: main and head must answer the same. No row
// knows BC's bytes, so each test ends in an error that says the bytes the file or the Blob holds; the comparison is that text.
// Steps: O makes the second stream, S is Seek(0), I makes an InStream, A assigns the first stream to the second variable;
// 1x / 2x writes x through the first / second stream, 3x through a by-value parameter that gets the first one.
codeunit 79615 "WDE Stream States"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Writers: Codeunit "WDE Two Streams";

    [Test]
    procedure Seek_Text_DocumentFirst() begin OnFile('S,O,2W,1Dw'); end;

    [Test]
    procedure Seek_Text_QueryFirst() begin OnFile('S,O,2W,1Q,1Z'); end;

    [Test]
    procedure Seek_Text_MediaFirst() begin OnFile('S,O,2W,1M,2Z'); end;

    [Test]
    procedure Seek_Text_XmlPortFirst() begin OnFile('S,O,2W,1P'); end;

    [Test]
    procedure Seek_Document_QueryFirst() begin OnFile('S,O,2D8,1Q'); end;

    [Test]
    procedure Seek_DocumentFirst() begin OnFile('S,O,1Dw'); end;

    [Test]
    procedure Seek_Empty_DocumentSecond() begin OnFile('S,O,2Dw'); end;

    [Test]
    procedure Seek_Empty_QuerySecond() begin OnFile('S,O,2Q,2Z'); end;

    [Test]
    procedure Seek_Empty_CsvSecond_Text() begin OnFile('S,O,2QC,2Z'); end;

    [Test]
    procedure Seek_Empty_CsvSecond_MediaFirst() begin OnFile('S,O,2QC,1M'); end;

    [Test]
    procedure Seek_OverQuery_TextSecond() begin OnFile('1Q,S,O,2Z'); end;

    [Test]
    procedure Seek_OverText_QueryBoth() begin OnFile('1W,S,O,2Q,1Q'); end;

    [Test]
    procedure Csv_Second_TextFirst() begin OnFile('O,2QC,1Z'); end;

    [Test]
    procedure Csv_First_TextSecond() begin OnFile('O,1QC,2Z'); end;

    [Test]
    procedure Csv_Second_IntegerFirst() begin OnFile('O,2QC,1B'); end;

    [Test]
    procedure Csv_First_IntegerSecond() begin OnFile('O,1QC,2B'); end;

    [Test]
    procedure Csv_Second_DocumentFirst() begin OnFile('O,2QC,1D8'); end;

    [Test]
    procedure Csv_First_DocumentSecond() begin OnFile('O,1QC,2D8'); end;

    [Test]
    procedure Csv_Second_Windows1252First() begin OnFile('O,2QC,1Dw'); end;

    [Test]
    procedure Csv_First_Windows1252Second() begin OnFile('O,1QC,2Dw'); end;

    [Test]
    procedure Csv_Seek_TextSecond() begin OnFile('1QC,S,O,2Z'); end;

    [Test]
    procedure Csv_Seek_DocumentSecond() begin OnFile('1QC,S,O,2Dw'); end;

    [Test]
    procedure Csv_InStream_Text() begin OnFile('1QC,I,1Z'); end;

    [Test]
    procedure Csv_Assigned_Text() begin OnFile('1QC,A,2Z'); end;

    [Test]
    procedure InStream_Csv_Text() begin OnFile('I,1QC,1Z'); end;

    [Test]
    procedure InStream_Query_Text() begin OnFile('I,1Q,1Z'); end;

    [Test]
    procedure Query_InStream_Text() begin OnFile('1Q,I,1Z'); end;

    [Test]
    procedure Document_InStream_Text() begin OnFile('1D8,I,1Z'); end;

    [Test]
    procedure InStream_Document() begin OnFile('I,1Dw'); end;

    [Test]
    procedure Assigned_Query_Text() begin OnFile('A,1Q,2Z'); end;

    [Test]
    procedure Query_Assigned_Text() begin OnFile('1Q,A,2Z,1W'); end;

    [Test]
    procedure Assigned_Csv_Text() begin OnFile('A,2QC,1Z'); end;

    [Test]
    procedure Assigned_Document() begin OnFile('A,2Dw'); end;

    [Test]
    procedure ByValue_Query_Text() begin OnFile('3Q,1Z'); end;

    [Test]
    procedure ByValue_Csv_Text() begin OnFile('3QC,1Z'); end;

    [Test]
    procedure ByValue_Document() begin OnFile('3Dw'); end;

    [Test]
    procedure Query_ByValue_Text() begin OnFile('1Q,3Z'); end;

    [Test]
    procedure Blob_QueryFirst_TextSecond() begin OnBlob('O,1Q,2Z'); end;

    [Test]
    procedure Blob_TextFirst_QuerySecond_TextFirst() begin OnBlob('O,1W,2Q,1Z'); end;

    [Test]
    procedure Blob_Text_Late_QuerySecond_TextFirst() begin OnBlob('1W,O,2Q,1Z'); end;

    [Test]
    procedure Blob_Text_Late_TextSecond_DocumentFirst() begin OnBlob('1W,O,2Z,1Dw'); end;

    [Test]
    procedure Blob_Text_Late_TextSecond_XmlPortFirst() begin OnBlob('1W,O,2Z,1P'); end;

    [Test]
    procedure Blob_CsvSecond_TextFirst() begin OnBlob('O,2QC,1Z'); end;

    [Test]
    procedure Blob_MediaSecond_TextFirst() begin OnBlob('O,2M,1Z'); end;

    [Test]
    procedure Blob_InStream_Document() begin OnBlob('1W,I,O,2Dw'); end;

    [Test]
    procedure Blob_InStream_Query_Text() begin OnBlob('1W,I,O,2Q,2Z'); end;

    [Test]
    procedure Blob_Query_InStream_Text() begin OnBlob('1Q,I,1Z'); end;

    [Test]
    procedure Blob_Document_InStream_Text() begin OnBlob('1D8,I,1Z'); end;

    local procedure OnFile(Steps: Text)
    var
        F: File;
        First: OutStream;
        Second: OutStream;
        InS: InStream;
        Path: Text;
        Step: Text;
        Bytes: Text;
    begin
        Path := TemporaryPath() + 'wde-state.bin';
        if File.Exists(Path) then
            File.Erase(Path);
        F.Create(Path);
        F.CreateOutStream(First);
        foreach Step in Steps.Split(',') do
            case Step of
                'O':
                    F.CreateOutStream(Second);
                'S':
                    F.Seek(0);
                'I':
                    F.CreateInStream(InS);
                'A':
                    Second := First;
                else
                    Write(Step, First, Second);
            end;
        F.Close();
        F.Open(Path);
        F.CreateInStream(InS);
        Bytes := Writers.Dump(InS);
        F.Close();
        Error('%1 gives <<%2>>', Steps, Bytes);
    end;

    local procedure OnBlob(Steps: Text)
    var
        Blob: Codeunit "Temp Blob";
        First: OutStream;
        Second: OutStream;
        InS: InStream;
        Step: Text;
    begin
        Blob.CreateOutStream(First);
        foreach Step in Steps.Split(',') do
            case Step of
                'O':
                    Blob.CreateOutStream(Second);
                'I':
                    Blob.CreateInStream(InS);
                else
                    Write(Step, First, Second);
            end;
        Blob.CreateInStream(InS);
        Error('%1 gives <<%2>>', Steps, Writers.Dump(InS));
    end;

    local procedure Write(Step: Text; var First: OutStream; var Second: OutStream)
    begin
        case Step.Substring(1, 1) of
            '1':
                Writers.Write(Step.Substring(2), First);
            '2':
                Writers.Write(Step.Substring(2), Second);
            '3':
                WriteByValue(Step.Substring(2), First);
        end;
    end;

    local procedure WriteByValue(Code: Text; Target: OutStream)
    begin
        Writers.Write(Code, Target);
    end;
}
