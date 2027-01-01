// A test whose name ends in _Changed expects DB:RecordChanged, so it fails on main. Every other test expects the write to be
// accepted, which is main's answer.

// First codeunit of the run: the rows of the install codeunit, before the session's first Commit.
codeunit 50120 "SWN Seeded Tests"
{
    Subtype = Test;

    [Test]
    procedure A_InstallSeededRow_Changed()
    var
        B: Record "SWN Seeded";
        A: Record "SWN Seeded";
    begin
        // A row that install code wrote is committed before the test: BC raises (standalone run, no corpus case).
        B.Get('A');
        A.Get('A');
        A.N += 1;
        A.Modify();
        B.N += 10;
        asserterror B.Modify();
        if GetLastErrorCode() <> 'DB:RecordChanged' then
            Error('code %1: %2', GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure B_RowsOfInstallCodeWritten()
    var
        Row: Record "SWN Inst";
    begin
        Row.Get('A');
        if Row.N <> 11 then
            Error('N %1', Row.N);
    end;
}

codeunit 50121 "SWN Tests"
{
    Subtype = Test;

    var
        Cells: Codeunit "SWN Cells";

    [Test]
    procedure Control_Get_Changed()
    var
        B: Record "SWN Row";
    begin
        Cells.Seed(2);
        B.Get('A');
        Cells.AWrite('A');
        Cells.ExpectChanged(B);
    end;

    [Test]
    procedure FindFirst_60Rows_Changed()
    var
        B: Record "SWN Row";
    begin
        Cells.Seed(60);
        B.FindFirst();
        Cells.AWrite('A');
        Cells.ExpectChanged(B);
    end;

    [Test]
    procedure FindSet_60Rows_NoNext_Changed()
    var
        B: Record "SWN Row";
    begin
        Cells.Seed(60);
        B.FindSet();
        Cells.AWrite('A');
        Cells.ExpectChanged(B);
    end;

    [Test]
    procedure Next_OneStep_Changed()
    var
        B: Record "SWN Row";
    begin
        Cells.Seed(3);
        B.FindSet();
        B.Next();
        Cells.AWrite(B.PK);
        Cells.ExpectChanged(B);
    end;

    // corpus PR 3180, "LT SW Loop Tests": any number and size of Next steps.
    [Test]
    procedure Next_TwoSteps_Changed()
    var
        B: Record "SWN Row";
    begin
        Cells.Seed(3);
        B.FindSet();
        B.Next();
        B.Next();
        Cells.AWrite(B.PK);
        Cells.ExpectChanged(B);
    end;

    [Test]
    procedure Next_2_Changed()
    var
        B: Record "SWN Row";
    begin
        Cells.Seed(3);
        B.FindSet();
        B.Next(2);
        Cells.AWrite(B.PK);
        Cells.ExpectChanged(B);
    end;

    [Test]
    procedure Next_FromGet_Changed()
    var
        B: Record "SWN Row";
    begin
        Cells.Seed(3);
        B.Get('A');
        B.Next();
        Cells.AWrite(B.PK);
        Cells.ExpectChanged(B);
    end;

    // corpus PR 3180, "LT SW Model Tests" CommittedRow_RecordRefGetBySystemId_Raises.
    [Test]
    procedure RecordRefGetBySystemId_Changed()
    var
        B: Record "SWN Row";
        Seen: Record "SWN Row";
        Ref: RecordRef;
        F: FieldRef;
        V: Integer;
    begin
        Cells.Seed(2);
        Seen.Get('A');
        Ref.Open(Database::"SWN Row");
        Ref.GetBySystemId(Seen.SystemId);
        Cells.AWrite('A');
        F := Ref.Field(2);
        V := F.Value();
        F.Value := V + 10;
        asserterror Ref.Modify();
        if GetLastErrorCode() <> 'DB:RecordChanged' then
            Error('code %1: %2', GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure ReadInOnModify_Kept()
    var
        T: Record "SWN Trig";
    begin
        Cells.Seed(2);
        T.Get('TRIG');
        T.N += 1;
        T.Modify(true);
    end;

    [Test]
    procedure ReadInOnBeforeModifySubscriber_Kept()
    var
        S: Record "SWN Sub";
    begin
        Cells.Seed(2);
        S.Get('TRIG');
        S.N += 1;
        S.Modify(true);
    end;

    [Test]
    procedure ReadInModifyAllTrigger_Kept()
    var
        T: Record "SWN Trig";
    begin
        Cells.Seed(2);
        T.SetRange(PK, 'TRIG');
        T.ModifyAll(N, 5, true);
    end;

    [Test]
    procedure PageRecGet_Kept()
    var
        P: TestPage "SWN Card";
    begin
        Cells.Seed(2);
        P.OpenEdit();
        P.RecGet.Invoke();
    end;

    [Test]
    procedure PageRecPassedByVar_Kept()
    var
        P: TestPage "SWN Card";
    begin
        Cells.Seed(2);
        P.OpenEdit();
        P.RecPassed.Invoke();
    end;

    [Test]
    procedure PageRecAssigned_Kept()
    var
        P: TestPage "SWN Card";
    begin
        Cells.Seed(2);
        P.OpenEdit();
        P.CopyOfRec.Invoke();
    end;

    [Test]
    procedure PageSelectionFilterAfterFind_Kept()
    var
        P: TestPage "SWN Card";
    begin
        // The page's buffer goes into the variable after its own FindFirst: a copy of a page buffer drops the fact.
        Cells.Seed(1);
        P.OpenEdit();
        P.GetRec.Invoke();
    end;

    [Test]
    procedure ReportDataItemRow_Kept()
    begin
        Cells.Seed(2);
        Report.Run(Report::"SWN Report");
    end;

    [Test]
    procedure ReadIsolationOnAFirst_Kept()
    var
        A: Record "SWN Row";
        B: Record "SWN Row";
    begin
        Cells.Seed(2);
        A.ReadIsolation := IsolationLevel::UpdLock;
        B.Get('A');
        A.Get('A');
        A.N += 1;
        A.Modify();
        Cells.BWrite(B);
    end;

    [Test]
    procedure ReadIsolationOnAAfter_Kept()
    var
        A: Record "SWN Row";
        B: Record "SWN Row";
    begin
        Cells.Seed(2);
        B.Get('A');
        A.ReadIsolation := IsolationLevel::ReadUncommitted;
        A.Get('A');
        A.N += 1;
        A.Modify();
        Cells.BWrite(B);
    end;

    [Test]
    procedure RecordRefInsertAsOtherWrite_Kept()
    var
        A: Record "SWN Row";
        B: Record "SWN Row";
        Ref: RecordRef;
    begin
        Cells.Seed(2);
        B.Get('A');
        A.Get('A');
        A.Delete();
        Ref.GetTable(A);
        Ref.Insert();
        Cells.BWrite(B);
    end;

    [Test]
    procedure OtherWriteModifyAllRowByRow_Kept()
    var
        A: Record "SWN Trig";
        B: Record "SWN Trig";
    begin
        Cells.Seed(2);
        B.Get('A');
        A.SetRange(PK, 'A');
        A.ModifyAll(N, 7, true);
        B.N += 10;
        B.Modify();
    end;

    [Test]
    procedure RolledBackBeforeRead_Kept()
    var
        B: Record "SWN Row";
    begin
        Cells.Seed(2);
        asserterror Error('x');
        B.Get('A');
        Cells.AWrite('A');
        Cells.BWrite(B);
    end;

    [Test]
    procedure LockTimeoutChanged_Kept()
    var
        B: Record "SWN Row";
    begin
        Cells.Seed(2);
        LockTimeout(false);
        B.Get('A');
        Cells.AWrite('A');
        Cells.BWrite(B);
        LockTimeout(true);
    end;

    [Test]
    procedure OtherCompany_Kept()
    var
        Comp: Record Company;
        A: Record "SWN Row";
        B: Record "SWN Row";
    begin
        Cells.Seed(2);
        Comp.Name := 'SWNOTHER';
        if Comp.Insert() then;
        A.ChangeCompany('SWNOTHER');
        A.DeleteAll();
        A.PK := 'A';
        A.N := 1;
        A.Insert();
        Commit();
        B.ChangeCompany('SWNOTHER');
        B.Get('A');
        A.Get('A');
        A.N += 1;
        A.Modify();
        Cells.BWrite(B);
    end;

    [Test]
    procedure TemporaryTable_Kept()
    var
        A: Record "SWN Row" temporary;
        B: Record "SWN Row" temporary;
    begin
        Cells.Seed(2);
        A.PK := 'A';
        A.Insert();
        B.Copy(A, true);
        B.Get('A');
        A.N := 5;
        A.Modify();
        B.N := 10;
        B.Modify();
    end;

    [Test]
    procedure OtherSessionWrite_Kept()
    var
        B: Record "SWN Row";
        Id: Integer;
    begin
        Cells.Seed(2);
        B.Get('A');
        StartSession(Id, Codeunit::"SWN Other Session");
        Cells.BWrite(B);
    end;

    [Test]
    procedure DeleteTrueWithOnDelete_Kept()
    var
        A: Record "SWN Trig";
        B: Record "SWN Trig";
    begin
        Cells.Seed(2);
        B.Get('A');
        A.Get('A');
        A.N += 1;
        A.Modify();
        B.Delete(true);
    end;

    [Test]
    procedure ReadAfterWriteOfOtherTable_Changed()
    var
        T: Record "SWN Trig";
        B: Record "SWN Row";
    begin
        Cells.Seed(2);
        T.Get('A');
        T.N += 1;
        T.Modify(true);
        B.Get('A');
        Cells.AWrite('A');
        Cells.ExpectChanged(B);
    end;

    // A page save. The Card that a test opened for editing is the one measured page; every other page keeps main's answer.
    [Test]
    procedure CardSave_Changed()
    var
        P: TestPage "SWN Card Plain";
    begin
        Cells.Seed(2);
        P.OpenEdit();
        Cells.AWrite('A');
        asserterror
        begin
            P.N.SetValue(99);
            P.Close();
        end;
        if GetLastErrorCode() <> 'TestWrapped' then
            Error('code %1: %2', GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure ListPageSave_Kept()
    var
        P: TestPage "SWN List";
    begin
        Cells.Seed(2);
        P.OpenEdit();
        Cells.AWrite('A');
        P.N.SetValue(99);
        P.Close();
    end;

    [Test]
    procedure CardWithPartSave_Kept()
    var
        P: TestPage "SWN Card Part";
    begin
        Cells.Seed(2);
        P.OpenEdit();
        Cells.AWrite('A');
        P.N.SetValue(99);
        P.Close();
    end;

    [Test]
    procedure CardWithPageCodeSave_Kept()
    var
        P: TestPage "SWN Card Code";
    begin
        Cells.Seed(2);
        P.OpenEdit();
        Cells.AWrite('A');
        P.N.SetValue(99);
        P.Close();
    end;

    [Test]
    procedure CardOverTableWithTriggersSave_Kept()
    var
        P: TestPage "SWN Card Trig";
        T: Record "SWN Trig";
    begin
        Cells.Seed(2);
        P.OpenEdit();
        T.Get('A');
        T.N += 1;
        T.Modify();
        P.N.SetValue(99);
        P.Close();
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure CardRunByCodeSave_Kept()
    begin
        Cells.Seed(2);
        Page.Run(Page::"SWN Card Plain");
    end;

    [PageHandler]
    procedure CardHandler(var P: TestPage "SWN Card Plain")
    begin
        Cells.AWrite('A');
        P.N.SetValue(99);
        P.Close();
    end;

    // Last: main and head refuse it, and every test after a refused one is flagged.
    [Test]
    procedure RenameWithOnRename_Kept()
    var
        A: Record "SWN Trig";
        B: Record "SWN Trig";
    begin
        Cells.Seed(2);
        B.Get('A');
        A.Get('A');
        A.N += 1;
        A.Modify();
        B.Rename('Z');
    end;
}
