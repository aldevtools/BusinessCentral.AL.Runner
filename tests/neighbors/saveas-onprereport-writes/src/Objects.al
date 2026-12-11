table 97500 "NW Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Data; Blob) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

// A table with an OnInsert trigger.
table 97501 "NW Trig Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[20]) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }

    trigger OnInsert()
    begin
        Hits += 1;
    end;

    var
        Hits: Integer;
}

// A TryFunction whose failure the trigger catches and uses.
codeunit 97524 "NW Failing"
{
    [TryFunction]
    procedure Fail()
    begin
        Error('F');
    end;
}

codeunit 97519 "NW Iso Pub"
{
    [IntegrationEvent(false, false, true)]
    procedure OnIso()
    begin
    end;
}

// An Isolated event whose subscriber succeeds: it commits the transaction of the call.
codeunit 97525 "NW Iso Ok Pub"
{
    [IntegrationEvent(false, false, true)]
    procedure OnIsoOk()
    begin
    end;
}

codeunit 97526 "NW Iso Ok Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Iso Ok Pub", 'OnIsoOk', '', false, false)]
    local procedure Nothing()
    begin
    end;
}

// A subscriber of the Isolated event that writes a row and fails: its write is rolled back and its error swallowed.
codeunit 97522 "NW Iso Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NW Iso Pub", 'OnIso', '', false, false)]
    local procedure WriteAndFail()
    var
        Row: Record "NW Row";
    begin
        Row.Code := 'ISO';
        Row.Insert();
        Error('ISO');
    end;
}

// Carries the error site into the report triggers. Site = trigger * 100 + case; trigger 1 OnPreReport, 2 OnPostReport,
// 3 OnPreDataItem. Cases: 1 Error, 6 Insert then Error, 7 Modify then Error, 8 Delete then Error, 9 Insert(true) into a table
// with a trigger then Error, 10 two Inserts then Error, 11 Insert then TestField of an empty field, 12 Insert then a Get that fails, 13 an Isolated subscriber writes a row and fails (rolled back), then Error, 14 a Commit then Error, 17 an Insert, a Commit, then Error, 18 a succeeding Isolated subscriber (it commits) then Error.
codeunit 97502 "NW Mode"
{
    SingleInstance = true;

    var
        Site: Integer;
        Fmt: ReportFormat;
        RepId: Integer;

    procedure Set(NewRep: Integer; NewSite: Integer; NewFmt: ReportFormat)
    begin
        RepId := NewRep;
        Site := NewSite;
        Fmt := NewFmt;
    end;

    procedure GetFmt(): ReportFormat
    begin
        exit(Fmt);
    end;

    procedure GetRep(): Integer
    begin
        exit(RepId);
    end;

    procedure Fire(Where: Integer)
    var
        Row: Record "NW Row";
        Trig: Record "NW Trig Row";
        IsoPub: Codeunit "NW Iso Pub";
        IsoOk: Codeunit "NW Iso Ok Pub";
        Failing: Codeunit "NW Failing";
    begin
        if Site div 100 <> Where then
            exit;
        case Site mod 100 of
            1:
                Error('E1');
            6:
                begin
                    Row.Init();
                    Row.Code := 'REPORT';
                    Row.Insert();
                    Error('E6');
                end;
            7:
                begin
                    Row.Get('CALLER');
                    Row.Code := 'CALLER';
                    Row.Modify();
                    Error('E7');
                end;
            8:
                begin
                    Row.Get('CALLER');
                    Row.Delete();
                    Error('E8');
                end;
            9:
                begin
                    Trig.Init();
                    Trig.Code := 'REPORT';
                    Trig.Insert(true);
                    Error('E9');
                end;
            10:
                begin
                    Row.Init();
                    Row.Code := 'REPORT';
                    Row.Insert();
                    Row.Code := 'REPORT2';
                    Row.Insert();
                    Error('E10');
                end;
            11:
                begin
                    Row.Init();
                    Row.Code := 'REPORT';
                    Row.Insert();
                    Row.TestField(Data);
                end;
            12:
                begin
                    Row.Init();
                    Row.Code := 'REPORT';
                    Row.Insert();
                    Row.Get('NOPE');
                end;
            13:
                begin
                    IsoPub.OnIso();
                    Error('E13');
                end;
            14:
                begin
                    Commit();
                    Error('E14');
                end;
            15:
                begin
                    Row.ChangeCompany('Other Company');
                    Row.Init();
                    Row.Code := 'REPORT';
                    Row.Insert();
                    Error('E15');
                end;
            16:
                begin
                    if not Failing.Fail() then;
                    Error('E16');
                end;
            17:
                begin
                    Row.Init();
                    Row.Code := 'REPORT';
                    Row.Insert();
                    Commit();
                    Error('E17');
                end;
            18:
                begin
                    IsoOk.OnIsoOk();
                    Error('E18');
                end;
        end;
    end;
}

