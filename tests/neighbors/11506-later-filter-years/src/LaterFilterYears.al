// Neighbors of the filter text of a Date in 2039 to 2049 (issue 11506): the years around the two-digit window, the ways to
// set and to read the filter, a closing date, a DateTime, another language, a page, a query, and a report with a format region.
table 50100 "NB LFY Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Day; Date) { }
        field(3; Moment; DateTime) { }
        field(4; DayFilter; Date) { FieldClass = FlowFilter; }
        field(5; Output; Blob) { }
        field(6; Amount; Decimal) { }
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
        FilterText: Text;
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

    procedure GetDay(): Date
    begin
        exit(Day);
    end;

    procedure SetText(NewText: Text)
    begin
        FilterText := NewText;
    end;

    procedure GetText(): Text
    begin
        exit(FilterText);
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
}

report 50102 "NB LFY Run"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    var
        Log: Codeunit "NB LFY Log";

    trigger OnPreReport()
    begin
        CurrReport.FormatRegion := Log.GetRegion();
        Log.Read();
    end;
}

report 50101 "NB LFY Init"
{
    UseRequestPage = false;
    FormatRegion = 'es-ES_tradnl';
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

codeunit 50103 "NB LFY Report Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB LFY Log";

    local procedure Check(Region: Text; Day: Date; Expected: Text)
    var
        Holder: Record "NB LFY Row";
        OutStr: OutStream;
    begin
        Log.Start(Region, Day);
        Holder.Output.CreateOutStream(OutStr);
        Report.SaveAs(Report::"NB LFY Culture", '', ReportFormat::Xml, OutStr);
        if Log.GetResult() <> Expected then
            Error('expected <%1>, got <%2>', Expected, Log.GetResult());
    end;

    local procedure CheckRun(Region: Text; Day: Date; Expected: Text)
    begin
        Log.Start(Region, Day);
        Report.Run(Report::"NB LFY Run");
        if Log.GetResult() <> Expected then
            Error('expected <%1>, got <%2>', Expected, Log.GetResult());
    end;

    local procedure CheckInit(Day: Date; Expected: Text)
    var
        Holder: Record "NB LFY Row";
        OutStr: OutStream;
    begin
        Log.Start('', Day);
        Holder.Output.CreateOutStream(OutStr);
        Report.SaveAs(Report::"NB LFY Init", '', ReportFormat::Xml, OutStr);
        if Log.GetResult() <> Expected then
            Error('expected <%1>, got <%2>', Expected, Log.GetResult());
    end;

    [Test]
    procedure Region_De_2031()
    begin
        Check('de-DE', 20310305D, '05.03.31');
    end;

    [Test]
    procedure Region_De_2039()
    begin
        Check('de-DE', 20390305D, '05.03.39');
    end;

    [Test]
    procedure Region_Se_2049()
    begin
        Check('sv-SE', 20490305D, '49-03-05');
    end;

    [Test]
    procedure NoRegion_2039()
    begin
        Check('', 20390305D, '03/05/39');
    end;

    [Test]
    procedure Region_De_Run_2045()
    begin
        CheckRun('de-DE', 20450305D, '05.03.45');
    end;
}

// Refused on main and here. The expected texts are BC's.
codeunit 50106 "NB LFY Refused Report Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB LFY Log";

    local procedure Check(Region: Text; Day: Date; Expected: Text)
    var
        Holder: Record "NB LFY Row";
        OutStr: OutStream;
    begin
        Log.Start(Region, Day);
        Holder.Output.CreateOutStream(OutStr);
        Report.SaveAs(Report::"NB LFY Culture", '', ReportFormat::Xml, OutStr);
        if Log.GetResult() <> Expected then
            Error('expected <%1>, got <%2>', Expected, Log.GetResult());
    end;

    local procedure CheckRun(Region: Text; Day: Date; Expected: Text)
    begin
        Log.Start(Region, Day);
        Report.Run(Report::"NB LFY Run");
        if Log.GetResult() <> Expected then
            Error('expected <%1>, got <%2>', Expected, Log.GetResult());
    end;

    local procedure CheckInit(Day: Date; Expected: Text)
    var
        Holder: Record "NB LFY Row";
        OutStr: OutStream;
    begin
        Log.Start('', Day);
        Holder.Output.CreateOutStream(OutStr);
        Report.SaveAs(Report::"NB LFY Init", '', ReportFormat::Xml, OutStr);
        if Log.GetResult() <> Expected then
            Error('expected <%1>, got <%2>', Expected, Log.GetResult());
    end;

    [Test]
    procedure Region_De_ClosingDate2039()
    begin
        Check('de-DE', ClosingDate(20390305D), 'C05.03.39');
    end;

    [Test]
    procedure UnpinnedRegion_Run_2039()
    begin
        CheckRun('pl-PL', 20390305D, '05.03.39');
    end;

    [Test]
    procedure UnpinnedRegion_Init_2039()
    begin
        CheckInit(20390305D, '03/05/39');
    end;
}

