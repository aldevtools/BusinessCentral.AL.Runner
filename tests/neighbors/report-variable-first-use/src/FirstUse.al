// Shapes next to the measured first uses of a report variable through Language and FormatRegion: what the next method finds,
// what OnInitReport sees, and a region it sets that nobody measured.
table 50230 "LT RFU Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

codeunit 50230 "LT RFU Mode"
{
    SingleInstance = true;

    var
        Place: Text;
        Region: Text;
        Seen: Text;

    procedure Start(NewPlace: Text; NewRegion: Text)
    begin
        Place := NewPlace;
        Region := NewRegion;
        Seen := '';
    end;

    procedure Is(Value: Text): Boolean
    begin
        exit(Place = Value);
    end;

    procedure GetRegion(): Text
    begin
        exit(Region);
    end;

    procedure Note(Value: Text)
    begin
        Seen += Value + ';';
    end;

    procedure GetSeen(): Text
    begin
        exit(Seen);
    end;
}

report 50230 "LT RFU Data Rpt"
{
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "LT RFU Row")
        {
            DataItemTableView = sorting("Entry No.");
            column(EntryNo; "Entry No.") { }

            trigger OnAfterGetRecord()
            begin
                Mode.Note('row ' + Format("Entry No."));
            end;
        }
    }

    var
        Mode: Codeunit "LT RFU Mode";
        Amount: Integer;

    trigger OnInitReport()
    begin
        Amount := 5;
        Mode.Note('init');
        if Mode.Is('preview') then
            Mode.Note('preview ' + Format(CurrReport.Preview(), 0, 9));
        if Mode.Is('language then region') or Mode.Is('language, region, format') or Mode.Is('language then format') then
            CurrReport.Language := 1036;
        if Mode.Is('language then region') or Mode.Is('language, region, format') or Mode.Is('region') or Mode.Is('region then format') or Mode.Is('region then read') then
            CurrReport.FormatRegion := Mode.GetRegion();
        if Mode.Is('region then format') or Mode.Is('language, region, format') or Mode.Is('language then format') then
            Mode.Note(Format(1234.5) + ' ' + Format(20261225D));
        if Mode.Is('region then read') then
            Mode.Note(CurrReport.FormatRegion);
    end;

    trigger OnPreReport()
    begin
        Mode.Note('pre ' + Format(Amount));
    end;

    procedure SetAmount(NewAmount: Integer)
    begin
        Amount := NewAmount;
    end;

    procedure GetAmount(): Integer
    begin
        exit(Amount);
    end;
}

report 50233 "LT RFU Proc Rpt"
{
    ProcessingOnly = true;
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "LT RFU Row")
        {
            DataItemTableView = sorting("Entry No.");

            trigger OnAfterGetRecord()
            begin
                Mode.Note('row ' + Format("Entry No."));
            end;
        }
    }

    var
        Mode: Codeunit "LT RFU Mode";
        Amount: Integer;

    trigger OnInitReport()
    begin
        Amount := 5;
        Mode.Note('init');
        if Mode.Is('preview') then
            Mode.Note('preview ' + Format(CurrReport.Preview(), 0, 9));
        if Mode.Is('region') or Mode.Is('region then format') or Mode.Is('region then read') then
            CurrReport.FormatRegion := Mode.GetRegion();
        if Mode.Is('region then format') then
            Mode.Note(Format(1234.5) + ' ' + Format(20261225D));
        if Mode.Is('region then read') then
            Mode.Note(CurrReport.FormatRegion);
    end;

    trigger OnPreReport()
    begin
        Mode.Note('pre ' + Format(Amount));
        if Mode.Is('language in run') then
            CurrReport.Language := 1036;
        if Mode.Is('region in run') then
            CurrReport.FormatRegion := Mode.GetRegion();
    end;

    procedure SetAmount(NewAmount: Integer)
    begin
        Amount := NewAmount;
    end;

    procedure GetAmount(): Integer
    begin
        exit(Amount);
    end;
}

