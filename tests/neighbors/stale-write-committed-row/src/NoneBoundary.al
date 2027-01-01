// None tests and the stale write after them, through the page runner of a local BC (standalone; no corpus case for the
// codeunit boundary). Every one raises, whatever the None test did.
codeunit 50127 "SWN Boundary"
{
    procedure TryWrite()
    var
        Row: Record "SWN Seeded";
    begin
        Row.Get('A');
        Row.N += 100;
        Row.Modify();
    end;

    procedure StaleChanged()
    var
        B: Record "SWN Seeded";
    begin
        B.Get('A');
        OtherWrite();
        B.N += 10;
        asserterror B.Modify();
        if GetLastErrorCode() <> 'DB:RecordChanged' then
            Error('code %1: %2', GetLastErrorCode(), GetLastErrorText());
    end;

    local procedure OtherWrite()
    var
        A: Record "SWN Seeded";
    begin
        A.Get('A');
        A.N += 1;
        A.Modify();
    end;
}

codeunit 50128 "SWN Tried Tests"
{
    Subtype = Test;

    var
        Boundary: Codeunit "SWN Boundary";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_None()
    begin
        asserterror Boundary.TryWrite();
    end;

    [Test]
    procedure B_AfterTried_Changed()
    begin
        Boundary.StaleChanged();
    end;
}

codeunit 50129 "SWN Tried Disabled Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Boundary: Codeunit "SWN Boundary";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure A_None()
    begin
        asserterror Boundary.TryWrite();
    end;

    [Test]
    procedure B_AfterTriedDisabled_Changed()
    begin
        Boundary.StaleChanged();
    end;
}

codeunit 50130 "SWN Last Disabled Empty"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure Z_NoneLast()
    begin
    end;
}

codeunit 50131 "SWN Next Disabled Empty"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Boundary: Codeunit "SWN Boundary";

    [Test]
    procedure A_NextDisabledEmpty_Changed()
    begin
        Boundary.StaleChanged();
    end;
}

codeunit 50132 "SWN Last Disabled Tried"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Boundary: Codeunit "SWN Boundary";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure Z_NoneLast()
    begin
        asserterror Boundary.TryWrite();
    end;
}

codeunit 50133 "SWN Next Disabled Tried"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Boundary: Codeunit "SWN Boundary";

    [Test]
    procedure A_NextDisabledTried_Changed()
    begin
        Boundary.StaleChanged();
    end;
}

codeunit 50134 "SWN Last Default Empty"
{
    Subtype = Test;

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure Z_NoneLast()
    begin
    end;
}

codeunit 50135 "SWN Next Default Empty"
{
    Subtype = Test;

    var
        Boundary: Codeunit "SWN Boundary";

    [Test]
    procedure A_NextDefaultEmpty_Changed()
    begin
        Boundary.StaleChanged();
    end;
}

codeunit 50136 "SWN Last Default Tried"
{
    Subtype = Test;

    var
        Boundary: Codeunit "SWN Boundary";

    [Test]
    [TransactionModel(TransactionModel::None)]
    procedure Z_NoneLast()
    begin
        asserterror Boundary.TryWrite();
    end;
}

codeunit 50137 "SWN Next Default Tried"
{
    Subtype = Test;

    var
        Boundary: Codeunit "SWN Boundary";

    [Test]
    procedure A_NextDefaultTried_Changed()
    begin
        Boundary.StaleChanged();
    end;
}
