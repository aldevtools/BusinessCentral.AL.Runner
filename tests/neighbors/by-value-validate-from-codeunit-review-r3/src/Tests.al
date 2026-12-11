// Review round 3 of PR 10505. Shapes whose caller holds no filter: main's copy is a fresh record's already, so main and head
// give the same answer, clean. The reads of `A_Validate_HopRead_*` of corpus PR 2060 at 65a023b96e (record/filters/
// ByValueHandOnView.al, open) without a group-0 filter, on a stored and on a temporary record, and the routes without a
// SourceTableView.
codeunit 51748 "BR3 Same Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "BR3 Log";
        Reads: Codeunit "BR3 Reads";

    [Test]
    procedure Read_Stored_FindLast_NoFilter()
    begin
        Log.Seed();
        Reads.Stored(1, false);
        Log.Check(4);
    end;

    [Test]
    procedure Read_Temp_FindLast_NoFilter()
    begin
        Log.Seed();
        Reads.Temp(1, false);
        Log.Check(15);
    end;

    [Test]
    procedure Read_Stored_FindPlus_NoFilter()
    begin
        Log.Seed();
        Reads.Stored(2, false);
        Log.Check(4);
    end;

    [Test]
    procedure Read_Temp_FindPlus_NoFilter()
    begin
        Log.Seed();
        Reads.Temp(2, false);
        Log.Check(15);
    end;

    [Test]
    procedure Read_Stored_FindGreater_NoFilter()
    begin
        Log.Seed();
        Reads.Stored(3, false);
        Log.Check(3);
    end;

    [Test]
    procedure Read_Temp_FindGreater_NoFilter()
    begin
        Log.Seed();
        Reads.Temp(3, false);
        Log.Check(13);
    end;

    [Test]
    procedure Read_Stored_FindLess_NoFilter()
    begin
        Log.Seed();
        Reads.Stored(4, false);
        Log.Check(1);
    end;

    [Test]
    procedure Read_Temp_FindLess_NoFilter()
    begin
        Log.Seed();
        Reads.Temp(4, false);
        Log.Check(11);
    end;

    [Test]
    procedure Read_Stored_FindMinus_NoFilter()
    begin
        Log.Seed();
        Reads.Stored(5, false);
        Log.Check(1);
    end;

    [Test]
    procedure Read_Temp_FindMinus_NoFilter()
    begin
        Log.Seed();
        Reads.Temp(5, false);
        Log.Check(11);
    end;

    [Test]
    procedure Read_Stored_FindFirstThenNext_NoFilter()
    begin
        Log.Seed();
        Reads.Stored(6, false);
        Log.Check(2);
    end;

    [Test]
    procedure Read_Temp_FindFirstThenNext_NoFilter()
    begin
        Log.Seed();
        Reads.Temp(6, false);
        Log.Check(12);
    end;

    [Test]
    procedure Read_Stored_FindLastThenNextFails_NoFilter()
    begin
        Log.Seed();
        Reads.Stored(7, false);
        Log.Check(4);
    end;

    [Test]
    procedure Read_Temp_FindLastThenNextFails_NoFilter()
    begin
        Log.Seed();
        Reads.Temp(7, false);
        Log.Check(15);
    end;

    [Test]
    procedure Read_Stored_FindFirstCalcFields_NoFilter()
    begin
        Log.Seed();
        Reads.Stored(10, false);
        Log.Check(1);
    end;

    [Test]
    procedure Read_Temp_FindFirstCalcFields_NoFilter()
    begin
        Log.Seed();
        Reads.Temp(10, false);
        Log.Check(11);
    end;

    [Test]
    procedure Read_Stored_FindLastCalcFields_NoFilter()
    begin
        Log.Seed();
        Reads.Stored(11, false);
        Log.Check(4);
    end;

    [Test]
    procedure Read_Temp_FindLastCalcFields_NoFilter()
    begin
        Log.Seed();
        Reads.Temp(11, false);
        Log.Check(15);
    end;

    // A_Validate_HopPage_Card_OpenEdit :3986.
    [Test]
    procedure Route_Card_OpenEdit()
    var
        P: TestPage "BR3 Card";
    begin
        Log.Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
        P.Close();
        Log.Check(1);
    end;

    // A_Validate_HopPage_List_OpenEditLast :4212.
    [Test]
    procedure Route_List_OpenEdit_Last()
    var
        P: TestPage "BR3 List";
    begin
        Log.Seed();
        P.OpenEdit();
        P.Last();
        P.ValidateCode.Invoke();
        P.Close();
        Log.Check(4);
    end;

    // A_Validate_HopPage_Card_RunModalUnfilteredAfterGet :4330.
    [Test]
    [HandlerFunctions('CardHandler')]
    procedure Route_Card_RunModalUnfilteredAfterGet()
    var
        Row: Record "BR3 Row";
    begin
        Log.Seed();
        Row.Get(2);
        Page.RunModal(Page::"BR3 Card", Row);
        Log.Check(2);
    end;

    [ModalPageHandler]
    procedure CardHandler(var P: TestPage "BR3 Card")
    begin
        P.ValidateCode.Invoke();
        P.OK().Invoke();
    end;
}