// Word and RDLC layouts, Word the default; Head with Line inside it, and Tail (the shape of the cells' "SOW Multi Rpt").
report 97503 "NW Multi Rpt"
{
    UsageCategory = None;
    DefaultRenderingLayout = MWord;

    dataset
    {
        dataitem(Head; Integer)
        {
            column(N; Number) { }

            dataitem(Line; Integer)
            {
                DataItemLink = Number = field(Number);
                column(M; Number) { }
            }

            trigger OnPreDataItem()
            begin
                SetRange(Number, 1, 1);
                Mode.Fire(3);
            end;
        }
        dataitem(Tail; Integer)
        {
            column(T; Number) { }

            trigger OnPreDataItem()
            begin
                SetRange(Number, 1, 1);
            end;
        }
    }

    rendering
    {
        layout(MWord)
        {
            Type = Word;
            LayoutFile = './src/NwMWord.docx';
        }
        layout(MRdlc)
        {
            Type = RDLC;
            LayoutFile = './src/NwMRdlc.rdl';
        }
    }

    trigger OnPreReport()
    begin
        Mode.Fire(1);
    end;

    trigger OnPostReport()
    begin
        Mode.Fire(2);
    end;

    var
        Mode: Codeunit "NW Mode";
}

// The same data items and layouts as "NW Multi Rpt", RDLC the default.
report 97504 "NW Multi Rdlc Default Rpt"
{
    UsageCategory = None;
    DefaultRenderingLayout = MRdlc;

    dataset
    {
        dataitem(Head; Integer)
        {
            column(N; Number) { }

            dataitem(Line; Integer)
            {
                DataItemLink = Number = field(Number);
                column(M; Number) { }
            }

            trigger OnPreDataItem()
            begin
                SetRange(Number, 1, 1);
            end;
        }
        dataitem(Tail; Integer)
        {
            column(T; Number) { }

            trigger OnPreDataItem()
            begin
                SetRange(Number, 1, 1);
            end;
        }
    }

    rendering
    {
        layout(MWord)
        {
            Type = Word;
            LayoutFile = './src/NwDWord.docx';
        }
        layout(MRdlc)
        {
            Type = RDLC;
            LayoutFile = './src/NwDRdlc.rdl';
        }
    }

    trigger OnPreReport()
    begin
        Mode.Fire(1);
    end;

    var
        Mode: Codeunit "NW Mode";
}

// Two data items only (a top-level one with one inside it), Word and RDLC layouts.
report 97505 "NW Two Items Rpt"
{
    UsageCategory = None;
    DefaultRenderingLayout = TWord;

    dataset
    {
        dataitem(Head; Integer)
        {
            column(N; Number) { }

            dataitem(Line; Integer)
            {
                DataItemLink = Number = field(Number);
                column(M; Number) { }
            }

            trigger OnPreDataItem()
            begin
                SetRange(Number, 1, 1);
            end;
        }
    }

    rendering
    {
        layout(TWord)
        {
            Type = Word;
            LayoutFile = './src/NwTWord.docx';
        }
        layout(TRdlc)
        {
            Type = RDLC;
            LayoutFile = './src/NwTRdlc.rdl';
        }
    }

    trigger OnPreReport()
    begin
        Mode.Fire(1);
    end;

    var
        Mode: Codeunit "NW Mode";
}

// "NW Multi Rpt" with an OnInitReport.
report 97506 "NW Multi Init Rpt"
{
    UsageCategory = None;
    DefaultRenderingLayout = MWord;

    dataset
    {
        dataitem(Head; Integer)
        {
            column(N; Number) { }

            dataitem(Line; Integer)
            {
                DataItemLink = Number = field(Number);
                column(M; Number) { }
            }

            trigger OnPreDataItem()
            begin
                SetRange(Number, 1, 1);
            end;
        }
        dataitem(Tail; Integer)
        {
            column(T; Number) { }

            trigger OnPreDataItem()
            begin
                SetRange(Number, 1, 1);
            end;
        }
    }

    rendering
    {
        layout(MWord)
        {
            Type = Word;
            LayoutFile = './src/NwIWord.docx';
        }
        layout(MRdlc)
        {
            Type = RDLC;
            LayoutFile = './src/NwIRdlc.rdl';
        }
    }

    trigger OnInitReport()
    begin
    end;

    trigger OnPreReport()
    begin
        Mode.Fire(1);
    end;

    var
        Mode: Codeunit "NW Mode";
}