// The answers main gives too.
codeunit 50105 "NB LFY Same Report Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB LFY Log";

    local procedure Check(Region: Text; Day: Date; Expected: Text)
    var
        Holder: Record "NB LFY Row";
        OutStr: OutStream;
    begin
        Log.Start(Region, Day);
        Holder.Output.CreateOutStream(OutStr);
        Report.SaveAs(Report::"NB LFY Culture", '', ReportFormat::Xml, OutStr);
        if Log.GetResult() <> Expected then
            Error('expected <%1>, got <%2>', Expected, Log.GetResult());
    end;

    local procedure CheckRun(Region: Text; Day: Date; Expected: Text)
    begin
        Log.Start(Region, Day);
        Report.Run(Report::"NB LFY Run");
        if Log.GetResult() <> Expected then
            Error('expected <%1>, got <%2>', Expected, Log.GetResult());
    end;

    local procedure CheckInit(Day: Date; Expected: Text)
    var
        Holder: Record "NB LFY Row";
        OutStr: OutStream;
    begin
        Log.Start('', Day);
        Holder.Output.CreateOutStream(OutStr);
        Report.SaveAs(Report::"NB LFY Init", '', ReportFormat::Xml, OutStr);
        if Log.GetResult() <> Expected then
            Error('expected <%1>, got <%2>', Expected, Log.GetResult());
    end;

    [Test]
    procedure Region_De_2026()
    begin
        Check('de-DE', 20260305D, '05.03.26');
    end;

    [Test]
    procedure Region_De_2030()
    begin
        Check('de-DE', 20300305D, '05.03.30');
    end;

    // A region the runner has no pin for: main's answer stays (en-US for 2031 to 2038), which is not BC's.
    [Test]
    procedure UnpinnedRegion_Run_2031()
    begin
        CheckRun('pl-PL', 20310305D, '05.03.31');
    end;

    // OnInitReport runs before the property's region is in force. For a region the runner has no pin for there, its Format refuses;
    // the filter text of 2031 to 2038 does not.
    [Test]
    procedure UnpinnedRegion_Init_2031()
    begin
        CheckInit(20310305D, '03/05/31');
    end;
}

report 50103 "NB LFY View De"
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
    var
        Log: Codeunit "NB LFY Log";
        Rows: Integer;

    trigger OnPostReport()
    begin
        Log.SetResult(Format(Rows));
    end;
}

report 50104 "NB LFY View Fr"
{
    ProcessingOnly = true;
    FormatRegion = 'fr-FR';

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
    var
        Log: Codeunit "NB LFY Log";
        Rows: Integer;

    trigger OnPostReport()
    begin
        Log.SetResult(Format(Rows));
    end;
}

report 50105 "NB LFY View None"
{
    ProcessingOnly = true;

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
    var
        Log: Codeunit "NB LFY Log";
        Rows: Integer;

    trigger OnPostReport()
    begin
        Log.SetResult(Format(Rows));
    end;
}

