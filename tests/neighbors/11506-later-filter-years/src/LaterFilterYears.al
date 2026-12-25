// Neighbors of the filter text of a Date in 2039 to 2049 (issue 11506): the years around the two-digit window, the ways to
// set and to read the filter, a closing date, a DateTime, another language, a page, a query, and code in a report,
// which keeps the answer of main.
table 50100 "NB LFY Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Day; Date) { }
        field(3; Moment; DateTime) { }
        field(4; DayFilter; Date) { FieldClass = FlowFilter; }
        field(5; Output; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

page 50100 "NB LFY List"
{
    PageType = List;
    SourceTable = "NB LFY Row";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Day; Rec.Day) { ApplicationArea = All; }
            }
        }
    }
}

query 50100 "NB LFY Rows"
{
    elements
    {
        dataitem(Row; "NB LFY Row")
        {
            column(Id; Id) { }
            column(Day; Day) { }
        }
    }
}

codeunit 50101 "NB LFY Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Rec: Record "NB LFY Row";

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;

    local procedure TextOf(Day: Date): Text
    begin
        Rec.Reset();
        Rec.SetRange(Day, Day);
        exit(Rec.GetFilter(Day));
    end;

    // The filter text, set again, names the same days.
    local procedure CheckReadBack()
    var
        Again: Record "NB LFY Row";
    begin
        Again.SetFilter(Day, Rec.GetFilter(Day));
        Check(Again.GetView(false), Rec.GetView(false));
    end;

    [Test]
    procedure Text_2039()
    begin
        Check(TextOf(20390102D), '01/02/39');
        CheckReadBack();
    end;

    [Test]
    procedure Text_2040To2048()
    var
        Y: Integer;
    begin
        for Y := 2040 to 2048 do begin
            Check(TextOf(DMY2Date(2, 1, Y)), '01/02/' + Format(Y - 2000));
            CheckReadBack();
        end;
    end;

    [Test]
    procedure Text_2049()
    begin
        Check(TextOf(20491231D), '12/31/49');
        CheckReadBack();
    end;

    [Test]
    procedure SetFilterText_TwoDigitYear()
    begin
        Rec.SetFilter(Day, '01/02/45');
        Check(Rec.GetFilter(Day), '01/02/45');
        CheckReadBack();
    end;

    [Test]
    procedure SetFilterText_FourDigitYear()
    begin
        Rec.SetFilter(Day, '01/02/2045');
        Check(Rec.GetFilter(Day), '01/02/45');
    end;

    [Test]
    procedure SetFilterText_NoYear_WorkDate2041()
    var
        Saved: Date;
    begin
        Saved := WorkDate();
        WorkDate(20410615D);
        Rec.SetFilter(Day, '0201');
        WorkDate(Saved);
        Check(Rec.GetFilter(Day), '02/01/41');
    end;

    [Test]
    procedure Range_Across2049()
    begin
        Rec.SetRange(Day, 20390102D, 20500101D);
        Check(Rec.GetFilter(Day), '01/02/39..01/01/2050');
        CheckReadBack();
    end;

    [Test]
    procedure Operators()
    begin
        Rec.SetFilter(Day, '>=%1&<%2', 20400102D, 20490102D);
        Check(Rec.GetFilter(Day), '>=01/02/40&<01/02/49');
        Rec.SetFilter(Day, '%1|<>%2', 20400102D, 20490102D);
        Check(Rec.GetFilter(Day), '01/02/40|<>01/02/49');
        Rec.SetFilter(Day, '%1..', 20400102D);
        Check(Rec.GetFilter(Day), '01/02/40..');
    end;

    [Test]
    procedure GetFilters_Date()
    begin
        Rec.SetRange(Day, 20390102D, 20491231D);
        Check(Rec.GetFilters(), 'Day: 01/02/39..12/31/49');
    end;

    [Test]
    procedure FieldRef_GetFilter()
    var
        Ref: RecordRef;
    begin
        Rec.SetRange(Day, 20390102D, 20491231D);
        Ref.GetTable(Rec);
        Check(Ref.Field(2).GetFilter(), '01/02/39..12/31/49');
        Check(Ref.GetFilters(), 'Day: 01/02/39..12/31/49');
    end;

    [Test]
    procedure FlowFilter_GetFilter()
    begin
        Rec.SetRange(DayFilter, 0D, 20391231D);
        Check(Rec.GetFilter(DayFilter), '''''..12/31/39');
    end;

    [Test]
    procedure ClosingDate_RangeFromDay()
    begin
        Rec.SetRange(Day, 20391231D, ClosingDate(20391231D));
        Check(Rec.GetFilter(Day), '12/31/39..C12/31/39');
    end;

    [Test]
    procedure German_2039()
    var
        Saved: Integer;
        T: Text;
    begin
        Saved := GlobalLanguage();
        GlobalLanguage(1031);
        Rec.SetRange(Day, 20390102D, 20491231D);
        T := Rec.GetFilter(Day);
        GlobalLanguage(Saved);
        Check(T, '01/02/39..12/31/49');
    end;

    [Test]
    procedure TestPageFilter()
    var
        List: TestPage "NB LFY List";
    begin
        List.OpenView();
        List.Filter.SetFilter(Day, '01/02/39..12/31/49');
        Check(List.Filter.GetFilter(Day), '01/02/39..12/31/49');
        List.Close();
    end;

    [Test]
    procedure QueryFilter()
    var
        Rows: Query "NB LFY Rows";
    begin
        Rows.SetRange(Day, 20390102D, 20491231D);
        Check(Rows.GetFilter(Day), '01/02/39..12/31/49');
        Check(Rows.GetFilters(), 'Day: 01/02/39..12/31/49');
    end;
}

// The answers main gives too.
codeunit 50104 "NB LFY Same Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Rec: Record "NB LFY Row";

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;

    local procedure TextOf(Day: Date): Text
    begin
        Rec.Reset();
        Rec.SetRange(Day, Day);
        exit(Rec.GetFilter(Day));
    end;

    // The filter text, set again, names the same days.
    local procedure CheckReadBack()
    var
        Again: Record "NB LFY Row";
    begin
        Again.SetFilter(Day, Rec.GetFilter(Day));
        Check(Again.GetView(false), Rec.GetView(false));
    end;

    [Test]
    procedure Text_2038()
    begin
        Check(TextOf(20380102D), '01/02/38');
        CheckReadBack();
    end;

    [Test]
    procedure Text_2050()
    begin
        Check(TextOf(20500101D), '01/01/2050');
        CheckReadBack();
    end;

    [Test]
    procedure Text_1949()
    begin
        Check(TextOf(19490102D), '01/02/1949');
        CheckReadBack();
    end;

    [Test]
    procedure Text_1950()
    begin
        Check(TextOf(19500102D), '01/02/50');
        CheckReadBack();
    end;

    [Test]
    procedure GetView_Date()
    begin
        Rec.SetRange(Day, 20390102D, 20491231D);
        Check(Rec.GetView(false), 'VERSION(1) SORTING(Field1) WHERE(Field2=1(2039-01-02..2049-12-31))');
    end;

    [Test]
    procedure ClosingDate_2039()
    begin
        Check(TextOf(ClosingDate(20391231D)), 'C12/31/39');
    end;

    [Test]
    procedure DateTime_2039()
    begin
        Rec.SetRange(Moment, CreateDateTime(20390102D, 120000T));
        Check(Rec.GetFilter(Moment), '01/02/39 12:00 PM');
    end;
}

codeunit 50102 "NB LFY Log"
{
    SingleInstance = true;

    var
        Region: Text;
        Day: Date;
        Result: Text;

    procedure Start(NewRegion: Text; NewDay: Date)
    begin
        Region := NewRegion;
        Day := NewDay;
        Result := '';
    end;

    procedure GetRegion(): Text
    begin
        exit(Region);
    end;

    procedure SetResult(NewResult: Text)
    begin
        Result := NewResult;
    end;

    procedure Read()
    var
        Row: Record "NB LFY Row";
    begin
        Row.SetRange(Day, Day);
        Result := Row.GetFilter(Day);
    end;

    procedure GetResult(): Text
    begin
        exit(Result);
    end;
}

report 50100 "NB LFY Culture"
{
    UseRequestPage = false;
    dataset
    {
        dataitem(Loop; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }
        }
    }
    var
        Log: Codeunit "NB LFY Log";

    trigger OnPreReport()
    begin
        if Log.GetRegion() <> '' then
            CurrReport.FormatRegion := Log.GetRegion();
        Log.Read();
    end;

    procedure ReadNow()
    begin
        Log.Read();
    end;
}

report 50101 "NB LFY Init"
{
    UseRequestPage = false;
    FormatRegion = 'de-DE';
    dataset
    {
        dataitem(Loop; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }
        }
    }
    var
        Log: Codeunit "NB LFY Log";

    trigger OnInitReport()
    begin
        Log.Read();
    end;
}

report 50102 "NB LFY Run"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    FormatRegion = 'fr-FR';
    var
        Log: Codeunit "NB LFY Log";

    trigger OnPreReport()
    begin
        Log.Read();
    end;
}

report 50103 "NB LFY Page De"
{
    ProcessingOnly = true;
    FormatRegion = 'de-DE';
    dataset
    {
        dataitem(Item; "NB LFY Row")
        {
            RequestFilterFields = Day;

            trigger OnAfterGetRecord()
            begin
                Rows += 1;
            end;
        }
    }
    requestpage
    {
        trigger OnOpenPage()
        begin
            if Log.GetRegion() = 'open' then
                Log.Read();
        end;
    }
    var
        Log: Codeunit "NB LFY Log";
        Rows: Integer;

    trigger OnPostReport()
    begin
        Log.SetResult(Format(Rows));
    end;
}

report 50104 "NB LFY Page None"
{
    ProcessingOnly = true;
    dataset
    {
        dataitem(Item; "NB LFY Row")
        {
            RequestFilterFields = Day;
        }
    }
}

report 50105 "NB LFY Quiet"
{
    UseRequestPage = false;
    dataset
    {
        dataitem(Item; "NB LFY Row")
        {
            column(Id; Id) { }
        }
    }
}

codeunit 50105 "NB LFY Report Events"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SubstituteReport', '', false, false)]
    local procedure ReadInEvent(ReportId: Integer; RunMode: Option Normal,ParametersOnly,Execute,Print,SaveAs,RunModal; RequestPageXml: Text; RecordRef: RecordRef; var NewReportId: Integer)
    var
        Log: Codeunit "NB LFY Log";
    begin
        if Log.GetRegion() = 'substitute' then
            Log.Read();
    end;
}

// Code in a report, on its request page and in what a report call raises. Every test has the answer of main: the years 2039 to
// 2049 refuse. The expected texts are assumed, not measured, for code on a request page, in a handler or an event of the call,
// and in a report procedure without a run.
codeunit 50103 "NB LFY Report Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB LFY Log";

    local procedure CheckResult(Expected: Text)
    begin
        if Log.GetResult() <> Expected then
            Error('expected <%1>, got <%2>', Expected, Log.GetResult());
    end;

    local procedure CheckSaveAs(ReportNo: Integer; Region: Text; Day: Date; Expected: Text)
    var
        Holder: Record "NB LFY Row";
        OutStr: OutStream;
    begin
        Log.Start(Region, Day);
        Holder.Output.CreateOutStream(OutStr);
        Report.SaveAs(ReportNo, '', ReportFormat::Xml, OutStr);
        CheckResult(Expected);
    end;

    [Test]
    procedure SaveAs_NoRegion_2031()
    begin
        CheckSaveAs(Report::"NB LFY Culture", '', 20310305D, '03/05/31');
    end;

    [Test]
    procedure SaveAs_NoRegion_2039()
    begin
        CheckSaveAs(Report::"NB LFY Culture", '', 20390305D, '03/05/39');
    end;

    [Test]
    procedure SaveAs_De_2026()
    begin
        CheckSaveAs(Report::"NB LFY Culture", 'de-DE', 20260305D, '05.03.26');
    end;

    [Test]
    procedure SaveAs_De_2039()
    begin
        CheckSaveAs(Report::"NB LFY Culture", 'de-DE', 20390305D, '05.03.39');
    end;

    [Test]
    procedure Init_De_2039()
    begin
        CheckSaveAs(Report::"NB LFY Init", '', 20390305D, '03/05/39');
    end;

    [Test]
    procedure Run_Fr_2039()
    begin
        Log.Start('', 20390305D);
        Report.Run(Report::"NB LFY Run");
        CheckResult('05/03/39');
    end;

    [Test]
    procedure ReportProcedure_NoRun_2039()
    var
        Culture: Report "NB LFY Culture";
    begin
        Log.Start('', 20390305D);
        Culture.ReadNow();
        CheckResult('03/05/39');
    end;

    [Test]
    procedure SetTableView_De_2039()
    var
        Row: Record "NB LFY Row";
        PageDe: Report "NB LFY Page De";
        EntryNo: Integer;
    begin
        for EntryNo := 1 to 3 do begin
            Row.Id := EntryNo;
            Row.Day := 20390304D + EntryNo;
            Row.Insert();
        end;
        Commit();
        Log.Start('', 20390305D);
        Row.SetRange(Day, 20390305D);
        PageDe.SetTableView(Row);
        PageDe.UseRequestPage(false);
        PageDe.Run();
        CheckResult('1');
    end;

    [Test]
    [HandlerFunctions('DePageHandler')]
    procedure RunRequestPage_De_OnOpenPage_2039()
    begin
        Log.Start('open', 20390305D);
        if Report.RunRequestPage(Report::"NB LFY Page De") <> '' then;
        CheckResult('05.03.39');
    end;

    [Test]
    [HandlerFunctions('DePageHandler')]
    procedure RunRequestPage_De_Handler_2039()
    begin
        Log.Start('handler', 20390305D);
        if Report.RunRequestPage(Report::"NB LFY Page De") <> '' then;
        CheckResult('05.03.39');
    end;

    [Test]
    [HandlerFunctions('DePageHandler')]
    procedure RunRequestPage_De_PageFilter_2039()
    var
        Row: Record "NB LFY Row";
        PageDe: Report "NB LFY Page De";
    begin
        Log.Start('filter', 20390305D);
        Row.SetRange(Day, 20390305D);
        PageDe.SetTableView(Row);
        if PageDe.RunRequestPage() <> '' then;
        CheckResult('05.03.39');
    end;

    [Test]
    [HandlerFunctions('NonePageHandler')]
    procedure RunRequestPage_NoRegion_Parameters_2039()
    var
        Row: Record "NB LFY Row";
        PageNone: Report "NB LFY Page None";
        Parameters: Text;
    begin
        Row.SetRange(Day, 20390305D);
        PageNone.SetTableView(Row);
        Parameters := PageNone.RunRequestPage();
        if not Parameters.Contains('=1(2039-03-05)') then
            Error('got <%1>', Parameters);
    end;

    [Test]
    [HandlerFunctions('DeReportHandler')]
    procedure RunRequestPage_De_ReportHandler_2039()
    begin
        Log.Start('', 20390305D);
        if Report.RunRequestPage(Report::"NB LFY Page De") <> '' then;
        CheckResult('05.03.39');
    end;

    [Test]
    procedure Run_Subscriber_2039()
    begin
        Log.Start('substitute', 20390305D);
        Report.Run(Report::"NB LFY Quiet");
        CheckResult('03/05/39');
    end;

    [Test]
    procedure SetTableView_SaveAs_2039()
    var
        Row: Record "NB LFY Row";
        Quiet: Report "NB LFY Quiet";
        OutStr: OutStream;
    begin
        Row.SetRange(Day, 20390305D);
        Quiet.SetTableView(Row);
        Row.Output.CreateOutStream(OutStr);
        Quiet.SaveAs('', ReportFormat::Xml, OutStr);
    end;

    [ReportHandler]
    procedure DeReportHandler(var PageDe: Report "NB LFY Page De")
    begin
        Log.Read();
    end;

    [RequestPageHandler]
    procedure DePageHandler(var ViewPage: TestRequestPage "NB LFY Page De")
    begin
        case Log.GetRegion() of
            'handler':
                Log.Read();
            'filter':
                Log.SetResult(ViewPage.Item.GetFilter(Day));
        end;
        ViewPage.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure NonePageHandler(var ViewPage: TestRequestPage "NB LFY Page None")
    begin
        ViewPage.OK().Invoke();
    end;
}