// One Word layout, one data item; one report extension adds an RDLC and an Excel layout ("SOW Ext Rpt").
report 97507 "NW Ext Rpt"
{
    UsageCategory = None;
    DefaultRenderingLayout = EWord;

    dataset
    {
        dataitem(Int; Integer)
        {
            column(N; Number) { }

            trigger OnPreDataItem()
            begin
                SetRange(Number, 1, 1);
            end;
        }
    }

    rendering
    {
        layout(EWord)
        {
            Type = Word;
            LayoutFile = './src/NwEWord.docx';
        }
    }

    trigger OnPreReport()
    begin
        Mode.Fire(1);
    end;

    var
        Mode: Codeunit "NW Mode";
}

reportextension 97508 "NW Ext Layouts" extends "NW Ext Rpt"
{
    rendering
    {
        layout(XRdlc)
        {
            Type = RDLC;
            LayoutFile = './src/NwXRdlc.rdl';
        }
        layout(XExcel)
        {
            Type = Excel;
            LayoutFile = './src/NwXExcel.xlsx';
        }
    }
}

// Like "NW Ext Rpt", whose one extension also adds a column.
report 97510 "NW Ext Col Rpt"
{
    UsageCategory = None;
    DefaultRenderingLayout = CWord;

    dataset
    {
        dataitem(Int; Integer)
        {
            column(N; Number) { }

            trigger OnPreDataItem()
            begin
                SetRange(Number, 1, 1);
            end;
        }
    }

    rendering
    {
        layout(CWord)
        {
            Type = Word;
            LayoutFile = './src/NwCWord.docx';
        }
    }

    trigger OnPreReport()
    begin
        Mode.Fire(1);
    end;

    var
        Mode: Codeunit "NW Mode";
}

reportextension 97511 "NW Ext Col Layouts" extends "NW Ext Col Rpt"
{
    dataset
    {
        add(Int)
        {
            column(Extra; Number) { }
        }
    }

    rendering
    {
        layout(CXRdlc)
        {
            Type = RDLC;
            LayoutFile = './src/NwCXRdlc.rdl';
        }
        layout(CXExcel)
        {
            Type = Excel;
            LayoutFile = './src/NwCXExcel.xlsx';
        }
    }
}

// One Word layout, one data item (the "SOW Word Rpt" cells).
report 97512 "NW Word Rpt"
{
    UsageCategory = None;
    DefaultRenderingLayout = Word;

    dataset
    {
        dataitem(Int; Integer)
        {
            column(N; Number) { }

            trigger OnPreDataItem()
            begin
                SetRange(Number, 1, 1);
            end;
        }
    }

    rendering
    {
        layout(Word)
        {
            Type = Word;
            LayoutFile = './src/NwWord.docx';
        }
    }

    trigger OnPreReport()
    begin
        Mode.Fire(1);
    end;

    var
        Mode: Codeunit "NW Mode";
}

codeunit 97513 "NW Statement"
{
    trigger OnRun()
    var
        Mode: Codeunit "NW Mode";
        TempB: Record "NW Row" temporary;
        OutS: OutStream;
    begin
        TempB.Data.CreateOutStream(OutS);
        Report.SaveAs(Mode.GetRep(), '', Mode.GetFmt(), OutS);
    end;
}

codeunit 97514 "NW Try"
{
    [TryFunction]
    procedure Save(Rep: Integer; Fmt: ReportFormat)
    var
        TempB: Record "NW Row" temporary;
        OutS: OutStream;
    begin
        TempB.Data.CreateOutStream(OutS);
        Report.SaveAs(Rep, '', Fmt, OutS);
    end;

    [TryFunction]
    procedure SaveByVariable(Fmt: ReportFormat)
    var
        Rep: Report "NW Multi Rpt";
        TempB: Record "NW Row" temporary;
        OutS: OutStream;
    begin
        TempB.Data.CreateOutStream(OutS);
        Rep.SaveAs('', Fmt, OutS);
    end;
}

