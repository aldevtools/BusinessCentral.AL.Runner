// The ModifyAll, None test, page action and page move rows. A test whose name ends in _Changed expects the stale write to
// raise; every other test expects main's answer. Each was measured on a local BC of the 28 series (no corpus case yet).
codeunit 50122 "SWN Sweep Tests"
{
    Subtype = Test;

    var
        Cells: Codeunit "SWN Cells";

    local procedure Sweep(var B: Record "SWN Row")
    var
        A: Record "SWN Row";
    begin
        A.SetRange(PK, B.PK);
        A.ModifyAll(N, 5);
        B.N += 10;
        asserterror B.Modify();
        if GetLastErrorText() <> 'Sorry, we just updated this page. Reopen it, and try again.' then
            Error('code %1: %2', GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure ModifyAll_AfterFindFirst_Changed()
    var
        B: Record "SWN Row";
    begin
        Cells.Seed(2);
        B.FindFirst();
        Sweep(B);
    end;

    [Test]
    procedure ModifyAll_AfterFindSetNext_Changed()
    var
        B: Record "SWN Row";
    begin
        Cells.Seed(3);
        B.FindSet();
        B.Next();
        Sweep(B);
    end;

    [Test]
    procedure PageActionStaleLocalVariable_Changed()
    var
        P: TestPage "SWN Card";
    begin
        Cells.Seed(2);
        P.OpenEdit();
        asserterror P.LocalStale.Invoke();
        if GetLastErrorCode() <> 'TestWrapped:CSide' then
            Error('code %1: %2', GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure CardSaveByGoToKey_Kept()
    var
        P: TestPage "SWN Card Plain";
    begin
        Cells.Seed(2);
        P.OpenEdit();
        Cells.AWrite('A');
        P.N.SetValue(99);
        P.GoToKey('B102');
    end;
}

// The method order matters: the None test runs right before the stale write.
codeunit 50123 "SWN None Tests"
{
    Subtype = Test;

    var
        Cells: Codeunit "SWN Cells";

    [Test]
    procedure A_Seed()
    begin
        Cells.Seed(2);
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure B_None()
    begin
    end;

    [Test]
    procedure C_AfterNone_Changed()
    var
        B: Record "SWN Row";
    begin
        B.Get('A');
        Cells.AWrite('A');
        Cells.ExpectChanged(B);
    end;
}

codeunit 50124 "SWN None Disabled Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Cells: Codeunit "SWN Cells";

    [Test]
    procedure A_Seed()
    begin
        Cells.Seed(2);
    end;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure B_None()
    begin
    end;

    [Test]
    procedure C_AfterNoneDisabled_Changed()
    var
        B: Record "SWN Row";
    begin
        B.Get('A');
        Cells.AWrite('A');
        Cells.ExpectChanged(B);
    end;
}
