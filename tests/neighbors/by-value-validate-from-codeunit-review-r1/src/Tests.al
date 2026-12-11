// Review round 1 of the by-value Validate hand-on: the cells of corpus PR 2060 (served, whatever code runs the Validate
// statement and whatever row the record holds), and the shapes next to them that keep main's answer.
codeunit 50890 "BVR Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "BVR Log";
        Helper: Codeunit "BVR Helper";

    local procedure Seed()
    var
        R: Record "BVR Row";
        L: Record "BVR Line";
    begin
        R.DeleteAll();
        AddRow(1, 'A', 1, true);
        AddRow(2, 'B', 2, false);
        AddRow(3, 'C', 1, true);
        L.DeleteAll();
        L.Id := 1;
        L.Insert();
        Log.Take();
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[50]; NewKind: Integer; NewFlag: Boolean)
    var
        R: Record "BVR Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Kind := NewKind;
        R.Flag := NewFlag;
        R.Insert();
    end;

    // The copy has the view of a fresh record of the table: no filter, the primary key ascending, group 0, every row of the
    // table (`Rows`), not temporary.
    local procedure CheckRows(Rows: Integer)
    var
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> StrSubstNo('f={} n=%1 key=Id asc=Yes grp=0 temp=No', Rows) then
            Error('got %1', Got);
    end;

    local procedure Check()
    var
        All: Record "BVR Row";
    begin
        CheckRows(All.Count());
    end;

    // A row the test method read in group 0: group A of corpus PR 1604 (A_Validate_Proc_Group0FindFirst).
    [Test]
    procedure TestMethod_Group0FindFirst()
    var
        R: Record "BVR Row";
    begin
        Seed();
        R.SetRange(Kind, 1);
        R.FindFirst();
        R.Validate(Name, 'X');
        Check();
    end;

    [Test]
    procedure Cell_HelperCodeunit_FailedFindInit_VarParam()
    begin
        Seed();
        Helper.FailedFindInit(1);
        Check();
    end;

    [Test]
    procedure Cell_HelperCodeunit_RecProc_FailedFindInit()
    begin
        Seed();
        Helper.FailedFindInit(2);
        Check();
    end;

    [Test]
    procedure Cell_HelperCodeunit_Group0FindFirst()
    begin
        Seed();
        Helper.Group0FindFirst(1);
        Check();
    end;

    [Test]
    procedure Cell_HelperCodeunit_FilterNoRead()
    begin
        Seed();
        Helper.FilterNoRead();
        Check();
    end;

    [Test]
    procedure Cell_HelperCodeunit_ReadThenInit()
    begin
        Seed();
        Helper.ReadThenInit();
        Check();
    end;

    [Test]
    procedure Cell_HelperCodeunit_SecondaryKeyRead()
    begin
        Seed();
        Helper.SecondaryKeyRead();
        Check();
    end;

    [Test]
    procedure Cell_HelperCodeunit_Group2Filter()
    begin
        Seed();
        Helper.GroupFilter(2, 0, false);
        Check();
    end;

    [Test]
    procedure Cell_SecondHelperLevel_FailedFindInit()
    var
        Outer: Codeunit "BVR Outer";
    begin
        Seed();
        Outer.FailedFindInit();
        Check();
    end;

    [Test]
    procedure Cell_TryFunction_FailedFindInit()
    begin
        Seed();
        if not Helper.TryFailedFindInit(1) then
            Error('try failed');
        Check();
    end;

    [Test]
    procedure TestMethod_SecondaryKeyRead()
    var
        R: Record "BVR Row";
    begin
        Seed();
        R.SetCurrentKey(Name);
        R.SetRange(Kind, 1);
        R.FindFirst();
        R.Validate(Name, 'X');
        Check();
    end;

    [Test]
    procedure Caller_IntegrationEventSubscriber()
    var
        R: Record "BVR Row";
        Pub: Codeunit "BVR Publisher";
    begin
        Seed();
        R.SetRange(Kind, 1);
        R.FindFirst();
        Pub.OnValidateIn(R);
        Check();
    end;

    [Test]
    procedure Caller_CodeunitOnRun()
    begin
        Seed();
        Codeunit.Run(Codeunit::"BVR Runner");
        Check();
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Caller_TestMethodWithTransactionModel()
    var
        R: Record "BVR Row";
    begin
        Seed();
        R.SetRange(Name, 'NEW');
        if R.FindFirst() then
            Error('NEW exists');
        R.Init();
        R.Id := 9;
        R.Validate(Name, 'NEW');
        Check();
    end;

    [Test]
    procedure Cell_InsertedRowFiltered()
    begin
        Seed();
        Helper.InsertedRow(true);
        Check();
    end;

    [Test]
    procedure Cell_ModifiedRowFiltered()
    begin
        Seed();
        Helper.ModifiedRow(true);
        Check();
    end;

    // A temporary record: the copy is not temporary and reads the table (three rows), the fields are the record's.
    [Test]
    procedure Cell_TempGroup0FindFirst()
    begin
        Seed();
        Helper.TempGroup0FindFirst();
        if Log.TakeId() <> 7 then
            Error('not the temporary row');
        CheckRows(3);
    end;

    [Test]
    procedure Cell_TempFailedFindInit()
    begin
        Seed();
        Helper.TempFailedFindInit();
        if Log.TakeId() <> 9 then
            Error('not the record''s fields');
        CheckRows(3);
    end;

    [Test]
    procedure Cell_GroupMinus1Filter()
    begin
        Seed();
        Helper.GroupFilter(-1, 0, false);
        Check();
    end;

    [Test]
    procedure Cell_Group4Filter()
    begin
        Seed();
        Helper.GroupFilter(4, 0, false);
        Check();
    end;

    [Test]
    procedure Cell_StandingInGroup2()
    begin
        Seed();
        Helper.GroupFilter(2, 2, false);
        Check();
    end;

    [Test]
    procedure Cell_StandingInGroup2Group0Filter()
    begin
        Seed();
        Helper.GroupFilter(2, 2, true);
        Check();
    end;

    [Test]
    procedure Cell_SecondaryKeyDescending()
    begin
        Seed();
        Helper.KeyDescending(true);
        Check();
    end;

    [Test]
    procedure Cell_PrimaryKeyDescending()
    begin
        Seed();
        Helper.KeyDescending(false);
        Check();
    end;

    [Test]
    procedure Cell_GlobalGroup0FindFirst()
    var
        H: Codeunit "BVR Helper";
    begin
        Seed();
        H.GlobalGroup0FindFirst();
        Check();
    end;

    [Test]
    procedure Cell_GlobalFailedFindInit()
    var
        H: Codeunit "BVR Helper";
    begin
        Seed();
        H.GlobalFailedFindInit();
        Check();
    end;

    [Test]
    procedure Cell_GlobalKeptView()
    var
        H: Codeunit "BVR Helper";
    begin
        Seed();
        H.GlobalSetView();
        H.GlobalValidate();
        Check();
    end;

    [Test]
    procedure Cell_CopyFromFiltered()
    begin
        Seed();
        Helper.FromSource(true, false);
        Check();
    end;

    [Test]
    procedure Cell_CopyFromRichView()
    begin
        Seed();
        Helper.FromSource(true, true);
        Check();
    end;

    [Test]
    procedure Cell_ModifySubscriber_FailedFindInit()
    var
        L: Record "BVR Line";
    begin
        Seed();
        L.Get(1);
        L.Kind := 8;
        L.Modify(true);
        Check();
    end;

    [Test]
    procedure Cell_ModifySubscriber_Group0FindFirst()
    var
        L: Record "BVR Line";
    begin
        Seed();
        L.Get(1);
        L.Kind := 7;
        L.Modify(true);
        Check();
    end;

    [Test]
    [HandlerFunctions('ValidateFromModalHandler')]
    procedure Cell_ModalPageHandler_FailedFindInit()
    begin
        Seed();
        Page.RunModal(Page::"BVR Modal");
        Check();
    end;

    [ModalPageHandler]
    procedure ValidateFromModalHandler(var ModalPage: TestPage "BVR Modal")
    begin
        Helper.FailedFindInit(1);
        ModalPage.OK().Invoke();
    end;

    [Test]
    procedure Cell_Xrec_FailedFindInit()
    begin
        Seed();
        Helper.FailedFindInit(3);
        Check();
    end;

    [Test]
    procedure Cell_Xrec_Group0FindFirst()
    begin
        Seed();
        Helper.Group0FindFirst(3);
        Check();
    end;

    [Test]
    procedure Cell_Xrec_RichView()
    begin
        Seed();
        Helper.RichView(3);
        Check();
    end;

    [Test]
    procedure Cell_PageAction_ListRunFiltered()
    var
        R: Record "BVR Row";
        List: TestPage "BVR Row List";
    begin
        Seed();
        R.SetRange(Kind, 1);
        List.Trap();
        Page.Run(Page::"BVR Row List", R);
        List.GoToKey(1);
        List.SetName.Invoke();
        List.Close();
        Check();
    end;

    [Test]
    procedure Cell_PageAction_ListFilteredInOnOpenPage()
    var
        List: TestPage "BVR Flag List";
    begin
        Seed();
        List.OpenView();
        List.GoToKey(1);
        List.SetName.Invoke();
        List.Close();
        Check();
    end;

    [Test]
    procedure Cell_PageAction_CardRunFiltered()
    var
        R: Record "BVR Row";
        Card: TestPage "BVR Row Card";
    begin
        Seed();
        R.SetRange(Kind, 1);
        Card.Trap();
        Page.Run(Page::"BVR Row Card", R);
        Card.SetName.Invoke();
        Card.Close();
        Check();
    end;

    // OnInsert validates before the row is written: the copy counts the three rows of the table.
    [Test]
    procedure Cell_TableTrigger_OnInsert()
    var
        R: Record "BVR Row";
    begin
        Seed();
        R.SetRange(Kind, 1);
        R.Init();
        R.Id := 30;
        R.Kind := 1;
        R.Starter := 1;
        R.Insert(true);
        CheckRows(3);
    end;

    [Test]
    procedure Cell_TableTrigger_OnModify()
    var
        R: Record "BVR Row";
    begin
        Seed();
        R.SetRange(Kind, 1);
        R.FindFirst();
        R.Starter := 2;
        R.Modify(true);
        Check();
    end;

    [Test]
    procedure Cell_TableTrigger_OnValidateOfOtherField()
    var
        R: Record "BVR Row";
    begin
        Seed();
        R.SetRange(Kind, 1);
        R.FindFirst();
        R.Validate(Other, 'O');
        Check();
    end;

    [Test]
    procedure Cell_TableTrigger_TableProcedure()
    var
        R: Record "BVR Row";
    begin
        Seed();
        R.SetRange(Kind, 1);
        R.FindFirst();
        R.RunValidate();
        Check();
    end;

    // The Validate statement in a procedure of another table, on a record a codeunit hands it by var.
    [Test]
    procedure Source_TableProcedureOnCodeunitLocal()
    begin
        Seed();
        Helper.ValidateInTableProcedure();
        Check();
    end;
}

