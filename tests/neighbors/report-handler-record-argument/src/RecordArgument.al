codeunit 95281 "RHR Log"
{
    SingleInstance = true;

    var
        Text: TextBuilder;

    procedure Add(Entry: Text)
    begin
        Text.Append(Entry + ';');
    end;

    procedure Take() Result: Text
    begin
        Result := Text.ToText();
        Text.Clear();
    end;
}

table 95290 "RHR Rec Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 95291 "RHR Rec Other"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

report 95290 "RHR Rec Page"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "RHR Rec Row")
        {
            column(Id; Id) { }

            trigger OnPreDataItem()
            begin
                Log.Add('predata [' + Row.GetFilters() + '] ' + Format(Row.Count()));
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('row ' + Format(Row.Id));
            end;
        }
    }

    requestpage
    {
        trigger OnInit()
        begin
            Log.Add('rp.init');
        end;
    }

    trigger OnInitReport()
    begin
        Log.Add('init');
    end;

    trigger OnPreReport()
    begin
        Log.Add('pre [' + Row.GetFilters() + ']');
    end;

    trigger OnPostReport()
    begin
        Log.Add('post');
    end;

    var
        Log: Codeunit "RHR Log";
}

report 95291 "RHR Rec NoPage"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "RHR Rec Row")
        {
            column(Id; Id) { }

            trigger OnPreDataItem()
            begin
                Log.Add('predata [' + Row.GetFilters() + '] ' + Format(Row.Count()));
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('row ' + Format(Row.Id));
            end;
        }
    }

    trigger OnInitReport()
    begin
        Log.Add('init');
    end;

    trigger OnPreReport()
    begin
        Log.Add('pre [' + Row.GetFilters() + ']');
    end;

    trigger OnPostReport()
    begin
        Log.Add('post');
    end;

    var
        Log: Codeunit "RHR Log";
}

report 95292 "RHR Rec ProcPage"
{
    UsageCategory = None;
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "RHR Rec Row")
        {
            trigger OnPreDataItem()
            begin
                Log.Add('predata [' + Row.GetFilters() + '] ' + Format(Row.Count()));
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('row ' + Format(Row.Id));
            end;
        }
    }

    requestpage
    {
        trigger OnInit()
        begin
            Log.Add('rp.init');
        end;
    }

    trigger OnInitReport()
    begin
        Log.Add('init');
    end;

    trigger OnPreReport()
    begin
        Log.Add('pre [' + Row.GetFilters() + ']');
    end;

    trigger OnPostReport()
    begin
        Log.Add('post');
    end;

    var
        Log: Codeunit "RHR Log";
}

report 95293 "RHR Rec ProcNoPage"
{
    UsageCategory = None;
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "RHR Rec Row")
        {
            trigger OnPreDataItem()
            begin
                Log.Add('predata [' + Row.GetFilters() + '] ' + Format(Row.Count()));
            end;

            trigger OnAfterGetRecord()
            begin
                Log.Add('row ' + Format(Row.Id));
            end;
        }
    }

    trigger OnInitReport()
    begin
        Log.Add('init');
    end;

    trigger OnPreReport()
    begin
        Log.Add('pre [' + Row.GetFilters() + ']');
    end;

    trigger OnPostReport()
    begin
        Log.Add('post');
    end;

    var
        Log: Codeunit "RHR Log";
}

