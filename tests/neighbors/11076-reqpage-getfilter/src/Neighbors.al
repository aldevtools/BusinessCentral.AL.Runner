enum 79940 "NB Mode"
{
    value(0; Alpha) { }
    value(1; Beta) { }
}

enum 79941 "NB Captioned Mode"
{
    value(0; Alpha) { Caption = 'First'; }
    value(1; Beta) { Caption = 'Second'; }
}

table 79940 "NB Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { }
        field(3; Kind; Option) { OptionMembers = A,B,C; }
        field(4; Named; Option) { OptionMembers = A,B,C; OptionCaption = 'Ay,Bee,Cee'; }
        field(5; Mode; Enum "NB Mode") { }
        field(6; Shown; Enum "NB Captioned Mode") { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

report 79940 "NB Plain"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "NB Row")
        {
            RequestFilterFields = Id, Flag, Kind, Named, Mode, Shown;
        }
    }
}

report 79941 "NB OnInit"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "NB Row")
        {
            RequestFilterFields = Id, Flag, Kind;
        }
    }

    trigger OnInitReport()
    begin
        Row.SetRange(Flag, true);
        Row.SetRange(Kind, Row.Kind::B);
    end;
}

report 79942 "NB OnOpen"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "NB Row")
        {
            RequestFilterFields = Id, Flag, Kind, Named, Mode, Shown;
        }
    }

    requestpage
    {
        trigger OnOpenPage()
        begin
            Row.SetRange(Flag, true);
            Row.SetRange(Named, Row.Named::B);
            Row.SetRange(Shown, Row.Shown::Beta);
            Row.SetFilter(Kind, '<>%1', Row.Kind::B);
            Row.SetFilter(Mode, '%1|%2', Row.Mode::Alpha, Row.Mode::Beta);
        end;
    }
}

report 79943 "NB Proc"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "NB Row")
        {
            RequestFilterFields = Id, Flag;
        }
    }

    procedure Narrow()
    begin
        Row.SetRange(Flag, false);
    end;
}

report 79944 "NB Proc Saved"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "NB Row")
        {
            RequestFilterFields = Id, Flag;
        }
    }

    requestpage
    {
        SaveValues = true;
    }

    procedure Narrow()
    begin
        Row.SetRange(Flag, false);
    end;
}