// The record states of corpus PR 2060 at 65a023b96e (ByValueHandOnView.al:2600-2946): SetFilter, Get, Reset, Clear, a second
// Validate, TestField in the OnValidate, FindSet loops. A codeunit of its own, as the other two.
codeunit 50897 "BVR Row State Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "BVR Log";
        Helper: Codeunit "BVR Helper";

    local procedure Seed()
    var
        R: Record "BVR Row";
    begin
        R.DeleteAll();
        AddRow(1, 'A', 1, true);
        AddRow(2, 'B', 2, false);
        AddRow(3, 'C', 1, true);
        Log.Take();
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[50]; NewKind: Integer; NewFlag: Boolean)
    var
        R: Record "BVR Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Kind := NewKind;
        R.Flag := NewFlag;
        R.Insert();
    end;

    local procedure Check()
    var
        All: Record "BVR Row";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> StrSubstNo('f={} n=%1 key=Id asc=Yes grp=0 temp=No', All.Count()) then
            Error('got %1', Got);
    end;

    [Test]
    procedure State_SetFilterGroup0()
    begin
        Seed();
        Helper.SetFilterGroup0(false);
        Check();
    end;

    [Test]
    procedure State_SetFilterKeyExpression()
    begin
        Seed();
        Helper.SetFilterGroup0(true);
        Check();
    end;

    [Test]
    procedure State_GetRowGroup0Filter()
    begin
        Seed();
        Helper.GetThenValidate(true);
        Check();
    end;

    [Test]
    procedure State_SecondValidate()
    begin
        Seed();
        Helper.SecondValidate();
        Check();
    end;

    [Test]
    procedure State_TwoHandOnValidates()
    var
        All: Record "BVR Row";
        First: Text;
    begin
        Seed();
        Helper.TwoHandOnValidates(First);
        if First <> StrSubstNo('f={} n=%1 key=Id asc=Yes grp=0 temp=No', All.Count()) then
            Error('first %1', First);
        Check();
    end;

    [Test]
    procedure State_TestFieldBefore()
    begin
        Seed();
        Helper.TestFieldBefore();
        Check();
    end;

    [Test]
    procedure State_TestFieldOwnFieldInTrigger()
    begin
        Seed();
        Helper.FailedFindInit(4);
        Check();
    end;

    [Test]
    procedure State_TestFieldOtherFieldInTrigger()
    begin
        Seed();
        Helper.Group0FindFirst(5);
        Check();
    end;

    [Test]
    procedure State_FindSetLoop()
    begin
        Seed();
        Helper.FindSetLoop(false, false);
        Check();
    end;

    [Test]
    procedure State_FindSetForUpdateLoop()
    begin
        Seed();
        Helper.FindSetLoop(true, false);
        Check();
    end;

    [Test]
    procedure State_FindSetSecondaryKeyLoop()
    begin
        Seed();
        Helper.FindSetLoop(false, true);
        Check();
    end;
}

