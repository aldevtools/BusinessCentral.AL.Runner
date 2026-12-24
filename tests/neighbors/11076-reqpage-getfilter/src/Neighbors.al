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

codeunit 79940 "NB Tests"
{
    Subtype = Test;

    var
        Seen: Text;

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
        Report1(Row);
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
