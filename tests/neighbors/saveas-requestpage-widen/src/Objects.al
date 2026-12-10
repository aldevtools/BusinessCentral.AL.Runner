// The RunRequestPage shapes around a SaveAs that corpus pull request 1687 measures (issue 8486), and the neighbors it does not
// measure: the static form with a ReportHandler, from OnPostReport or followed by a trigger error, a SetupPrinters error that
// is not a literal Error or whose caller is not one the cells measure (main's answer, kept), a SaveAs inside the run of
// another SaveAs, and a RunRequestPage after a nested SaveAs returned.
table 97240 "NBW Row"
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

report 97241 "NBW Other Rpt"
{
    UsageCategory = None;
    ProcessingOnly = true;

    dataset
    {
        dataitem(Int; Integer)
        {
            trigger OnPreDataItem()
            begin
                SetRange(Number, 1, 1);
            end;
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(NoteCtl; Note) { ApplicationArea = All; Caption = 'Note'; }
            }
        }
    }

    procedure Mark()
    begin
        Note := 'used';
    end;

    var
        Note: Text[30];
}

// What the report triggers do. Kind 1: the variable's RunRequestPage. Kind 2: the static RunRequestPage. Kind 3: the static
// RunRequestPage, then Error('W2'). Kind 4: SaveAs of "NBW Inner Rpt", then the variable's RunRequestPage. Kind 5: SaveAs of
// "NBW Inner Rpt", whose OnPreReport runs the variable's RunRequestPage. Kind 6: the same SaveAs, whose OnPreReport runs the
// static RunRequestPage. The handler answers with OK (0), Error('W1') (1) or
// Cancel (2); the SetupPrinters subscriber raises Error('W3') while PrintersFail is set, or the TestField error of an empty
// field while PrintersTestField is set too. HandlerCalls counts the request page handler's calls.
codeunit 97242 "NBW Mode"
{
    SingleInstance = true;

    var
        Other: Report "NBW Other Rpt";
        Site: Integer;
        Kind: Integer;
        HandlerMode: Integer;
        PrintersFail: Boolean;
        PrintersTestField: Boolean;
        HandlerCalls: Integer;

    procedure Set(NewSite: Integer; NewKind: Integer; NewHandlerMode: Integer; NewPrintersFail: Boolean)
    begin
        Site := NewSite;
        Kind := NewKind;
        HandlerMode := NewHandlerMode;
        PrintersFail := NewPrintersFail;
        PrintersTestField := false;
        HandlerCalls := 0;
        Clear(Other);
        Other.Mark();
    end;

    procedure GetHandlerMode(): Integer
    begin
        exit(HandlerMode);
    end;

    procedure GetPrintersFail(): Boolean
    begin
        exit(PrintersFail);
    end;

    procedure SetPrintersTestField()
    begin
        PrintersTestField := true;
    end;

    procedure GetPrintersTestField(): Boolean
    begin
        exit(PrintersTestField);
    end;

    procedure CountHandler()
    begin
        HandlerCalls += 1;
    end;

    procedure GetHandlerCalls(): Integer
    begin
        exit(HandlerCalls);
    end;

    procedure RunStatic(): Text
    begin
        exit(Report.RunRequestPage(Report::"NBW Other Rpt"));
    end;

    // A TryFunction whose result is used, opened here, in a codeunit that is not a test codeunit.
    procedure CatchStatic(): Text
    begin
        if TryRunStatic() then
            exit('returned');
        exit('raised ' + GetLastErrorCode() + '/' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryRunStatic()
    var
        Params: Text;
    begin
        Params := RunStatic();
    end;

    procedure Fire(Where: Integer)
    var
        TempRow: Record "NBW Row" temporary;
        OutS: OutStream;
        Params: Text;
    begin
        if (Site <> Where) or (Kind = 0) then
            exit;
        case Kind of
            1:
                Params := Other.RunRequestPage();
            2:
                Params := Report.RunRequestPage(Report::"NBW Other Rpt");
            3:
                begin
                    Params := Report.RunRequestPage(Report::"NBW Other Rpt");
                    Error('W2');
                end;
            4:
                begin
                    TempRow.Data.CreateOutStream(OutS);
                    if not Report.SaveAs(Report::"NBW Inner Rpt", '', ReportFormat::Pdf, OutS) then
                        Error('inner SaveAs answered false');
                    Params := Other.RunRequestPage();
                end;
            5, 6:
                begin
                    TempRow.Data.CreateOutStream(OutS);
                    if Report.SaveAs(Report::"NBW Inner Rpt", '', ReportFormat::Pdf, OutS) then
                        Error('inner SaveAs answered true');
                    Error(GetLastErrorText());
                end;
        end;
    end;

    procedure FireInner()
    var
        Params: Text;
    begin
        case Kind of
            5:
                Params := Other.RunRequestPage();
            6:
                Params := Report.RunRequestPage(Report::"NBW Other Rpt");
        end;
    end;
}

codeunit 97243 "NBW Printers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SetupPrinters', '', false, false)]
    local procedure FailSetupPrinters(var Printers: Dictionary of [Text[250], JsonObject])
    var
        Mode: Codeunit "NBW Mode";
        TempRow: Record "NBW Row" temporary;
    begin
        if not Mode.GetPrintersFail() then
            exit;
        if Mode.GetPrintersTestField() then
            TempRow.TestField(Code);
        Error('W3');
    end;
}

report 97244 "NBW Word Rpt"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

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
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbwWord.docx';
        }
    }

    trigger OnPreReport()
    begin
        Mode.Fire(1);
    end;

    trigger OnPostReport()
    begin
        Mode.Fire(4);
    end;

    var
        Mode: Codeunit "NBW Mode";
}

// The report a trigger of "NBW Word Rpt" saves (kinds 4 and 5).
report 97245 "NBW Inner Rpt"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;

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
        layout(L)
        {
            Type = Word;
            LayoutFile = './src/NbwInner.docx';
        }
    }

    trigger OnPreReport()
    begin
        Mode.FireInner();
    end;

    var
        Mode: Codeunit "NBW Mode";
}

// The statement form: SaveAs as a statement inside Codeunit.Run.
codeunit 97247 "NBW Statement"
{
    trigger OnRun()
    var
        TempRow: Record "NBW Row" temporary;
        OutS: OutStream;
    begin
        TempRow.Data.CreateOutStream(OutS);
        Report.SaveAs(Report::"NBW Word Rpt", '', ReportFormat::Xml, OutS);
    end;
}

// The Codeunit.Run caller of the static RunRequestPage, as "RPT SaveAsReqPage Top Run" of the cells.
codeunit 97249 "NBW Top Run"
{
    trigger OnRun()
    var
        Mode: Codeunit "NBW Mode";
        Params: Text;
    begin
        Params := Mode.RunStatic();
    end;
}