// A filter the caller gives a report, the request page and its parameters.
codeunit 50107 "NB LFY View Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB LFY Log";
        PageText: Text;

    local procedure InsertRows(Day: Date)
    var
        Row: Record "NB LFY Row";
        EntryNo: Integer;
    begin
        Row.DeleteAll();
        for EntryNo := 1 to 3 do begin
            Row.Init();
            Row.Id := EntryNo;
            Row.Day := Day + EntryNo - 1;
            Row.Amount := EntryNo + 0.5;
            Row.Moment := CreateDateTime(Row.Day, 120000T);
            Row.Insert();
        end;
        Commit();
        Log.Start('', Day);
    end;

    local procedure CheckRows(var Row: Record "NB LFY Row"; Expected: Text)
    var
        ViewDe: Report "NB LFY View De";
    begin
        ViewDe.SetTableView(Row);
        ViewDe.UseRequestPage(false);
        ViewDe.Run();
        CheckResult(Expected);
    end;

    local procedure CheckResult(Expected: Text)
    begin
        if Log.GetResult() <> Expected then
            Error('expected <%1>, got <%2>', Expected, Log.GetResult());
    end;

    local procedure CheckText(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;

    local procedure CheckDay(Day: Date)
    var
        Row: Record "NB LFY Row";
    begin
        InsertRows(Day);
        Row.SetRange(Day, Day);
        CheckRows(Row, '1');
    end;

    [Test]
    procedure SetTableView_De_Integer()
    var
        Row: Record "NB LFY Row";
    begin
        InsertRows(20260305D);
        Row.SetRange(Id, 2, 3);
        CheckRows(Row, '2');
    end;

    [Test]
    procedure SetTableView_De_Decimal()
    var
        Row: Record "NB LFY Row";
    begin
        InsertRows(20260305D);
        Row.SetRange(Amount, 2.5);
        CheckRows(Row, '1');
    end;

    [Test]
    procedure SetTableView_De_DateTime()
    var
        Row: Record "NB LFY Row";
    begin
        InsertRows(20260305D);
        Row.SetRange(Moment, CreateDateTime(20260306D, 120000T));
        CheckRows(Row, '1');
    end;

    [Test]
    procedure SetTableView_De_2026()
    begin
        CheckDay(20260305D);
    end;

    [Test]
    procedure SetTableView_De_2031()
    begin
        CheckDay(20310305D);
    end;

    [Test]
    [HandlerFunctions('NonePageHandler')]
    procedure Parameters_ReadAgain_2026()
    begin
        CheckParameters(20260305D);
    end;

    [Test]
    [HandlerFunctions('DePageHandler')]
    procedure Parameters_De_ReadAgain_2031()
    var
        Row: Record "NB LFY Row";
        ViewDe: Report "NB LFY View De";
    begin
        InsertRows(20310305D);
        Row.SetRange(Day, 20310305D);
        ViewDe.SetTableView(Row);
        Report.Execute(Report::"NB LFY View De", ViewDe.RunRequestPage());
        CheckResult('1');
        CheckText(PageText, '05.03.31');
    end;

    [Test]
    [HandlerFunctions('FrPageHandler')]
    procedure RequestPage_Fr_2031()
    var
        Row: Record "NB LFY Row";
        ViewFr: Report "NB LFY View Fr";
    begin
        InsertRows(20310305D);
        Row.SetRange(Day, 20310305D);
        ViewFr.SetTableView(Row);
        if ViewFr.RunRequestPage() <> '' then;
        CheckText(PageText, '05/03/31');
    end;

    [Test]
    procedure SetTableView_De_2039()
    begin
        CheckDay(20390305D);
    end;

    local procedure CheckParameters(Day: Date)
    var
        Row: Record "NB LFY Row";
        ViewNone: Report "NB LFY View None";
        Parameters: Text;
    begin
        InsertRows(Day);
        Row.SetRange(Day, Day);
        ViewNone.SetTableView(Row);
        Parameters := ViewNone.RunRequestPage();
        if not Parameters.Contains('=1(' + Format(Day, 0, 9) + ')') then
            Error('got <%1>', Parameters);
        Report.Execute(Report::"NB LFY View None", Parameters);
        CheckResult('1');
    end;

    [Test]
    [HandlerFunctions('NonePageHandler')]
    procedure Parameters_ReadAgain_2039()
    begin
        CheckParameters(20390305D);
    end;

    [RequestPageHandler]
    procedure NonePageHandler(var ViewPage: TestRequestPage "NB LFY View None")
    begin
        ViewPage.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure DePageHandler(var ViewPage: TestRequestPage "NB LFY View De")
    begin
        PageText := ViewPage.Item.GetFilter(Day);
        ViewPage.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure FrPageHandler(var ViewPage: TestRequestPage "NB LFY View Fr")
    begin
        PageText := ViewPage.Item.GetFilter(Day);
        ViewPage.OK().Invoke();
    end;
}

report 50107 "NB LFY View Pl"
{
    FormatRegion = 'pl-PL';
    ProcessingOnly = true;
    dataset
    {
        dataitem(Item; "NB LFY Row") { RequestFilterFields = Day; }
    }
}