report 50231 "LT RFU Page Rpt"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(AmountField; Amount) { ApplicationArea = All; }
            }
        }

        trigger OnInit()
        begin
            Mode.Note('page init ' + Format(Amount));
            Amount += 1;
        end;
    }

    var
        Mode: Codeunit "LT RFU Mode";
        Amount: Integer;

    trigger OnInitReport()
    begin
        Amount := 5;
        Mode.Note('init');
    end;

    trigger OnPreReport()
    begin
        Mode.Note('pre ' + Format(Amount));
    end;

    procedure SetAmount(NewAmount: Integer)
    begin
        Amount := NewAmount;
    end;
}

report 50232 "LT RFU Quit Rpt"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(AmountField; Amount) { ApplicationArea = All; }
            }
        }
    }

    var
        Mode: Codeunit "LT RFU Mode";
        Amount: Integer;

    trigger OnInitReport()
    begin
        Mode.Note('init');
        CurrReport.Quit();
    end;

    trigger OnPreReport()
    begin
        Mode.Note('pre');
    end;
}

codeunit 50231 "LT RFU Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mode: Codeunit "LT RFU Mode";

    [Test]
    procedure SetLanguageThenProcedures()
    var
        Rpt: Report "LT RFU Data Rpt";
    begin
        SeedRows();
        Mode.Start('', '');
        Rpt.Language := 1033;
        Rpt.SetAmount(Rpt.GetAmount() + 2);
        AreEqual('init;', Mode.GetSeen(), 'seen');
        AreEqual('7', Format(Rpt.GetAmount()), 'amount');
    end;

    [Test]
    procedure ReadLanguageThenProcedureThenRun()
    var
        Rpt: Report "LT RFU Proc Rpt";
    begin
        SeedRows();
        Mode.Start('', '');
        AreEqual('-1', Format(Rpt.Language, 0, 9), 'language');
        Rpt.SetAmount(7);
        Rpt.Run();
        AreEqual('init;pre 7;row 1;row 2;', Mode.GetSeen(), 'seen');
    end;

    [Test]
    procedure ReadLanguageThenProcedureThenRun_RequestPageOnInit()
    var
        Rpt: Report "LT RFU Page Rpt";
    begin
        Mode.Start('', '');
        AreEqual('-1', Format(Rpt.Language, 0, 9), 'language');
        Rpt.SetAmount(7);
        Rpt.UseRequestPage(false);
        Rpt.Run();
        AreEqual('init;page init 5;pre 7;', Mode.GetSeen(), 'seen');
    end;

    [Test]
    procedure ProcedureThenRun_RequestPageOnInit()
    var
        Rpt: Report "LT RFU Page Rpt";
    begin
        Mode.Start('', '');
        Rpt.SetAmount(7);
        Rpt.UseRequestPage(false);
        Rpt.Run();
        AreEqual('init;page init 5;pre 7;', Mode.GetSeen(), 'seen');
    end;

    [Test]
    procedure ReadLanguageThenSetTableViewThenRun()
    var
        Row: Record "LT RFU Row";
        Rpt: Report "LT RFU Proc Rpt";
    begin
        SeedRows();
        Mode.Start('', '');
        AreEqual('-1', Format(Rpt.Language, 0, 9), 'language');
        Row.SetRange("Entry No.", 2);
        Rpt.SetTableView(Row);
        Rpt.Run();
        AreEqual('init;pre 5;row 2;', Mode.GetSeen(), 'seen');
    end;

    [Test]
    procedure ReadLanguageThenRunRequestPage_Quit()
    var
        Rpt: Report "LT RFU Quit Rpt";
    begin
        Mode.Start('', '');
        AreEqual('-1', Format(Rpt.Language, 0, 9), 'language');
        AreEqual('', Rpt.RunRequestPage(), 'parameters');
        AreEqual('init;', Mode.GetSeen(), 'seen');
    end;

    [Test]
    procedure RunModalThenReadLanguage()
    var
        Rpt: Report "LT RFU Proc Rpt";
    begin
        SeedRows();
        Mode.Start('', '');
        Rpt.RunModal();
        AreEqual('init;pre 5;row 1;row 2;', Mode.GetSeen(), 'seen run');
        AreEqual('-1', Format(Rpt.Language, 0, 9), 'language');
        AreEqual('init;pre 5;row 1;row 2;', Mode.GetSeen(), 'seen language');
    end;

    [Test]
    procedure RunModalThenReadLanguage_PreReportSetsIt()
    var
        Rpt: Report "LT RFU Proc Rpt";
    begin
        Mode.Start('language in run', '');
        Rpt.RunModal();
        AreEqual('1036', Format(Rpt.Language, 0, 9), 'language');
    end;

    [Test]
    procedure RunThenReadLanguage_PreReportSetsIt()
    var
        Rpt: Report "LT RFU Proc Rpt";
    begin
        Mode.Start('language in run', '');
        Rpt.Run();
        AreEqual('-1', Format(Rpt.Language, 0, 9), 'language');
    end;

    [Test]
    procedure RunModalThenReadRegion_PreReportSetsIt()
    var
        Rpt: Report "LT RFU Proc Rpt";
    begin
        Mode.Start('region in run', 'de-DE');
        Rpt.RunModal();
        AreEqual('de-DE', Rpt.FormatRegion, 'region');
    end;

    [Test]
    procedure ReadLanguageThenDefaultLayout()
    var
        Rpt: Report "LT RFU Page Rpt";
    begin
        Mode.Start('', '');
        AreEqual('-1', Format(Rpt.Language, 0, 9), 'language');
        AreEqual('None', Format(Rpt.DefaultLayout()), 'layout');
        AreEqual('init;', Mode.GetSeen(), 'seen');
    end;

    [Test]
    procedure SetLanguage_InitReadsPreview_SaveAs()
    var
        TempBlob: Codeunit "Temp Blob";
        Rpt: Report "LT RFU Data Rpt";
        OutS: OutStream;
    begin
        SeedRows();
        Mode.Start('preview', '');
        Rpt.Language := 1031;
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Rpt.SaveAs('', ReportFormat::Xml, OutS);
        AreEqual('init;preview false;pre 5;row 1;row 2;', Mode.GetSeen(), 'seen');
    end;

    [Test]
    procedure ReadRegion_InitSetsEnGB()
    var
        Rpt: Report "LT RFU Data Rpt";
    begin
        Mode.Start('region', 'en-GB');
        AreEqual('en-GB', Rpt.FormatRegion, 'region');
        AreEqual('init;', Mode.GetSeen(), 'seen');
    end;

    [Test]
    procedure ReadRegion_InitSetsEnGB_VariableSetsDeDE()
    var
        Rpt: Report "LT RFU Data Rpt";
    begin
        Mode.Start('region', 'en-GB');
        Rpt.FormatRegion := 'de-DE';
        AreEqual('de-DE', Rpt.FormatRegion, 'region');
    end;

    [Test]
    procedure ReadRegion_InitReadsItBack()
    var
        Rpt: Report "LT RFU Data Rpt";
    begin
        Mode.Start('region then read', 'de-DE');
        AreEqual('de-DE', Rpt.FormatRegion, 'region');
        AreEqual('init;de-DE;', Mode.GetSeen(), 'seen');
    end;

    [Test]
    procedure ReadRegion_InitSetsEnUS()
    var
        Rpt: Report "LT RFU Data Rpt";
    begin
        Mode.Start('region then read', 'en-US');
        AreEqual('en-US', Rpt.FormatRegion, 'region');
        AreEqual('init;;', Mode.GetSeen(), 'seen');
    end;

    [Test]
    procedure ReadLanguage_InitSetsEnUS_ThenRun()
    var
        Rpt: Report "LT RFU Proc Rpt";
    begin
        Mode.Start('region', 'en-US');
        AreEqual('-1', Format(Rpt.Language, 0, 9), 'language');
        Rpt.Run();
        AreEqual('init;pre 5;', CopyStr(Mode.GetSeen(), 1, 11), 'seen');
    end;

    [Test]
    procedure ReadRegion_InitSetsDeDE_ThenSaveAs()
    var
        TempBlob: Codeunit "Temp Blob";
        Rpt: Report "LT RFU Data Rpt";
        OutS: OutStream;
    begin
        SeedRows();
        Mode.Start('region', 'de-DE');
        AreEqual('de-DE', Rpt.FormatRegion, 'region');
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Rpt.SaveAs('', ReportFormat::Xml, OutS);
    end;

    [Test]
    procedure SetLanguage_InitSetsDeDE_ThenProcedure()
    var
        Rpt: Report "LT RFU Data Rpt";
    begin
        Mode.Start('region', 'de-DE');
        Rpt.Language := 1031;
        AreEqual('5', Format(Rpt.GetAmount()), 'amount');
    end;

    [Test]
    procedure ReadLanguage_InitSetsRegionThenFormats()
    var
        Rpt: Report "LT RFU Data Rpt";
    begin
        Mode.Start('region then format', 'de-DE');
        AreEqual('-1', Format(Rpt.Language, 0, 9), 'language');
        AreEqual('init;1.234,5 25.12.26;', Mode.GetSeen(), 'seen');
    end;

    [Test]
    procedure SetLanguage_InitSetsEnGBThenFormats()
    var
        Rpt: Report "LT RFU Data Rpt";
    begin
        Mode.Start('region then format', 'en-GB');
        Rpt.Language := 1031;
        AreEqual('1031', Format(Rpt.Language, 0, 9), 'language');
        AreEqual('init;1,234.5 25/12/26;', Mode.GetSeen(), 'seen');
    end;

    [Test]
    procedure SetLanguage_InitSetsUnknownRegion()
    var
        Rpt: Report "LT RFU Data Rpt";
    begin
        Mode.Start('region', 'zz-ZZ');
        asserterror Rpt.Language := 1031;
        AreEqual('An unsupported language was selected (''zz-ZZ'' - ''Requested culture is not supported by the current platform'').', GetLastErrorText(), 'error');
    end;

    [Test]
    procedure ReadLanguage_InitSetsNeutralRegion()
    var
        Rpt: Report "LT RFU Data Rpt";
    begin
        Mode.Start('region', 'de');
        asserterror Mode.Note(Format(Rpt.Language, 0, 9));
        AreEqual('An unsupported language was selected (''de'' - ''Requested culture is not supported by the current platform'').', GetLastErrorText(), 'error');
    end;

    [Test]
    procedure SetLanguage_InitSetsLanguageThenUnknownRegion()
    var
        Rpt: Report "LT RFU Data Rpt";
    begin
        Mode.Start('language then region', 'zz-ZZ');
        asserterror Rpt.Language := 1031;
        AreEqual('An unsupported language was selected (''zz-ZZ'' - ''Requested culture is not supported by the current platform'').', GetLastErrorText(), 'error');
    end;

    [Test]
    procedure ReadRegion_InitSetsLanguageThenEnGB()
    var
        Rpt: Report "LT RFU Data Rpt";
    begin
        Mode.Start('language then region', 'en-GB');
        AreEqual('en-GB', Rpt.FormatRegion, 'region');
        AreEqual('1036', Format(Rpt.Language, 0, 9), 'language');
    end;

    [Test]
    procedure ReadRegion_InitSetsBlankRegion()
    var
        Rpt: Report "LT RFU Data Rpt";
    begin
        Mode.Start('region', '');
        asserterror Mode.Note(Rpt.FormatRegion);
        AreEqual('Invalid language ID supplied: 0.', GetLastErrorText(), 'error');
    end;

    [Test]
    procedure ReadLanguage_InitSetsLanguageThenDeDEThenFormats()
    var
        Rpt: Report "LT RFU Data Rpt";
    begin
        Mode.Start('language, region, format', 'de-DE');
        AreEqual('1036', Format(Rpt.Language, 0, 9), 'language');
        AreEqual('init;1.234,5 25.12.26;', Mode.GetSeen(), 'seen');
    end;

    [Test]
    procedure SetRegion_InitSetsLanguageThenFormats()
    var
        Rpt: Report "LT RFU Data Rpt";
    begin
        Mode.Start('language then format', '');
        Rpt.FormatRegion := 'de-DE';
        AreEqual('de-DE', Rpt.FormatRegion, 'region');
        AreEqual('1036', Format(Rpt.Language, 0, 9), 'language');
        AreEqual('init;1,234.5 12/25/26;', Mode.GetSeen(), 'seen');
    end;

    local procedure SeedRows()
    var
        Row: Record "LT RFU Row";
    begin
        Row.DeleteAll(false);
        Row."Entry No." := 1;
        Row.Insert(false);
        Row."Entry No." := 2;
        Row.Insert(false);
    end;

    local procedure AreEqual(Want: Text; Got: Text; What: Text)
    begin
        if Want <> Got then
            Error('%1: want [%2] got [%3]', What, Want, Got);
    end;
}