codeunit 95290 "RHR Handler Record Arg Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHR Probe Assert";
        Log: Codeunit "RHR Log";

    // Three rows; Row is filtered to the second one.
    local procedure Start(var Row: Record "RHR Rec Row")
    var
        I: Integer;
        Discard: Text;
    begin
        Row.Reset();
        Row.DeleteAll();
        for I := 1 to 3 do begin
            Row.Id := I;
            Row.Insert();
        end;
        // Report.Run and RunModal stop the transaction when the rows are still uncommitted.
        Commit();
        Row.SetRange(Id, 2);
        Discard := Log.Take();
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunDropsTheFilterOfTheRecord()
    var
        Row: Record "RHR Rec Row";
    begin
        Start(Row);
        Report.Run(Report::"RHR Rec Page", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata [] 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    // A record without a view changes nothing by being applied: main's answer, and no mark.
    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunWithAnUnfilteredRecordRunsAsBefore()
    var
        Row: Record "RHR Rec Row";
    begin
        Start(Row);
        Row.Reset();
        Report.Run(Report::"RHR Rec Page", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata [] 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    // A key alone is a view: dropped, with the mark.
    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunDropsTheSortDirectionOfTheRecord()
    var
        Row: Record "RHR Rec Row";
    begin
        Start(Row);
        Row.Reset();
        Row.Ascending(false);
        Report.Run(Report::"RHR Rec Page", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata [] 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunModalWithoutWindowDropsTheFilterOfTheRecord()
    var
        Row: Record "RHR Rec Row";
    begin
        Start(Row);
        Report.RunModal(Report::"RHR Rec Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata [] 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunModalDropsTheFilterOfAVariantRecord()
    var
        Row: Record "RHR Rec Row";
        V: Variant;
    begin
        Start(Row);
        V := Row;
        Report.RunModal(Report::"RHR Rec Page", true, false, V);
        Assert.AreEqual('init;rp.init;H;pre [];predata [] 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunWithoutWindowDropsTheFilterOfAVariantRecordRef()
    var
        Row: Record "RHR Rec Row";
        Ref: RecordRef;
        V: Variant;
    begin
        Start(Row);
        Ref.GetTable(Row);
        V := Ref;
        Report.Run(Report::"RHR Rec Page", false, false, V);
        Assert.AreEqual('init;rp.init;H;pre [];predata [] 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunModalTakesARecordOfAnotherTable()
    var
        Row: Record "RHR Rec Row";
        Other: Record "RHR Rec Other";
    begin
        Start(Row);
        Other.Id := 1;
        Report.RunModal(Report::"RHR Rec Page", true, false, Other);
        Assert.AreEqual('init;rp.init;H;pre [];predata [] 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunModalWithoutWindowTakesARecordOfAnotherTable()
    var
        Row: Record "RHR Rec Row";
        Other: Record "RHR Rec Other";
    begin
        Start(Row);
        Other.Id := 1;
        Report.RunModal(Report::"RHR Rec Page", false, false, Other);
        Assert.AreEqual('init;rp.init;H;pre [];predata [] 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandleNoPage')]
    procedure DatasetReportWithoutRequestPageDropsTheFilter()
    var
        Row: Record "RHR Rec Row";
    begin
        Start(Row);
        Report.RunModal(Report::"RHR Rec NoPage", false, false, Row);
        Assert.AreEqual('init;H;pre [];predata [] 3;row 1;row 2;row 3;post;saved;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandleProcPage')]
    procedure ProcessingOnlyWithRequestPageDropsTheFilter()
    var
        Row: Record "RHR Rec Row";
    begin
        Start(Row);
        Report.Run(Report::"RHR Rec ProcPage", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata [] 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandleProcPage')]
    procedure ProcessingOnlyWithoutWindowIsNotHandedOverAndKeepsTheFilter()
    var
        Row: Record "RHR Rec Row";
    begin
        Start(Row);
        Report.RunModal(Report::"RHR Rec ProcPage", false, false, Row);
        Assert.AreEqual('init;rp.init;pre [Id: 2];predata [Id: 2] 1;row 2;post;', Log.Take(), 'run without the window');
        // The same report with its window goes to the handler, which also proves the handler was bound.
        Report.RunModal(Report::"RHR Rec ProcPage", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata [] 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandleProcNoPage')]
    procedure ProcessingOnlyWithoutRequestPageOrWindowKeepsTheFilter()
    var
        Row: Record "RHR Rec Row";
    begin
        Start(Row);
        Report.RunModal(Report::"RHR Rec ProcNoPage", false, false, Row);
        Assert.AreEqual('init;pre [Id: 2];predata [Id: 2] 1;row 2;post;', Log.Take(), 'run without the window');
        Report.RunModal(Report::"RHR Rec ProcNoPage", true, false, Row);
        Assert.AreEqual('init;H;pre [];predata [] 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandleProcNoPage')]
    procedure ProcessingOnlyWithoutWindowRejectsARecordOfAnotherTable()
    var
        Row: Record "RHR Rec Row";
        Other: Record "RHR Rec Other";
        Discard: Text;
    begin
        Start(Row);
        Other.Id := 1;
        asserterror Report.RunModal(Report::"RHR Rec ProcNoPage", false, false, Other);
        Assert.ExpectedError('The RHR Rec ProcNoPage report does not have a DataItem that uses the table (Table 95291 RHR Rec Other) specified in the function SetTableView.');
        Discard := Log.Take();
        Report.RunModal(Report::"RHR Rec ProcNoPage", true, false, Other);
        Assert.AreEqual('init;H;pre [];predata [] 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [ReportHandler]
    procedure HandlePage(var Rep: Report "RHR Rec Page")
    var
        Target: Record "RHR Rec Other" temporary;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('saved');
    end;

    [ReportHandler]
    procedure HandleNoPage(var Rep: Report "RHR Rec NoPage")
    var
        Target: Record "RHR Rec Other" temporary;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('saved');
    end;

    [ReportHandler]
    procedure HandleProcPage(var Rep: Report "RHR Rec ProcPage")
    begin
        Log.Add('H');
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Log.Add('ran');
    end;

    [ReportHandler]
    procedure HandleProcNoPage(var Rep: Report "RHR Rec ProcNoPage")
    begin
        Log.Add('H');
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Log.Add('ran');
    end;
}
codeunit 95299 "RHR Probe Assert"
{
    procedure AreEqual(E: Text; A: Text; M: Text)
    begin
        if E <> A then
            Error('%1: expected %2 got %3', M, E, A);
    end;

    procedure ExpectedError(E: Text)
    begin
        if GetLastErrorText() <> E then
            Error('expected error %1 got %2', E, GetLastErrorText());
    end;
}

// Own codeunit: on main the refusals in the other codeunit would flag these runs.
codeunit 95298 "RHR Unchanged Record Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHR Probe Assert";
        Log: Codeunit "RHR Log";

    // Three rows; Row is filtered to the second one.
    local procedure Start(var Row: Record "RHR Rec Row")
    var
        I: Integer;
        Discard: Text;
    begin
        Row.Reset();
        Row.DeleteAll();
        for I := 1 to 3 do begin
            Row.Id := I;
            Row.Insert();
        end;
        // Report.Run and RunModal stop the transaction when the rows are still uncommitted.
        Commit();
        Row.SetRange(Id, 2);
        Discard := Log.Take();
    end;

    [Test]
    [HandlerFunctions('HandleProcPage')]
    procedure SetTableViewOnAVariableReachesTheHandler()
    var
        Row: Record "RHR Rec Row";
        Rep: Report "RHR Rec ProcPage";
    begin
        Start(Row);
        Rep.SetTableView(Row);
        Rep.RunModal();
        Assert.AreEqual('init;rp.init;H;pre [Id: 2];predata [Id: 2] 1;row 2;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    procedure WithoutAHandlerTheRecordFilterApplies()
    var
        Row: Record "RHR Rec Row";
    begin
        Start(Row);
        Report.RunModal(Report::"RHR Rec ProcNoPage", false, false, Row);
        Assert.AreEqual('init;pre [Id: 2];predata [Id: 2] 1;row 2;post;', Log.Take(), 'what ran');
    end;

    [ReportHandler]
    procedure HandleProcPage(var Rep: Report "RHR Rec ProcPage")
    begin
        Log.Add('H');
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Log.Add('ran');
    end;
}
