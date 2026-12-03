// Review round 1 of the SShadowS Evaluate/Json change (corpus PR 1863): the shapes the reviewer named next to the served
// cells. Texts the unknown-table gate no longer serves (another number, another key), Guid hex-group texts with format 10
// or blanks the probe did not measure, by-number texts whose key the table rejects (main's clean No), Get of an
// unknown-table RecordId, and Format(RecordId) as a report column of a SaveAsXml data file with no row.
table 50480 "SXR Int Key"
{
    fields { field(1; No; Integer) { } }
    keys { key(PK; No) { Clustered = true; } }
}

table 50481 "SXR Code Key"
{
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 50482 "SXR Two Keys"
{
    fields { field(1; A; Code[10]) { } field(2; B; Code[10]) { } }
    keys { key(PK; A, B) { Clustered = true; } }
}

report 50483 "SXR RecordId Column"
{
    UsageCategory = None;
    ProcessingOnly = false;
    dataset
    {
        dataitem(Loop; Integer)
        {
            DataItemTableView = sorting(Number);
            column(RecIdTxt; Format(GRecId)) { }

            trigger OnPreDataItem()
            begin
                Loop.SetRange(Number, 1, 0);
            end;
        }
    }
    requestpage
    {
        layout { area(Content) { field(Ctl; Ctl) { ApplicationArea = All; } } }
    }

    var
        GRecId: RecordId;
        Ctl: Integer;
}

codeunit 50484 "SXR Review"
{
    Subtype = Test;

    var
        ParametersFile: Text;
        DataFile: Text;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    local procedure Ev(Txt: Text): Text
    var
        R: RecordId;
    begin
        exit(Format(Evaluate(R, Txt)) + '|' + Format(R.TableNo()));
    end;

    local procedure EvGuid(Txt: Text): Text
    var
        G: Guid;
    begin
        exit(Format(Evaluate(G, Txt)));
    end;

    local procedure Unknown(var R: RecordId)
    begin
        if Evaluate(R, '99999: E1') then;
    end;

    [Test]
    procedure Text_OtherNumberInRange_KeepsMain()
    begin
        Check(Ev('50000: E1'), 'No|0');
    end;

    [Test]
    procedure Text_OtherKey_KeepsMain()
    begin
        Check(Ev('99999: 7'), 'No|0');
    end;

    [Test]
    procedure Text_OtherKeyLetters_KeepsMain()
    begin
        Check(Ev('99999: ABC'), 'No|0');
    end;

    [Test]
    procedure Text_MaxNumber_KeepsMain()
    begin
        Check(Ev('2147483647: E1'), 'No|0');
    end;

    [Test]
    procedure Guid_Number10_KeepsMain()
    var
        G: Guid;
    begin
        Check(Format(Evaluate(G, '{0x6B1F3C2E,0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}', 10)), 'No');
    end;

    [Test]
    procedure Guid_BlankAfterInnerBrace_KeepsMain()
    begin
        Check(EvGuid('{0x6B1F3C2E,0x8D4A,0x4F6B,{ 0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}'), 'No');
    end;

    [Test]
    procedure Guid_BlankAfterSomeCommas_KeepsMain()
    begin
        Check(EvGuid('{0x6B1F3C2E, 0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}'), 'No');
    end;

    [Test]
    procedure RecordId_NumberBadKey_KeepsMainClean()
    begin
        Check(Ev('50480: abc'), 'No|0');
    end;

    [Test]
    procedure RecordId_NumberTooManyValues_KeepsMainClean()
    begin
        Check(Ev('50480: 1,2'), 'No|0');
    end;

    [Test]
    procedure RecordId_NumberUnclosedQuote_KeepsMain()
    begin
        Check(Ev('50481: "A'), 'No|0');
    end;

    [Test]
    procedure RecordId_NumberEmptyKeyValue_KeepsMain()
    begin
        Check(Ev('50482: A,'), 'No|0');
    end;

    [Test]
    procedure Reader_RecordGetStatement()
    var
        R: RecordId;
        Rec: Record "SXR Int Key";
    begin
        Unknown(R);
        asserterror Rec.Get(R);
        Check('raised', 'raised');
    end;

    [Test]
    procedure Reader_RecordRefGetUnopened()
    var
        R: RecordId;
        RR: RecordRef;
    begin
        Unknown(R);
        Check(Format(RR.Get(R)), 'No');
    end;

    [Test]
    [HandlerFunctions('RecordIdColumnHandler')]
    procedure SaveAsXml_RecordIdColumn_NoRow()
    begin
        Commit();
        ParametersFile := TemporaryPath() + 'sxr-params.xml';
        DataFile := TemporaryPath() + 'sxr-data.xml';
        Report.Run(Report::"SXR RecordId Column");
        Check(Format(StrPos(FileText(DataFile), 'RecIdTxt') > 0), 'Yes');
    end;

    local procedure FileText(Name: Text): Text
    var
        SaveFile: File;
        InStr: InStream;
        Line: Text;
        Result: Text;
    begin
        SaveFile.Open(Name);
        SaveFile.CreateInStream(InStr);
        while not InStr.EOS() do begin
            InStr.ReadText(Line);
            Result += Line + '|';
        end;
        SaveFile.Close();
        exit(Result);
    end;

    [RequestPageHandler]
    procedure RecordIdColumnHandler(var RP: TestRequestPage "SXR RecordId Column")
    begin
        RP.SaveAsXml(ParametersFile, DataFile);
    end;
}