// Shapes next to the served ones that keep main's answer. A codeunit of its own, so that their refusals flag no test of
// the cells (ran-after-refused-step).
codeunit 50891 "BVR State Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "BVR Log";
        Helper: Codeunit "BVR Helper";

    local procedure Seed()
    var
        R: Record "BVR Row";
    begin
        R.DeleteAll();
        AddRow(1, 'A', 1, true);
        AddRow(2, 'B', 2, false);
        AddRow(3, 'C', 1, true);
        Log.Take();
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[50]; NewKind: Integer; NewFlag: Boolean)
    var
        R: Record "BVR Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Kind := NewKind;
        R.Flag := NewFlag;
        R.Insert();
    end;

    local procedure Check()
    var
        All: Record "BVR Row";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> StrSubstNo('f={} n=%1 key=Id asc=Yes grp=0 temp=No', All.Count()) then
            Error('got %1', Got);
    end;

    // View facts no cell of the Validate hand-on has.
    [Test]
    procedure View_Group3Filter()
    begin
        Seed();
        Helper.GroupFilter(3, 0, false);
        Check();
    end;

    [Test]
    procedure View_StandingInGroup4()
    begin
        Seed();
        Helper.GroupFilter(4, 4, false);
        Check();
    end;

    [Test]
    procedure View_MarkedOnly()
    begin
        Seed();
        Helper.MarkedOnly();
        Check();
    end;

    [Test]
    procedure View_SetAscendingField()
    begin
        Seed();
        Helper.SetAscendingField();
        Check();
    end;

    [Test]
    procedure View_LoadFieldsRead()
    begin
        Seed();
        Helper.LoadFieldsRead();
        Check();
    end;

    [Test]
    procedure View_AdHocKey()
    begin
        Seed();
        Helper.AdHocKey();
        Check();
    end;

    // Other starts of the OnValidate, and other routines that hand Rec on.
    [Test]
    procedure Start_FieldRefValidate()
    begin
        Seed();
        Helper.FieldRefValidate();
        Check();
    end;

    [Test]
    procedure Start_VariantValidate()
    begin
        Seed();
        Helper.VariantValidate();
        Check();
    end;

    [Test]
    procedure Start_TestPageControlWrite()
    var
        Card: TestPage "BVR Row Card";
    begin
        Seed();
        Card.OpenEdit();
        Card.GoToKey(1);
        Card.Name.SetValue('X');
        Card.Close();
        Check();
    end;

    [Test]
    procedure Routine_LocalProcedureOfTrigger()
    begin
        Seed();
        Helper.Group0FindFirst(7);
        Check();
    end;

    [Test]
    procedure Routine_TableExtensionField()
    begin
        Seed();
        Helper.Group0FindFirst(8);
        Check();
    end;

    // xRec handed on from the OnValidate of a Validate nested in another Validate of the record: no cell has it.
    [Test]
    procedure Source_XrecOfNestedValidate()
    begin
        Seed();
        Helper.Group0FindFirst(6);
        Check();
    end;
}

