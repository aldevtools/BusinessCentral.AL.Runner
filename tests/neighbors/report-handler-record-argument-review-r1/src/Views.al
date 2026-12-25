// Views of a record argument, what the handler does with the report, RunRequestPage: the expected logs are what a BC of the 28 series, minor 5, wrote.
codeunit 95320 "RHV View Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHV Assert";
        Log: Codeunit "RHV Log";

    // Rows 1, 2, 3 with Qty 30, 10, 20; Other holds one row.
    local procedure Start(var Row: Record "RHV Row")
    var
        Other: Record "RHV Other";
        I: Integer;
        Discard: Text;
    begin
        Row.Reset();
        Row.DeleteAll();
        for I := 1 to 3 do begin
            Row.Id := I;
            case I of
                1: Row.Qty := 30;
                2: Row.Qty := 10;
                3: Row.Qty := 20;
            end;
            Row.Insert();
        end;
        Other.DeleteAll();
        Other.Id := 7;
        Other.Insert();
        // Report.Run and RunModal stop the transaction when the rows are still uncommitted.
        Commit();
        Row.Reset();
        Discard := Log.Take();
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunDataset_Descending_Record()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Ascending(false);
        Report.Run(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandleProcPage')]
    procedure RunModalProcessing_Descending_Record()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Ascending(false);
        Report.RunModal(Report::"RHV ProcPage", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunDataset_Descending_Variant()
    var
        Row: Record "RHV Row";
        V: Variant;
    begin
        Start(Row);
        Row.Ascending(false);
        V := Row;
        Report.Run(Report::"RHV Page", false, false, V);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandleProcPage')]
    procedure RunModalProcessing_Descending_Variant()
    var
        Row: Record "RHV Row";
        V: Variant;
    begin
        Start(Row);
        Row.Ascending(false);
        V := Row;
        Report.RunModal(Report::"RHV ProcPage", true, false, V);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunDataset_Descending_RecordRef()
    var
        Row: Record "RHV Row";
        V: Variant;
        Ref: RecordRef;
    begin
        Start(Row);
        Row.Ascending(false);
        Ref.GetTable(Row);
        V := Ref;
        Report.Run(Report::"RHV Page", false, false, V);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandleProcPage')]
    procedure RunModalProcessing_Descending_RecordRef()
    var
        Row: Record "RHV Row";
        V: Variant;
        Ref: RecordRef;
    begin
        Start(Row);
        Row.Ascending(false);
        Ref.GetTable(Row);
        V := Ref;
        Report.RunModal(Report::"RHV ProcPage", true, false, V);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunDataset_SecondKey_Record()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.SetCurrentKey(Qty);
        Report.Run(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandleProcPage')]
    procedure RunModalProcessing_SecondKey_Record()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.SetCurrentKey(Qty);
        Report.RunModal(Report::"RHV ProcPage", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunDataset_SecondKey_Variant()
    var
        Row: Record "RHV Row";
        V: Variant;
    begin
        Start(Row);
        Row.SetCurrentKey(Qty);
        V := Row;
        Report.Run(Report::"RHV Page", false, false, V);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandleProcPage')]
    procedure RunModalProcessing_SecondKey_Variant()
    var
        Row: Record "RHV Row";
        V: Variant;
    begin
        Start(Row);
        Row.SetCurrentKey(Qty);
        V := Row;
        Report.RunModal(Report::"RHV ProcPage", true, false, V);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunDataset_SecondKey_RecordRef()
    var
        Row: Record "RHV Row";
        V: Variant;
        Ref: RecordRef;
    begin
        Start(Row);
        Row.SetCurrentKey(Qty);
        Ref.GetTable(Row);
        V := Ref;
        Report.Run(Report::"RHV Page", false, false, V);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandleProcPage')]
    procedure RunModalProcessing_SecondKey_RecordRef()
    var
        Row: Record "RHV Row";
        V: Variant;
        Ref: RecordRef;
    begin
        Start(Row);
        Row.SetCurrentKey(Qty);
        Ref.GetTable(Row);
        V := Ref;
        Report.RunModal(Report::"RHV ProcPage", true, false, V);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunDataset_MarkedOnly_Record()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.Run(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 1;row 2;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandleProcPage')]
    procedure RunModalProcessing_MarkedOnly_Record()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Report.RunModal(Report::"RHV ProcPage", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunDataset_MarkedOnly_Variant()
    var
        Row: Record "RHV Row";
        V: Variant;
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        V := Row;
        Report.Run(Report::"RHV Page", false, false, V);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 1;row 2;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandleProcPage')]
    procedure RunModalProcessing_MarkedOnly_Variant()
    var
        Row: Record "RHV Row";
        V: Variant;
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        V := Row;
        Report.RunModal(Report::"RHV ProcPage", true, false, V);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunDataset_MarkedOnly_RecordRef()
    var
        Row: Record "RHV Row";
        V: Variant;
        Ref: RecordRef;
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Ref.GetTable(Row);
        V := Ref;
        Report.Run(Report::"RHV Page", false, false, V);
        Assert.AreEqual('init;rp.init;H;pre [Marked: Yes];predata Row [Marked: Yes] Id true 1;row 2;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandleProcPage')]
    procedure RunModalProcessing_MarkedOnly_RecordRef()
    var
        Row: Record "RHV Row";
        V: Variant;
        Ref: RecordRef;
    begin
        Start(Row);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Ref.GetTable(Row);
        V := Ref;
        Report.RunModal(Report::"RHV ProcPage", true, false, V);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunDataset_FilterGroup_Record()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.FilterGroup(2);
        Row.SetRange(Id, 2);
        Row.FilterGroup(0);
        Report.Run(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandleProcPage')]
    procedure RunModalProcessing_FilterGroup_Record()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.FilterGroup(2);
        Row.SetRange(Id, 2);
        Row.FilterGroup(0);
        Report.RunModal(Report::"RHV ProcPage", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunDataset_FilterGroup_Variant()
    var
        Row: Record "RHV Row";
        V: Variant;
    begin
        Start(Row);
        Row.FilterGroup(2);
        Row.SetRange(Id, 2);
        Row.FilterGroup(0);
        V := Row;
        Report.Run(Report::"RHV Page", false, false, V);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandleProcPage')]
    procedure RunModalProcessing_FilterGroup_Variant()
    var
        Row: Record "RHV Row";
        V: Variant;
    begin
        Start(Row);
        Row.FilterGroup(2);
        Row.SetRange(Id, 2);
        Row.FilterGroup(0);
        V := Row;
        Report.RunModal(Report::"RHV ProcPage", true, false, V);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunDataset_FilterGroup_RecordRef()
    var
        Row: Record "RHV Row";
        V: Variant;
        Ref: RecordRef;
    begin
        Start(Row);
        Row.FilterGroup(2);
        Row.SetRange(Id, 2);
        Row.FilterGroup(0);
        Ref.GetTable(Row);
        V := Ref;
        Report.Run(Report::"RHV Page", false, false, V);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandleProcPage')]
    procedure RunModalProcessing_FilterGroup_RecordRef()
    var
        Row: Record "RHV Row";
        V: Variant;
        Ref: RecordRef;
    begin
        Start(Row);
        Row.FilterGroup(2);
        Row.SetRange(Id, 2);
        Row.FilterGroup(0);
        Ref.GetTable(Row);
        V := Ref;
        Report.RunModal(Report::"RHV ProcPage", true, false, V);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunDataset_Unfiltered_Record()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Report.Run(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandleProcPage')]
    procedure RunModalProcessing_Unfiltered_Record()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Report.RunModal(Report::"RHV ProcPage", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunDataset_Unfiltered_Variant()
    var
        Row: Record "RHV Row";
        V: Variant;
    begin
        Start(Row);
        V := Row;
        Report.Run(Report::"RHV Page", false, false, V);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandleProcPage')]
    procedure RunModalProcessing_Unfiltered_Variant()
    var
        Row: Record "RHV Row";
        V: Variant;
    begin
        Start(Row);
        V := Row;
        Report.RunModal(Report::"RHV ProcPage", true, false, V);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure RunDataset_Unfiltered_RecordRef()
    var
        Row: Record "RHV Row";
        V: Variant;
        Ref: RecordRef;
    begin
        Start(Row);
        Ref.GetTable(Row);
        V := Ref;
        Report.Run(Report::"RHV Page", false, false, V);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('HandleProcPage')]
    procedure RunModalProcessing_Unfiltered_RecordRef()
    var
        Row: Record "RHV Row";
        V: Variant;
        Ref: RecordRef;
    begin
        Start(Row);
        Ref.GetTable(Row);
        V := Ref;
        Report.RunModal(Report::"RHV ProcPage", true, false, V);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [ReportHandler]
    procedure HandlePage(var Rep: Report "RHV Page")
    var
        Target: Record "RHV Other" temporary;
        OutStr: OutStream;
    begin
        Log.Add('H');
        Target.Data.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        Log.Add('ran');
    end;

    [ReportHandler]
    procedure HandleProcPage(var Rep: Report "RHV ProcPage")
    begin
        Log.Add('H');
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Log.Add('ran');
    end;
}

codeunit 95321 "RHV Handler Act Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHV Assert";
        Log: Codeunit "RHV Log";

    // Rows 1, 2, 3 with Qty 30, 10, 20; Other holds one row.
    local procedure Start(var Row: Record "RHV Row")
    var
        Other: Record "RHV Other";
        I: Integer;
        Discard: Text;
    begin
        Row.Reset();
        Row.DeleteAll();
        for I := 1 to 3 do begin
            Row.Id := I;
            case I of
                1: Row.Qty := 30;
                2: Row.Qty := 10;
                3: Row.Qty := 20;
            end;
            Row.Insert();
        end;
        Other.DeleteAll();
        Other.Id := 7;
        Other.Insert();
        // Report.Run and RunModal stop the transaction when the rows are still uncommitted.
        Commit();
        Row.Reset();
        Discard := Log.Take();
    end;

    [Test]
    [HandlerFunctions('ActNothing')]
    procedure EmptyHandler()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.SetRange(Id, 2);
        Report.RunModal(Report::"RHV ProcPage", true, false, Row);
        Assert.AreEqual('init;rp.init;H;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ActSetView')]
    procedure HandlerSetsAView()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.SetRange(Id, 2);
        Report.RunModal(Report::"RHV ProcPage", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [Id: 3];predata Row [Id: 3] Id true 1;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ActSetEmptyView')]
    procedure HandlerSetsAnUnfilteredView()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.SetRange(Id, 2);
        Report.RunModal(Report::"RHV ProcPage", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ActReadView')]
    procedure HandlerReadsTheView()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.SetRange(Id, 2);
        Report.RunModal(Report::"RHV ProcPage", true, false, Row);
        Assert.AreEqual('init;rp.init;H;view [] Id true;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ActExecute')]
    procedure HandlerExecutes()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.SetRange(Id, 2);
        Report.RunModal(Report::"RHV ProcPage", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ActRunTwice')]
    procedure HandlerRunsTwice()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.SetRange(Id, 2);
        asserterror Report.RunModal(Report::"RHV ProcPage", true, false, Row);
        Assert.AreEqual('The object has been run. Use the function CLEAR(Report).', GetLastErrorText(), 'error');
    end;

    [Test]
    [HandlerFunctions('ActSetOther')]
    procedure HandlerSetsTheOtherView()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.SetRange(Id, 2);
        Report.RunModal(Report::"RHV ProcTwo", true, false, Row);
        Assert.AreEqual('init;rp.init;H;pre [];predata Row [] Id true 3;row 1;row 2;row 3;predata Other [Id: 9] Id true 0;post;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ActDatasetOnce')]
    procedure NestedDatasetRunWithoutPage()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.SetRange(Id, 2);
        Report.RunModal(Report::"RHV Page", true, false, Row);
        Assert.AreEqual('init;rp.init;H1;H2;out;ran;', Log.Take(), 'what ran');
    end;

    [Test]
    [HandlerFunctions('ActNoPageOnce')]
    procedure NestedDatasetRunNoPageDeclared()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.SetRange(Id, 2);
        Report.RunModal(Report::"RHV NoPage", true, false, Row);
        Assert.AreEqual('init;H1;H2;out;ran;', Log.Take(), 'what ran');
    end;

    [ReportHandler]
    procedure ActNothing(var Rep: Report "RHV ProcPage")
    begin
        Log.Add('H');
    end;

    [ReportHandler]
    procedure ActSetView(var Rep: Report "RHV ProcPage")
    var
        Row: Record "RHV Row";
    begin
        Log.Add('H');
        Row.SetRange(Id, 3);
        Rep.SetTableView(Row);
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Log.Add('ran');
    end;

    [ReportHandler]
    procedure ActSetEmptyView(var Rep: Report "RHV ProcPage")
    var
        Row: Record "RHV Row";
    begin
        Log.Add('H');
        Rep.SetTableView(Row);
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Log.Add('ran');
    end;

    [ReportHandler]
    procedure ActReadView(var Rep: Report "RHV ProcPage")
    begin
        Log.Add('H');
        Log.Add('view ' + Rep.ViewNow());
    end;

    [ReportHandler]
    procedure ActExecute(var Rep: Report "RHV ProcPage")
    begin
        Log.Add('H');
        Rep.Execute('');
        Log.Add('ran');
    end;

    [ReportHandler]
    procedure ActRunTwice(var Rep: Report "RHV ProcPage")
    begin
        Log.Add('H');
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Log.Add('ran');
        Rep.RunModal();
        Log.Add('ran');
    end;

    [ReportHandler]
    procedure ActSetOther(var Rep: Report "RHV ProcTwo")
    var
        Other: Record "RHV Other";
    begin
        Log.Add('H');
        Other.SetRange(Id, 9);
        Rep.SetTableView(Other);
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Log.Add('ran');
    end;

    [ReportHandler]
    procedure ActDatasetOnce(var Rep: Report "RHV Page")
    var
        N: Integer;
    begin
        N := Log.NextCall();
        Log.Add('H' + Format(N));
        if N > 1 then begin
            Log.Add('out');
            exit;
        end;
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Log.Add('ran');
    end;

    [ReportHandler]
    procedure ActNoPageOnce(var Rep: Report "RHV NoPage")
    var
        N: Integer;
    begin
        N := Log.NextCall();
        Log.Add('H' + Format(N));
        if N > 1 then begin
            Log.Add('out');
            exit;
        end;
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Log.Add('ran');
    end;
}

// Main and head pass these: no test of this codeunit is refused on main.
codeunit 95330 "RHV Kept Act Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHV Assert";
        Log: Codeunit "RHV Log";

    // Rows 1, 2, 3 with Qty 30, 10, 20; Other holds one row.
    local procedure Start(var Row: Record "RHV Row")
    var
        Other: Record "RHV Other";
        I: Integer;
        Discard: Text;
    begin
        Row.Reset();
        Row.DeleteAll();
        for I := 1 to 3 do begin
            Row.Id := I;
            case I of
                1: Row.Qty := 30;
                2: Row.Qty := 10;
                3: Row.Qty := 20;
            end;
            Row.Insert();
        end;
        Other.DeleteAll();
        Other.Id := 7;
        Other.Insert();
        // Report.Run and RunModal stop the transaction when the rows are still uncommitted.
        Commit();
        Row.Reset();
        Discard := Log.Take();
    end;

    [Test]
    [HandlerFunctions('ActDatasetOnce')]
    procedure NestedDatasetRunOuterWithoutPage()
    var
        Row: Record "RHV Row";
    begin
        Start(Row);
        Row.SetRange(Id, 2);
        Report.RunModal(Report::"RHV Page", false, false, Row);
        Assert.AreEqual('init;rp.init;H1;H2;out;ran;', Log.Take(), 'what ran');
    end;

    [ReportHandler]
    procedure ActDatasetOnce(var Rep: Report "RHV Page")
    var
        N: Integer;
    begin
        N := Log.NextCall();
        Log.Add('H' + Format(N));
        if N > 1 then begin
            Log.Add('out');
            exit;
        end;
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Log.Add('ran');
    end;
}

codeunit 95322 "RHV RequestPage Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHV Assert";
        Log: Codeunit "RHV Log";

    // Rows 1, 2, 3 with Qty 30, 10, 20; Other holds one row.
    local procedure Start(var Row: Record "RHV Row")
    var
        Other: Record "RHV Other";
        I: Integer;
        Discard: Text;
    begin
        Row.Reset();
        Row.DeleteAll();
        for I := 1 to 3 do begin
            Row.Id := I;
            case I of
                1: Row.Qty := 30;
                2: Row.Qty := 10;
                3: Row.Qty := 20;
            end;
            Row.Insert();
        end;
        Other.DeleteAll();
        Other.Id := 7;
        Other.Insert();
        // Report.Run and RunModal stop the transaction when the rows are still uncommitted.
        Commit();
        Row.Reset();
        Discard := Log.Take();
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure Static_Page()
    var
        Row: Record "RHV Row";
        Params: Text;
    begin
        Start(Row);
        Params := Report.RunRequestPage(Report::"RHV Page");
        Assert.AreEqual('init;rp.init;H;/', Log.Take() + '/' + Params, 'log/text');
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure Variable_Page()
    var
        Row: Record "RHV Row";
        Rep: Report "RHV Page";
        Params: Text;
    begin
        Start(Row);
        Params := Rep.RunRequestPage();
        Assert.AreEqual('init;rp.init;H;/', Log.Take() + '/' + Params, 'log/text');
    end;

    [ReportHandler]
    procedure HandlePage(var Rep: Report "RHV Page")
    begin
        Log.Add('H');
    end;

    [Test]
    [HandlerFunctions('HandleNoPage')]
    procedure Static_NoPage()
    var
        Row: Record "RHV Row";
        Params: Text;
    begin
        Start(Row);
        Params := Report.RunRequestPage(Report::"RHV NoPage");
        Assert.AreEqual('init;H;/', Log.Take() + '/' + Params, 'log/text');
    end;

    [Test]
    [HandlerFunctions('HandleNoPage')]
    procedure Variable_NoPage()
    var
        Row: Record "RHV Row";
        Rep: Report "RHV NoPage";
        Params: Text;
    begin
        Start(Row);
        Params := Rep.RunRequestPage();
        Assert.AreEqual('init;H;/', Log.Take() + '/' + Params, 'log/text');
    end;

    [ReportHandler]
    procedure HandleNoPage(var Rep: Report "RHV NoPage")
    begin
        Log.Add('H');
    end;

    [Test]
    [HandlerFunctions('HandleWord')]
    procedure Static_Word()
    var
        Row: Record "RHV Row";
        Params: Text;
    begin
        Start(Row);
        Params := Report.RunRequestPage(Report::"RHV Word");
        Assert.AreEqual('init;rp.init;H;/', Log.Take() + '/' + Params, 'log/text');
    end;

    [Test]
    [HandlerFunctions('HandleWord')]
    procedure Variable_Word()
    var
        Row: Record "RHV Row";
        Rep: Report "RHV Word";
        Params: Text;
    begin
        Start(Row);
        Params := Rep.RunRequestPage();
        Assert.AreEqual('init;rp.init;H;/', Log.Take() + '/' + Params, 'log/text');
    end;

    [ReportHandler]
    procedure HandleWord(var Rep: Report "RHV Word")
    begin
        Log.Add('H');
    end;

    [Test]
    [HandlerFunctions('HandleRdlc')]
    procedure Static_Rdlc()
    var
        Row: Record "RHV Row";
        Params: Text;
    begin
        Start(Row);
        Params := Report.RunRequestPage(Report::"RHV Rdlc");
        Assert.AreEqual('init;rp.init;H;/', Log.Take() + '/' + Params, 'log/text');
    end;

    [Test]
    [HandlerFunctions('HandleRdlc')]
    procedure Variable_Rdlc()
    var
        Row: Record "RHV Row";
        Rep: Report "RHV Rdlc";
        Params: Text;
    begin
        Start(Row);
        Params := Rep.RunRequestPage();
        Assert.AreEqual('init;rp.init;H;/', Log.Take() + '/' + Params, 'log/text');
    end;

    [ReportHandler]
    procedure HandleRdlc(var Rep: Report "RHV Rdlc")
    begin
        Log.Add('H');
    end;

    [Test]
    [HandlerFunctions('HandleExcel')]
    procedure Static_Excel()
    var
        Row: Record "RHV Row";
        Params: Text;
    begin
        Start(Row);
        Params := Report.RunRequestPage(Report::"RHV Excel");
        Assert.AreEqual('init;rp.init;H;/', Log.Take() + '/' + Params, 'log/text');
    end;

    [Test]
    [HandlerFunctions('HandleExcel')]
    procedure Variable_Excel()
    var
        Row: Record "RHV Row";
        Rep: Report "RHV Excel";
        Params: Text;
    begin
        Start(Row);
        Params := Rep.RunRequestPage();
        Assert.AreEqual('init;rp.init;H;/', Log.Take() + '/' + Params, 'log/text');
    end;

    [ReportHandler]
    procedure HandleExcel(var Rep: Report "RHV Excel")
    begin
        Log.Add('H');
    end;
}

// Main and head pass these: no test of this codeunit is refused on main.
codeunit 95331 "RHV Kept RequestPage Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit "RHV Assert";
        Log: Codeunit "RHV Log";

    // Rows 1, 2, 3 with Qty 30, 10, 20; Other holds one row.
    local procedure Start(var Row: Record "RHV Row")
    var
        Other: Record "RHV Other";
        I: Integer;
        Discard: Text;
    begin
        Row.Reset();
        Row.DeleteAll();
        for I := 1 to 3 do begin
            Row.Id := I;
            case I of
                1: Row.Qty := 30;
                2: Row.Qty := 10;
                3: Row.Qty := 20;
            end;
            Row.Insert();
        end;
        Other.DeleteAll();
        Other.Id := 7;
        Other.Insert();
        // Report.Run and RunModal stop the transaction when the rows are still uncommitted.
        Commit();
        Row.Reset();
        Discard := Log.Take();
    end;

    [Test]
    [HandlerFunctions('HandleProcNoPage')]
    procedure Static_ProcNoPage()
    var
        Row: Record "RHV Row";
        Params: Text;
    begin
        Start(Row);
        Params := Report.RunRequestPage(Report::"RHV ProcNoPage");
        Assert.AreEqual('init;H;/', Log.Take() + '/' + Params, 'log/text');
    end;

    [Test]
    [HandlerFunctions('HandleProcNoPage')]
    procedure Variable_ProcNoPage()
    var
        Row: Record "RHV Row";
        Rep: Report "RHV ProcNoPage";
        Params: Text;
    begin
        Start(Row);
        Params := Rep.RunRequestPage();
        Assert.AreEqual('init;H;/', Log.Take() + '/' + Params, 'log/text');
    end;

    [Test]
    [HandlerFunctions('HandleProcPage')]
    procedure Static_ProcPage()
    var
        Row: Record "RHV Row";
        Params: Text;
    begin
        Start(Row);
        Params := Report.RunRequestPage(Report::"RHV ProcPage");
        Assert.AreEqual('init;rp.init;H;/', Log.Take() + '/' + Params, 'log/text');
    end;

    [Test]
    [HandlerFunctions('HandleProcPage')]
    procedure Variable_ProcPage()
    var
        Row: Record "RHV Row";
        Rep: Report "RHV ProcPage";
        Params: Text;
    begin
        Start(Row);
        Params := Rep.RunRequestPage();
        Assert.AreEqual('init;rp.init;H;/', Log.Take() + '/' + Params, 'log/text');
    end;

    [ReportHandler]
    procedure HandleProcNoPage(var Rep: Report "RHV ProcNoPage")
    begin
        Log.Add('H');
    end;

    [ReportHandler]
    procedure HandleProcPage(var Rep: Report "RHV ProcPage")
    begin
        Log.Add('H');
    end;
}