// Review round 3 of PR 10505. The shapes the cells of corpus PR 2060 at 65a023b96e (record/filters/ByValueHandOnView.al, open)
// measure with a caller that holds a filter: the field's OnValidate hands Rec to a procedure of its own table, which gets a fresh
// record's view (no filter in any group, key Id ascending, the whole table). Main keeps the caller's view there; a stored caller
// refuses at the first read of the view.
codeunit 51749 "BR3 Served Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "BR3 Log";
        Reads: Codeunit "BR3 Reads";

    // A_Validate_HopRead_Stored_FindLast_Group0Filter :4592
    [Test]
    procedure Read_Stored_FindLast_Group0Filter()
    begin
        Log.Seed();
        Reads.Stored(1, true);
        Log.Check(3);
    end;

    // A_Validate_HopRead_Temp_FindLast_Group0Filter :4988
    [Test]
    procedure Read_Temp_FindLast_Group0Filter()
    begin
        Log.Seed();
        Reads.Temp(1, true);
        Log.Check(13);
    end;

    // A_Validate_HopRead_Stored_FindPlus_Group0Filter :4610
    [Test]
    procedure Read_Stored_FindPlus_Group0Filter()
    begin
        Log.Seed();
        Reads.Stored(2, true);
        Log.Check(3);
    end;

    // A_Validate_HopRead_Temp_FindPlus_Group0Filter :5006
    [Test]
    procedure Read_Temp_FindPlus_Group0Filter()
    begin
        Log.Seed();
        Reads.Temp(2, true);
        Log.Check(13);
    end;

    // A_Validate_HopRead_Stored_FindGreaterFromRow2_Group0Filter :4628
    [Test]
    procedure Read_Stored_FindGreater_Group0Filter()
    begin
        Log.Seed();
        Reads.Stored(3, true);
        Log.Check(3);
    end;

    // A_Validate_HopRead_Temp_FindGreaterFromRow2_Group0Filter :5024
    [Test]
    procedure Read_Temp_FindGreater_Group0Filter()
    begin
        Log.Seed();
        Reads.Temp(3, true);
        Log.Check(13);
    end;

    // A_Validate_HopRead_Stored_FindLessFromRow2_Group0Filter :4646
    [Test]
    procedure Read_Stored_FindLess_Group0Filter()
    begin
        Log.Seed();
        Reads.Stored(4, true);
        Log.Check(1);
    end;

    // A_Validate_HopRead_Temp_FindLessFromRow2_Group0Filter :5042
    [Test]
    procedure Read_Temp_FindLess_Group0Filter()
    begin
        Log.Seed();
        Reads.Temp(4, true);
        Log.Check(11);
    end;

    // A_Validate_HopRead_Stored_FindMinus_Group0Filter :4664
    [Test]
    procedure Read_Stored_FindMinus_Group0Filter()
    begin
        Log.Seed();
        Reads.Stored(5, true);
        Log.Check(1);
    end;

    // A_Validate_HopRead_Temp_FindMinus_Group0Filter :5060
    [Test]
    procedure Read_Temp_FindMinus_Group0Filter()
    begin
        Log.Seed();
        Reads.Temp(5, true);
        Log.Check(11);
    end;

    // A_Validate_HopRead_Stored_FindFirstThenNext_Group0Filter :4682
    [Test]
    procedure Read_Stored_FindFirstThenNext_Group0Filter()
    begin
        Log.Seed();
        Reads.Stored(6, true);
        Log.Check(3);
    end;

    // A_Validate_HopRead_Temp_FindFirstThenNext_Group0Filter :5078
    [Test]
    procedure Read_Temp_FindFirstThenNext_Group0Filter()
    begin
        Log.Seed();
        Reads.Temp(6, true);
        Log.Check(13);
    end;

    // A_Validate_HopRead_Stored_FindLastThenNextFails_Group0Filter :4700
    [Test]
    procedure Read_Stored_FindLastThenNextFails_Group0Filter()
    begin
        Log.Seed();
        Reads.Stored(7, true);
        Log.Check(3);
    end;

    // A_Validate_HopRead_Temp_FindLastThenNextFails_Group0Filter :5096
    [Test]
    procedure Read_Temp_FindLastThenNextFails_Group0Filter()
    begin
        Log.Seed();
        Reads.Temp(7, true);
        Log.Check(13);
    end;

    // A_Validate_HopRead_Stored_GetSetRecFilterFindFirst_Group0Filter :4718
    [Test]
    procedure Read_Stored_GetSetRecFilterFindFirst_Group0Filter()
    begin
        Log.Seed();
        Reads.Stored(8, true);
        Log.Check(2);
    end;

    // A_Validate_HopRead_Temp_GetSetRecFilterFindFirst_Group0Filter :5114
    [Test]
    procedure Read_Temp_GetSetRecFilterFindFirst_Group0Filter()
    begin
        Log.Seed();
        Reads.Temp(8, true);
        Log.Check(12);
    end;

    // A_Validate_HopRead_Stored_GetSetRecFilterFindFirst :4520
    [Test]
    procedure Read_Stored_GetSetRecFilterFindFirst_NoFilter()
    begin
        Log.Seed();
        Reads.Stored(8, false);
        Log.Check(2);
    end;

    // A_Validate_HopRead_Temp_GetSetRecFilterFindFirst :4916
    [Test]
    procedure Read_Temp_GetSetRecFilterFindFirst_NoFilter()
    begin
        Log.Seed();
        Reads.Temp(8, false);
        Log.Check(12);
    end;

    // A_Validate_HopRead_Stored_GetSetRecFilterNoRead_Group0Filter :4736
    [Test]
    procedure Read_Stored_GetSetRecFilterNoRead_Group0Filter()
    begin
        Log.Seed();
        Reads.Stored(9, true);
        Log.Check(2);
    end;

    // A_Validate_HopRead_Temp_GetSetRecFilterNoRead_Group0Filter :5132
    [Test]
    procedure Read_Temp_GetSetRecFilterNoRead_Group0Filter()
    begin
        Log.Seed();
        Reads.Temp(9, true);
        Log.Check(12);
    end;

    // A_Validate_HopRead_Stored_GetSetRecFilterNoRead :4538
    [Test]
    procedure Read_Stored_GetSetRecFilterNoRead_NoFilter()
    begin
        Log.Seed();
        Reads.Stored(9, false);
        Log.Check(2);
    end;

    // A_Validate_HopRead_Temp_GetSetRecFilterNoRead :4934
    [Test]
    procedure Read_Temp_GetSetRecFilterNoRead_NoFilter()
    begin
        Log.Seed();
        Reads.Temp(9, false);
        Log.Check(12);
    end;

    // A_Validate_HopRead_Stored_FindFirstCalcFields_Group0Filter :4754
    [Test]
    procedure Read_Stored_FindFirstCalcFields_Group0Filter()
    begin
        Log.Seed();
        Reads.Stored(10, true);
        Log.Check(1);
    end;

    // A_Validate_HopRead_Temp_FindFirstCalcFields_Group0Filter :5150
    [Test]
    procedure Read_Temp_FindFirstCalcFields_Group0Filter()
    begin
        Log.Seed();
        Reads.Temp(10, true);
        Log.Check(11);
    end;

    // A_Validate_HopRead_Stored_FindLastCalcFields_Group0Filter :4772
    [Test]
    procedure Read_Stored_FindLastCalcFields_Group0Filter()
    begin
        Log.Seed();
        Reads.Stored(11, true);
        Log.Check(3);
    end;

    // A_Validate_HopRead_Temp_FindLastCalcFields_Group0Filter :5168
    [Test]
    procedure Read_Temp_FindLastCalcFields_Group0Filter()
    begin
        Log.Seed();
        Reads.Temp(11, true);
        Log.Check(13);
    end;

    // ---- Routes of a page whose action validates Code on its Rec. The pages with a SourceTableView hold group-2 filters and the
    // key Name; the copy has none.

    // A_Validate_HopPage_CardSourceTableView_OpenEdit :3897.
    [Test]
    procedure Route_CardView_OpenEdit()
    var
        P: TestPage "BR3 Card View";
    begin
        Log.Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
        P.Close();
        Log.Check(3);
    end;

    // A_Validate_HopPage_CardSourceTableView_OpenView :3919.
    [Test]
    procedure Route_CardView_OpenView()
    var
        P: TestPage "BR3 Card View";
    begin
        Log.Seed();
        P.OpenView();
        P.ValidateCode.Invoke();
        P.Close();
        Log.Check(3);
    end;

    // A_Validate_HopPage_CardSourceTableView_OpenNew :3941.
    [Test]
    procedure Route_CardView_OpenNew()
    var
        P: TestPage "BR3 Card View";
    begin
        Log.Seed();
        P.OpenNew();
        P.ValidateCode.Invoke();
        P.Close();
        Log.Check(0);
    end;

    // A_Validate_HopPage_ListSourceTableView_OpenEditGoToKeySecondRow :4076.
    [Test]
    procedure Route_ListView_OpenEdit_GoToKey()
    var
        P: TestPage "BR3 List View";
    begin
        Log.Seed();
        P.OpenEdit();
        P.GoToKey(1);
        P.ValidateCode.Invoke();
        P.Close();
        Log.Check(1);
    end;

    // A_Validate_HopPage_ListSourceTableView_OpenEditFirstRow :4099.
    [Test]
    procedure Route_ListView_OpenEdit_FirstRow()
    var
        P: TestPage "BR3 List View";
    begin
        Log.Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
        P.Close();
        Log.Check(3);
    end;

    // A_Validate_HopPage_ListSourceTableView_OpenViewGoToKeySecondRow :4121.
    [Test]
    procedure Route_ListView_OpenView_GoToKey()
    var
        P: TestPage "BR3 List View";
    begin
        Log.Seed();
        P.OpenView();
        P.GoToKey(1);
        P.ValidateCode.Invoke();
        P.Close();
        Log.Check(1);
    end;

    // A_Validate_HopPage_List_OpenEditNext :4189, on the list with the SourceTableView.
    [Test]
    procedure Route_ListView_OpenEdit_Next()
    var
        P: TestPage "BR3 List View";
    begin
        Log.Seed();
        P.OpenEdit();
        P.Next();
        P.ValidateCode.Invoke();
        P.Close();
        Log.Check(1);
    end;

    // A_Validate_HopPage_List_OpenEditLast :4212, on the list with the SourceTableView.
    [Test]
    procedure Route_ListView_OpenEdit_Last()
    var
        P: TestPage "BR3 List View";
    begin
        Log.Seed();
        P.OpenEdit();
        P.Last();
        P.ValidateCode.Invoke();
        P.Close();
        Log.Check(1);
    end;

    // A_Validate_HopPage_List_RunFilteredGoToKeyThirdRow :4258 and A_Validate_Proc_PageAction_ListRunFiltered :2421.
    [Test]
    procedure Route_List_TrappedRunFiltered_GoToKey()
    var
        P: TestPage "BR3 List";
        Row: Record "BR3 Row";
    begin
        Log.Seed();
        Row.SetRange(Status, Row.Status::Open);
        P.Trap();
        Page.Run(Page::"BR3 List", Row);
        P.GoToKey(3);
        P.ValidateCode.Invoke();
        P.Close();
        Log.Check(3);
    end;

    // A_Validate_Proc_PageAction_CardRunFiltered :2466.
    [Test]
    procedure Route_Card_TrappedRunFiltered()
    var
        P: TestPage "BR3 Card";
        Row: Record "BR3 Row";
    begin
        Log.Seed();
        Row.SetRange(Status, Row.Status::Open);
        P.Trap();
        Page.Run(Page::"BR3 Card", Row);
        P.ValidateCode.Invoke();
        P.Close();
        Log.Check(1);
    end;

    // A_Validate_HopPage_Card_RunModalFiltered :4285.
    [Test]
    [HandlerFunctions('CardHandler')]
    procedure Route_Card_RunModalFiltered()
    var
        Row: Record "BR3 Row";
    begin
        Log.Seed();
        Row.SetRange(Status, Row.Status::Open);
        Page.RunModal(Page::"BR3 Card", Row);
        Log.Check(1);
    end;

    // A_Validate_HopPage_Card_RunModalFilteredAfterGet :4307.
    [Test]
    [HandlerFunctions('CardHandler')]
    procedure Route_Card_RunModalFilteredAfterGet()
    var
        Row: Record "BR3 Row";
    begin
        Log.Seed();
        Row.SetRange(Status, Row.Status::Open);
        Row.Get(3);
        Page.RunModal(Page::"BR3 Card", Row);
        Log.Check(3);
    end;

    // A_Validate_HopPage_List_RunModalFilteredGoToKeyThirdRow :4352.
    [Test]
    [HandlerFunctions('ListHandler')]
    procedure Route_List_RunModalFiltered_GoToKey()
    var
        Row: Record "BR3 Row";
    begin
        Log.Seed();
        Row.SetRange(Status, Row.Status::Open);
        Page.RunModal(Page::"BR3 List", Row);
        Log.Check(3);
    end;

    [ModalPageHandler]
    procedure CardHandler(var P: TestPage "BR3 Card")
    begin
        P.ValidateCode.Invoke();
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ListHandler(var P: TestPage "BR3 List")
    begin
        P.GoToKey(3);
        P.ValidateCode.Invoke();
        P.OK().Invoke();
    end;
}