// The cells whose record holds no filter when it validates: the copy has the view main gives a plain view (the same on
// head, no entry). A codeunit of its own, so that no refusal of main runs before them.
codeunit 50898 "BVR Plain View Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "BVR Log";
        Helper: Codeunit "BVR Helper";

    local procedure Seed()
    var
        R: Record "BVR Row";
    begin
        R.DeleteAll();
        AddRow(1, 'A', 1, true);
        AddRow(2, 'B', 2, false);
        AddRow(3, 'C', 1, true);
        Log.Take();
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[50]; NewKind: Integer; NewFlag: Boolean)
    var
        R: Record "BVR Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Kind := NewKind;
        R.Flag := NewFlag;
        R.Insert();
    end;

    local procedure Check()
    var
        All: Record "BVR Row";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> StrSubstNo('f={} n=%1 key=Id asc=Yes grp=0 temp=No', All.Count()) then
            Error('got %1', Got);
    end;

    [Test]
    procedure Cell_InsertedRow()
    begin
        Seed();
        Helper.InsertedRow(false);
        Check();
    end;

    [Test]
    procedure Cell_ModifiedRow()
    begin
        Seed();
        Helper.ModifiedRow(false);
        Check();
    end;

    [Test]
    procedure Cell_AssignFromFiltered()
    begin
        Seed();
        Helper.FromSource(false, false);
        Check();
    end;

    [Test]
    procedure Cell_AssignFromRichView()
    begin
        Seed();
        Helper.FromSource(false, true);
        Check();
    end;

    [Test]
    procedure State_GetRow()
    begin
        Seed();
        Helper.GetThenValidate(false);
        Check();
    end;

    [Test]
    procedure State_ResetBefore()
    begin
        Seed();
        Helper.ResetBefore();
        Check();
    end;

    [Test]
    procedure State_ClearBefore()
    begin
        Seed();
        Helper.ClearBefore();
        Check();
    end;

    [Test]
    procedure State_ResetInitBefore()
    begin
        Seed();
        Helper.ResetInitBefore();
        Check();
    end;

    [Test]
    procedure Cell_HelperCodeunit_AssignFieldAfterRead()
    begin
        Seed();
        Helper.AssignFieldAfterRead();
        Check();
    end;
}
