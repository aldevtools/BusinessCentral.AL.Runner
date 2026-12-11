// One test per row of the temporary matrix (T1-T17, review round 2 of PR 10505). The expected line is what BC shows for
// the row: corpus PR 2060 at 65a023b96e, record/filters/ByValueHandOnView.al `A_Validate_Proc_Temp*` :2990-3868, a copy that
// is not temporary, with the view of a fresh record over the stored table and the record's fields.
codeunit 51710 "BVT Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "BVT Log";

    local procedure Seed()
    var
        R: Record "BVT Row";
    begin
        R.DeleteAll();
        AddRow(1, 'A', 1, true);
        AddRow(2, 'B', 2, false);
        AddRow(3, 'C', 1, true);
        Log.Take();
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[50]; NewKind: Integer; NewFlag: Boolean)
    var
        R: Record "BVT Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Kind := NewKind;
        R.Flag := NewFlag;
        R.Insert();
    end;

    // The copy of a stored cell: not temporary, no filter, group 0, every row of the table, the primary key ascending,
    // the Id the record held.
    local procedure Check(ExpectedId: Integer)
    var
        All: Record "BVT Row";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> StrSubstNo('temp=No f={} grp=0 n=%1 key=Id asc=Yes id=%2', All.Count(), ExpectedId) then
            Error('got %1', Got);
    end;

    [Test]
    procedure T01_Group2Filter()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.GroupFilter(2, 0, false);
        Check(7);
    end;

    [Test]
    procedure T02_GroupMinus1Filter()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.GroupFilter(-1, 0, false);
        Check(7);
    end;

    [Test]
    procedure T03_Group4Filter()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.GroupFilter(4, 0, false);
        Check(7);
    end;

    [Test]
    procedure T04a_StandingInGroup2()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.GroupFilter(2, 2, false);
        Check(7);
    end;

    [Test]
    procedure T04b_StandingInGroup2Group0Filter()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.GroupFilter(2, 2, true);
        Check(7);
    end;

    [Test]
    procedure T05_SecondaryKeyRead()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.SecondaryKeyRead();
        Check(7);
    end;

    [Test]
    procedure T06a_SecondaryKeyDescending()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.KeyDescending(true);
        Check(8);
    end;

    [Test]
    procedure T06b_PrimaryKeyDescending()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.KeyDescending(false);
        Check(8);
    end;

    [Test]
    procedure T07a_GetRow()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.GetRow(false);
        Check(7);
    end;

    [Test]
    procedure T07b_GetRowGroup0Filter()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.GetRow(true);
        Check(7);
    end;

    [Test]
    procedure T08a_SetFilterPlaceholder()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.SetFilterRead(false);
        Check(7);
    end;

    [Test]
    procedure T08b_SetFilterKeyExpression()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.SetFilterRead(true);
        Check(7);
    end;

    [Test]
    procedure T09a_InsertedRow()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.WrittenRow(false);
        Check(20);
    end;

    [Test]
    procedure T09b_ModifiedRow()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.WrittenRow(true);
        Check(7);
    end;

    [Test]
    procedure T10a_CopyFromFiltered()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.FromSource(1);
        Check(7);
    end;

    [Test]
    procedure T10b_AssignFromFiltered()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.FromSource(2);
        Check(7);
    end;

    [Test]
    procedure T10c_CopyShareTableFiltered()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.FromSource(3);
        Check(7);
    end;

    [Test]
    procedure T11a_ResetBefore()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.AfterRead(1);
        Check(7);
    end;

    [Test]
    procedure T11b_ClearBefore()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.AfterRead(2);
        Check(9);
    end;

    [Test]
    procedure T11c_InitAfterRead()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.AfterRead(3);
        Check(9);
    end;

    [Test]
    procedure T12a_FindSetLoop()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.FindSetLoop(false, false);
        Check(8);
    end;

    [Test]
    procedure T12b_FindSetForUpdateLoop()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.FindSetLoop(true, false);
        Check(8);
    end;

    [Test]
    procedure T12c_FindSetSecondaryKeyLoop()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.FindSetLoop(false, true);
        Check(8);
    end;

    [Test]
    procedure T13a_GlobalGroup0FindFirst()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.GlobalGroup0FindFirst();
        Check(7);
    end;

    [Test]
    procedure T13b_GlobalAcrossTwoCalls()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.GlobalSetView();
        Helper.GlobalValidate();
        Check(7);
    end;

    [Test]
    procedure T14_PriorValidate()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.PriorValidate();
        Check(7);
    end;

    [Test]
    procedure T15_XrecHandedOn()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.XrecHandOn();
        Check(7);
    end;

    [Test]
    procedure T16a_OnInsert()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.OwnRoutine(1);
        Check(20);
    end;

    [Test]
    procedure T16b_OnModify()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.OwnRoutine(2);
        Check(7);
    end;

    [Test]
    procedure T16c_OnValidateOfOtherField()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.OwnRoutine(3);
        Check(7);
    end;

    [Test]
    procedure T16d_TableProcedure()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.OwnRoutine(4);
        Check(7);
    end;

    [Test]
    procedure T17_PageActionSourceTableTemporary()
    var
        List: TestPage "BVT Temp List";
    begin
        Seed();
        List.OpenView();
        List.GoToKey(7);
        List.SetName.Invoke();
        List.Close();
        Check(7);
    end;
}

// Shapes no cell measures for a temporary Rec: they keep main's answer, the caller's view over the stored table (a codeunit
// of its own, so that a refusal here flags no test of the cells).
codeunit 51711 "BVT Main Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "BVT Log";

    local procedure Seed()
    var
        R: Record "BVT Row";
    begin
        R.DeleteAll();
        AddRow(1, 'A', 1, true);
        AddRow(2, 'B', 2, false);
        AddRow(3, 'C', 1, true);
        Log.Take();
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[50]; NewKind: Integer; NewFlag: Boolean)
    var
        R: Record "BVT Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Kind := NewKind;
        R.Flag := NewFlag;
        R.Insert();
    end;

    local procedure CheckMain(ExpectedId: Integer)
    var
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> StrSubstNo('temp=No f={Kind: 1} grp=0 n=2 key=Id asc=Yes id=%1', ExpectedId) then
            Error('got %1', Got);
    end;

    [Test]
    procedure Main_TemporaryPageOpenedWithPassedRecord()
    var
        T: Record "BVT Row" temporary;
        Helper: Codeunit "BVT Helper";
        List: TestPage "BVT Passed List";
    begin
        Seed();
        Helper.FillTemp(T);
        T.SetRange(Kind, 1);
        List.Trap();
        Page.Run(Page::"BVT Passed List", T);
        List.GoToKey(7);
        List.SetName.Invoke();
        List.Close();
        CheckMain(7);
    end;

    [Test]
    [HandlerFunctions('PassedListHandler')]
    procedure Main_TemporaryRecToTypedPageHandler()
    var
        T: Record "BVT Row" temporary;
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.FillTemp(T);
        T.SetRange(Kind, 1);
        T.FindFirst();
        Page.Run(Page::"BVT Passed List", T);
        CheckMain(7);
    end;

    [PageHandler]
    procedure PassedListHandler(var PassedList: Page "BVT Passed List")
    begin
        PassedList.ValidateRec();
    end;

    [Test]
    procedure Main_RecProcOnTemporaryRec()
    var
        Helper: Codeunit "BVT Helper";
    begin
        Seed();
        Helper.RecProcHandOn();
        CheckMain(7);
    end;
}