// Review round 3 of PR 10505. Reads and routes no cell of corpus PR 2060 at 65a023b96e (record/filters/ByValueHandOnView.al,
// open) measures, each with a caller that holds a filter: head keeps main's answer. A stored caller refuses at the first read of
// the copy's view; a temporary caller's copy keeps the caller's filters, so the expected fresh view fails on both binaries.
codeunit 51750 "BR3 Kept Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "BR3 Log";
        Reads: Codeunit "BR3 Reads";

    // Main's answer: no cell reads with this method.
    [Test]
    procedure Read_Stored_FindEqual_Group0Filter()
    begin
        Log.Seed();
        Reads.Stored(21, true);
        Log.Check(1);
    end;

    [Test]
    procedure Read_Temp_FindEqual_Group0Filter()
    begin
        Log.Seed();
        Reads.Temp(21, true);
        Log.Check(11);
    end;

    // Main's answer: no cell reads with this method.
    [Test]
    procedure Read_Stored_FindGreaterOrEqual_Group0Filter()
    begin
        Log.Seed();
        Reads.Stored(22, true);
        Log.Check(3);
    end;

    [Test]
    procedure Read_Temp_FindGreaterOrEqual_Group0Filter()
    begin
        Log.Seed();
        Reads.Temp(22, true);
        Log.Check(13);
    end;

    // Main's answer: no cell reads with this method.
    [Test]
    procedure Read_Stored_GetBySystemId_Group0Filter()
    begin
        Log.Seed();
        Reads.Stored(23, true);
        Log.Check(1);
    end;

    [Test]
    procedure Read_Temp_GetBySystemId_Group0Filter()
    begin
        Log.Seed();
        Reads.Temp(23, true);
        Log.Check(11);
    end;

    // Main's answer: no cell reads with this method.
    [Test]
    procedure Read_Stored_NextByTwo_Group0Filter()
    begin
        Log.Seed();
        Reads.Stored(24, true);
        Log.Check(3);
    end;

    [Test]
    procedure Read_Temp_NextByTwo_Group0Filter()
    begin
        Log.Seed();
        Reads.Temp(24, true);
        Log.Check(13);
    end;

    // Main's answer: no cell reads with this method.
    [Test]
    procedure Read_Stored_Rename_Group0Filter()
    begin
        Log.Seed();
        Reads.Stored(25, true);
        Log.Check(101);
    end;

    [Test]
    procedure Read_Temp_Rename_Group0Filter()
    begin
        Log.Seed();
        Reads.Temp(25, true);
        Log.Check(111);
    end;

    // Main's answer: no cell reads with this method.
    [Test]
    procedure Read_Stored_TransferFields_Group0Filter()
    begin
        Log.Seed();
        Reads.Stored(26, true);
        Log.Check(4);
    end;

    [Test]
    procedure Read_Temp_TransferFields_Group0Filter()
    begin
        Log.Seed();
        Reads.Temp(26, true);
        Log.Check(4);
    end;

    // ---- Routes no cell has.

    // A_Validate_HopPage_CardSourceTableView_OpenNewIdTyped :3963: BC counts the typed row (page Rec n=3, copy n=5), the runtime does not: main's answer.
    [Test]
    procedure Route_CardView_OpenNew_IdTyped()
    var
        P: TestPage "BR3 Card View";
    begin
        Log.Seed();
        P.OpenNew();
        P.Id.SetValue(7);
        P.ValidateCode.Invoke();
        P.Close();
        Log.Check(7);
    end;

    // A TestPage Previous after a Last.
    [Test]
    procedure Route_ListView_Last_Previous()
    var
        P: TestPage "BR3 List View";
    begin
        Log.Seed();
        P.OpenEdit();
        P.Last();
        P.Previous();
        P.ValidateCode.Invoke();
        P.Close();
        Log.Check(3);
    end;

    // A TestPage First after a Next.
    [Test]
    procedure Route_ListView_Next_First()
    var
        P: TestPage "BR3 List View";
    begin
        Log.Seed();
        P.OpenEdit();
        P.Next();
        P.First();
        P.ValidateCode.Invoke();
        P.Close();
        Log.Check(3);
    end;

    // A TestPage GoToRecord.
    [Test]
    procedure Route_ListView_GoToRecord()
    var
        P: TestPage "BR3 List View";
        Row: Record "BR3 Row";
    begin
        Log.Seed();
        Row.Get(1);
        P.OpenEdit();
        P.GoToRecord(Row);
        P.ValidateCode.Invoke();
        P.Close();
        Log.Check(1);
    end;

    // A filter the test sets on the TestPage.
    [Test]
    procedure Route_ListView_TestPageFilter()
    var
        P: TestPage "BR3 List View";
    begin
        Log.Seed();
        P.OpenEdit();
        P.Filter.SetFilter(Name, 'C*');
        P.ValidateCode.Invoke();
        P.Close();
        Log.Check(1);
    end;

    // A field other than the key typed on a new card.
    [Test]
    procedure Route_CardView_OpenNew_NameTyped()
    var
        P: TestPage "BR3 Card View";
    begin
        Log.Seed();
        P.OpenNew();
        P.Id.SetValue(7);
        P.Name.SetValue('N');
        P.ValidateCode.Invoke();
        P.Close();
        Log.Check(7);
    end;

    // Page.Run(Id, Rec) answered by a PageHandler, not trapped.
    [Test]
    [HandlerFunctions('ListViewPageHandler')]
    procedure Route_ListView_PageHandlerRun()
    var
        Row: Record "BR3 Row";
    begin
        Log.Seed();
        Row.SetRange(Status, Row.Status::Open);
        Page.Run(Page::"BR3 List View", Row);
        Log.Check(1);
    end;

    // Page.Run(Id) without a record, trapped, on a page with a SourceTableView.
    [Test]
    procedure Route_CardView_TrappedRunWithoutRecord()
    var
        P: TestPage "BR3 Card View";
    begin
        Log.Seed();
        P.Trap();
        Page.Run(Page::"BR3 Card View");
        P.ValidateCode.Invoke();
        P.Close();
        Log.Check(3);
    end;

    // Page.RunModal(Id) without a record, on a page with a SourceTableView.
    [Test]
    [HandlerFunctions('CardViewHandler')]
    procedure Route_CardView_RunModalWithoutRecord()
    begin
        Log.Seed();
        Page.RunModal(Page::"BR3 Card View");
        Log.Check(3);
    end;

    [ModalPageHandler]
    procedure CardViewHandler(var P: TestPage "BR3 Card View")
    begin
        P.ValidateCode.Invoke();
        P.OK().Invoke();
    end;

    [PageHandler]
    procedure ListViewPageHandler(var P: TestPage "BR3 List View")
    begin
        P.GoToKey(1);
        P.ValidateCode.Invoke();
    end;
}