// One call of a form (1 Boolean, 3 TryFunction, 4 asserterror, 5 Codeunit.Run after a Commit, 6 Codeunit.Run with the caller's
// row uncommitted, 7 TryFunction on a report variable); the text holds the answer, the last error and the rows left.
codeunit 97515 "NW Cells"
{
    procedure Cell(Rep: Integer; Site: Integer; Fmt: ReportFormat; Form: Integer) Result: Text
    var
        Mode: Codeunit "NW Mode";
        Try: Codeunit "NW Try";
        TempB: Record "NW Row" temporary;
        OutS: OutStream;
    begin
        Start();
        if Form = 5 then
            Commit();
        Mode.Set(Rep, Site, Fmt);
        ClearLastError();
        TempB.Data.CreateOutStream(OutS);
        case Form of
            1:
                if Report.SaveAs(Rep, '', Fmt, OutS) then
                    Result := 'true'
                else
                    Result := 'false';
            3:
                Result := Format(Try.Save(Rep, Fmt));
            4:
                begin
                    asserterror Report.SaveAs(Rep, '', Fmt, OutS);
                    Result := 'raised';
                end;
            5, 6:
                if Codeunit.Run(Codeunit::"NW Statement") then
                    Result := 'returned'
                else
                    Result := 'raised';
            7:
                Result := Format(Try.SaveByVariable(Fmt));
        end;
        exit(Result + ' ' + GetLastErrorCode() + '/' + GetLastErrorText() + ' ' + Rows());
    end;

    // The Boolean form, site 15 (an Insert into the other company, which exists first).
    procedure OtherCompanyCell(Rep: Integer; Fmt: ReportFormat): Text
    var
        Company: Record Company;
    begin
        if not Company.Get('Other Company') then begin
            Company.Name := 'Other Company';
            Company.Insert();
        end;
        Commit();
        exit(Cell(Rep, 115, Fmt, 1));
    end;

    // One call of a form (1 Boolean, 3 TryFunction, 4 asserterror) in a state of the caller's transaction (1 nothing written: DeleteAll,
    // Commit; 2 a row inserted and committed; 3 a row inserted and not committed; 4 two rows inserted and not committed; 5 one
    // row of another table inserted and not committed), then a later error in the test. The text holds the answer, the last error,
    // the rows after the call and the rows after the later error.
    procedure StateCell(Rep: Integer; Site: Integer; Fmt: ReportFormat; Form: Integer; State: Integer) Result: Text
    var
        Mode: Codeunit "NW Mode";
        Try: Codeunit "NW Try";
        Row: Record "NW Row";
        Trig: Record "NW Trig Row";
        TempB: Record "NW Row" temporary;
        OutS: OutStream;
    begin
        Row.DeleteAll();
        Commit();
        if State > 1 then begin
            if State = 5 then begin
                Trig.Init();
                Trig.Code := 'CALLER';
                Trig.Insert();
            end else begin
                Row.Init();
                Row.Code := 'CALLER';
                Row.Insert();
            end;
            if State = 2 then
                Commit();
            if State = 4 then begin
                Row.Code := 'CALLER2';
                Row.Insert();
            end;
        end;
        Mode.Set(Rep, Site, Fmt);
        ClearLastError();
        TempB.Data.CreateOutStream(OutS);
        case Form of
            1:
                if Report.SaveAs(Rep, '', Fmt, OutS) then
                    Result := 'true'
                else
                    Result := 'false';
            3:
                Result := Format(Try.Save(Rep, Fmt));
            4:
                begin
                    asserterror Report.SaveAs(Rep, '', Fmt, OutS);
                    Result := 'raised';
                end;
        end;
        Result += ' ' + GetLastErrorCode() + '/' + GetLastErrorText() + ' ' + Rows();
        asserterror Error('LATER');
        exit(Result + ' later ' + Rows());
    end;

    local procedure Start()
    var
        Row: Record "NW Row";
    begin
        Row.DeleteAll();
        Commit();
        Row.Init();
        Row.Code := 'CALLER';
        Row.Insert();
    end;

    local procedure Rows(): Text
    var
        Row: Record "NW Row";
    begin
        exit('caller=' + Format(Row.Get('CALLER')) + ' report=' + Format(Row.Get('REPORT')));
    end;
}

// Two report extensions, each adds a layout: not measured.
report 97516 "NW Two Ext Rpt"
{
    UsageCategory = None;
    DefaultRenderingLayout = TXWord;

    dataset
    {
        dataitem(Int; Integer)
        {
            column(N; Number) { }

            trigger OnPreDataItem()
            begin
                SetRange(Number, 1, 1);
            end;
        }
    }

    rendering
    {
        layout(TXWord)
        {
            Type = Word;
            LayoutFile = './src/NwTXWord.docx';
        }
    }

    trigger OnPreReport()
    begin
        Mode.Fire(1);
    end;

    var
        Mode: Codeunit "NW Mode";
}

reportextension 97517 "NW Two Ext One" extends "NW Two Ext Rpt"
{
    rendering
    {
        layout(X1Rdlc)
        {
            Type = RDLC;
            LayoutFile = './src/NwX1Rdlc.rdl';
        }
    }
}

reportextension 97518 "NW Two Ext Two" extends "NW Two Ext Rpt"
{
    rendering
    {
        layout(X2Excel)
        {
            Type = Excel;
            LayoutFile = './src/NwX2Excel.xlsx';
        }
    }
}