codeunit 79940 "NB Tests"
{
    Subtype = Test;

    var
        Seen: Text;
        Typed: Boolean;

    local procedure Report1(var Row: Record "NB Row")
    var
        Rpt: Report "NB Plain";
    begin
        Seen := '';
        Rpt.SetTableView(Row);
        Rpt.RunModal();
        Error('read %1', Seen);
    end;

    [Test]
    [HandlerFunctions('ReadAll')]
    procedure ViewRanges()
    var
        Row: Record "NB Row";
    begin
        Row.SetRange(Flag, true);
        Row.SetRange(Kind, Row.Kind::B);
        Row.SetRange(Named, Row.Named::B);
        Row.SetRange(Mode, Row.Mode::Beta);
        Row.SetRange(Shown, Row.Shown::Beta);
        Report1(Row);
    end;

    [Test]
    [HandlerFunctions('ReadAll')]
    procedure ViewNotEqual()
    var
        Row: Record "NB Row";
    begin
        Row.SetFilter(Flag, '<>%1', true);
        Row.SetFilter(Kind, '<>%1', Row.Kind::B);
        Row.SetFilter(Mode, '<>%1', Row.Mode::Beta);
        Report1(Row);
    end;

    [Test]
    [HandlerFunctions('ReadAll')]
    procedure ViewOtherGroup()
    var
        Row: Record "NB Row";
    begin
        Row.FilterGroup(2);
        Row.SetRange(Flag, true);
        Row.FilterGroup(0);
        Report1(Row);
    end;

    [Test]
    [HandlerFunctions('ReadInit')]
    procedure OnInitReportRanges()
    begin
        Seen := '';
        Report.RunModal(Report::"NB OnInit");
        Error('read %1', Seen);
    end;

    [Test]
    [HandlerFunctions('ReadOpen')]
    procedure OnOpenPageShapes()
    begin
        Seen := '';
        Report.RunModal(Report::"NB OnOpen");
        Error('read %1', Seen);
    end;

    [Test]
    [HandlerFunctions('HandlerWrites')]
    procedure HandlerSetFilter()
    begin
        Seen := '';
        Report.RunModal(Report::"NB Plain");
        Error('read %1', Seen);
    end;

    [Test]
    [HandlerFunctions('ReadAll')]
    procedure SecondRunForgetsFirst()
    var
        Row: Record "NB Row";
        Rpt: Report "NB Plain";
    begin
        Row.SetRange(Flag, false);
        Rpt.SetTableView(Row);
        Seen := '';
        Rpt.RunModal();
        Row.SetRange(Flag, true);
        Report1(Row);
    end;

    // A report that saves values keeps its procedure's filter on RunRequestPage as before.
    [Test]
    [HandlerFunctions('ReadSaved')]
    procedure SavingReportProcedureRunRequestPage()
    var
        Rpt: Report "NB Proc Saved";
    begin
        Seen := '';
        Rpt.Narrow();
        Rpt.RunRequestPage();
        Error('read %1', Seen);
    end;

    // What a handler typed, handed back as the parameters text of the next RunRequestPage.
    [Test]
    [HandlerFunctions('TypeThenRead')]
    procedure ParametersFromHandlerBoolean()
    var
        Params: Text;
    begin
        Seen := '';
        Typed := false;
        Params := Report.RunRequestPage(Report::"NB Plain");
        Report.RunRequestPage(Report::"NB Plain", Params);
        Error('read %1', Seen);
    end;

    [RequestPageHandler]
    procedure TypeThenRead(var Rpt: TestRequestPage "NB Plain")
    begin
        if not Typed then
            Rpt.Row.SetFilter(Flag, 'true')
        else
            Seen += '[' + Rpt.Row.GetFilter(Flag) + ']';
        Typed := true;
        Rpt.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure ReadProc(var Rpt: TestRequestPage "NB Proc")
    begin
        Seen += '[' + Rpt.Row.GetFilter(Flag) + ']';
        Rpt.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure ReadSaved(var Rpt: TestRequestPage "NB Proc Saved")
    begin
        Seen += '[' + Rpt.Row.GetFilter(Flag) + ']';
        Rpt.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('ReadAll')]
    procedure ViewFromSetView()
    var
        Row: Record "NB Row";
    begin
        Row.SetView('WHERE(Flag=CONST(true),Kind=CONST(B),Mode=CONST(Beta))');
        Report1(Row);
    end;

    [Test]
    [HandlerFunctions('ReadAll')]
    procedure ViewFromCopyFilters()
    var
        Source: Record "NB Row";
        Row: Record "NB Row";
    begin
        Source.SetRange(Flag, true);
        Source.SetRange(Kind, Source.Kind::B);
        Source.SetRange(Mode, Source.Mode::Beta);
        Row.CopyFilters(Source);
        Report1(Row);
    end;

    [Test]
    [HandlerFunctions('HandlerRewrites')]
    procedure HandlerSetFilterOverView()
    var
        Row: Record "NB Row";
    begin
        Row.SetRange(Flag, true);
        Row.SetRange(Kind, Row.Kind::B);
        Report1(Row);
    end;

    // A procedure writes over the SetTableView filter before RunRequestPage: main's answer. Last, as it is refused.
    [Test]
    [HandlerFunctions('ReadProc')]
    procedure ProcedureOverViewRunRequestPage()
    var
        Row: Record "NB Row";
        Rpt: Report "NB Proc";
    begin
        Seen := '';
        Row.SetRange(Flag, true);
        Rpt.SetTableView(Row);
        Rpt.Narrow();
        Rpt.RunRequestPage();
        Error('read %1', Seen);
    end;

    [RequestPageHandler]
    procedure ReadAll(var Rpt: TestRequestPage "NB Plain")
    begin
        Seen += '[' + Rpt.Row.GetFilter(Flag) + '][' + Rpt.Row.GetFilter(Kind) + '][' + Rpt.Row.GetFilter(Named) + '][' + Rpt.Row.GetFilter(Mode) + '][' + Rpt.Row.GetFilter(Shown) + ']';
        Rpt.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure ReadInit(var Rpt: TestRequestPage "NB OnInit")
    begin
        Seen += '[' + Rpt.Row.GetFilter(Flag) + '][' + Rpt.Row.GetFilter(Kind) + ']';
        Rpt.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure ReadOpen(var Rpt: TestRequestPage "NB OnOpen")
    begin
        Seen += '[' + Rpt.Row.GetFilter(Flag) + '][' + Rpt.Row.GetFilter(Kind) + '][' + Rpt.Row.GetFilter(Named) + '][' + Rpt.Row.GetFilter(Mode) + '][' + Rpt.Row.GetFilter(Shown) + ']';
        Rpt.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure HandlerWrites(var Rpt: TestRequestPage "NB Plain")
    begin
        Rpt.Row.SetFilter(Flag, 'true');
        Rpt.Row.SetFilter(Kind, 'B');
        Seen += '[' + Rpt.Row.GetFilter(Flag) + '][' + Rpt.Row.GetFilter(Kind) + ']';
        Rpt.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure HandlerRewrites(var Rpt: TestRequestPage "NB Plain")
    begin
        Rpt.Row.SetFilter(Flag, 'false');
        Rpt.Row.SetFilter(Kind, 'C');
        Seen += '[' + Rpt.Row.GetFilter(Flag) + '][' + Rpt.Row.GetFilter(Kind) + ']';
        Rpt.OK().Invoke();
    end;
}