// The request page of a report with a region, opened by RunRequestPage: main's texts that stay. They are not BC's.
codeunit 50109 "NB LFY Page Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        PageText: Text;
        GiveBack: Boolean;

    local procedure ShowPl(Day: Date)
    var
        Row: Record "NB LFY Row";
        ViewPl: Report "NB LFY View Pl";
    begin
        Commit();
        Row.SetRange(Day, Day);
        ViewPl.SetTableView(Row);
        if ViewPl.RunRequestPage() <> '' then;
    end;

    local procedure ShowFr(FirstDay: Date; LastDay: Date): Text
    var
        Row: Record "NB LFY Row";
        ViewFr: Report "NB LFY View Fr";
    begin
        Commit();
        Row.SetRange(Day, FirstDay, LastDay);
        ViewFr.SetTableView(Row);
        exit(ViewFr.RunRequestPage());
    end;

    local procedure CheckText(Expected: Text)
    begin
        if PageText <> Expected then
            Error('expected <%1>, got <%2>', Expected, PageText);
    end;

    [Test]
    [HandlerFunctions('PlPageHandler')]
    procedure UnpinnedRegion_Page_2026()
    begin
        ShowPl(20260305D);
        CheckText('05.03.26');
    end;

    [Test]
    [HandlerFunctions('PlPageHandler')]
    procedure UnpinnedRegion_Page_2031()
    begin
        ShowPl(20310305D);
        CheckText('05.03.31');
    end;

    [Test]
    [HandlerFunctions('FrPageHandler')]
    procedure ClosingDate_Page_Fr_2026()
    begin
        ShowFr(ClosingDate(20260305D), ClosingDate(20260305D));
        CheckText('C05/03/26');
    end;

    [Test]
    [HandlerFunctions('FrPageHandler')]
    procedure ClosingDate_Page_Fr_2039()
    begin
        ShowFr(ClosingDate(20390305D), ClosingDate(20390305D));
        CheckText('C05/03/39');
    end;

    [Test]
    [HandlerFunctions('FrPageHandler')]
    procedure GivenBack_Page_Fr_Range()
    begin
        GiveBack := true;
        if not ShowFr(20310305D, 20310415D).Contains('=1(2031-03-05..2031-04-15)') then
            Error('another range');
    end;

    [Test]
    [HandlerFunctions('PlPageHandler')]
    procedure UnpinnedRegion_Page_2039()
    begin
        ShowPl(20390305D);
        CheckText('05.03.39');
    end;

    [RequestPageHandler]
    procedure PlPageHandler(var ViewPage: TestRequestPage "NB LFY View Pl")
    begin
        PageText := ViewPage.Item.GetFilter(Day);
        ViewPage.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure FrPageHandler(var ViewPage: TestRequestPage "NB LFY View Fr")
    begin
        PageText := ViewPage.Item.GetFilter(Day);
        if GiveBack then
            ViewPage.Item.SetFilter(Day, PageText);
        ViewPage.OK().Invoke();
    end;
}

report 50106 "NB LFY Reader"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    var
        Log: Codeunit "NB LFY Log";

    trigger OnPreReport()
    var
        Row: Record "NB LFY Row";
    begin
        CurrReport.FormatRegion := Log.GetRegion();
        Row.SetFilter(Day, Log.GetText());
        if Row.GetRangeMin(Day) = Log.GetDay() then
            Log.SetResult('same day')
        else
            Log.SetResult('another day');
    end;
}

// A date text read inside a report with a region.
codeunit 50108 "NB LFY Reading Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB LFY Log";

    local procedure Check(Region: Text; FilterText: Text; Day: Date)
    begin
        Log.Start(Region, Day);
        Log.SetText(FilterText);
        Report.Run(Report::"NB LFY Reader");
        if Log.GetResult() <> 'same day' then
            Error(Log.GetResult());
    end;

    [Test]
    procedure Us_RegionText()
    begin
        Check('en-US', '03/05/31', 20310305D);
    end;

    [Test]
    procedure De_WorkDateLetter()
    begin
        Check('de-DE', 'w', WorkDate());
    end;

    [Test]
    procedure De_IsoText()
    begin
        Check('de-DE', '2031-03-05', 20310305D);
    end;

    [Test]
    procedure Fr_RegionText()
    begin
        Check('fr-FR', '05/03/31', 20310305D);
    end;

    [Test]
    procedure Ja_RegionText_FirstPartAMonth()
    begin
        Check('ja-JP', '10/03/05', 20100305D);
    end;

    [Test]
    procedure De_RegionText()
    begin
        Check('de-DE', '05.03.31', 20310305D);
    end;

    [Test]
    procedure De_RegionText_DayAbove12()
    begin
        Check('de-DE', '15.03.31', 20310315D);
    end;
}
