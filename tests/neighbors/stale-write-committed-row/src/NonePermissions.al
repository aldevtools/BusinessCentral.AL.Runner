// A [TestPermissions] on the None test (N_), on the stale test after it (S_), on both or on neither, and the lock bodies of a
// None test. Every S_ method is the cell and always fails: "OUT=written" when BC took the stale Modify, else BC's own error.
// Name: N = the None test's value, S = the stale test's value; 0 none, D Disabled, R Restrictive, V NonRestrictive,
// I InheritFromTestCodeunit. The method order counts.
codeunit 50144 "SWN Perm Steps"
{
    procedure Seed()
    var
        Row: Record "SWN Seeded";
    begin
        if Row.Get('A') then
            exit;
        Row.PK := 'A';
        Row.Insert();
        Commit();
    end;

    procedure Refused()
    var
        Row: Record "SWN Seeded";
    begin
        Row.PK := 'A';
        asserterror Row.Modify();
        if GetLastErrorCode() <> 'DB:BWTMissing' then
            Error('refused with code %1: %2', GetLastErrorCode(), GetLastErrorText());
    end;

    procedure Stale()
    var
        A: Record "SWN Seeded";
        B: Record "SWN Seeded";
    begin
        B.Get('A');
        A.Get('A');
        A.N += 1;
        A.Modify();
        B.N += 10;
        B.Modify();
        Error('OUT=written');
    end;
}

codeunit 50145 "SWN Perm Disabled Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "SWN Perm Steps";

    [Test]
    procedure M00_Seed()
    begin
        H.Seed();
    end;

    [Test] [TransactionModel(TransactionModel::None)] procedure N01_N0() begin H.Refused(); end;
    [Test] procedure S01_N0_S0() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::Disabled)] procedure N02_ND() begin H.Refused(); end;
    [Test] procedure S02_ND_S0() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::Restrictive)] procedure N03_NR() begin H.Refused(); end;
    [Test] procedure S03_NR_S0() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::NonRestrictive)] procedure N04_NV() begin H.Refused(); end;
    [Test] procedure S04_NV_S0() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::InheritFromTestCodeunit)] procedure N05_NI() begin H.Refused(); end;
    [Test] procedure S05_NI_S0() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N06_N0() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::Disabled)] procedure S06_N0_SD() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N07_N0() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::Restrictive)] procedure S07_N0_SR() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N08_N0() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::NonRestrictive)] procedure S08_N0_SV() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N09_N0() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::InheritFromTestCodeunit)] procedure S09_N0_SI() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::Disabled)] procedure N10_ND() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::Disabled)] procedure S10_ND_SD() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::Restrictive)] procedure N11_NR() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::Restrictive)] procedure S11_NR_SR() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::NonRestrictive)] procedure N12_NV() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::NonRestrictive)] procedure S12_NV_SV() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::Disabled)] procedure N13_ND() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::NonRestrictive)] procedure S13_ND_SV() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::NonRestrictive)] procedure N14_NV() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::Disabled)] procedure S14_NV_SD() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::Disabled)] procedure N15_ND() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::Restrictive)] procedure S15_ND_SR() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::Restrictive)] procedure N16_NR() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::Disabled)] procedure S16_NR_SD() begin H.Stale(); end;
}

codeunit 50146 "SWN Perm Default Tests"
{
    Subtype = Test;

    var
        H: Codeunit "SWN Perm Steps";

    [Test]
    procedure M00_Seed()
    begin
        H.Seed();
    end;

    [Test] [TransactionModel(TransactionModel::None)] procedure N01_N0() begin H.Refused(); end;
    [Test] procedure S01_N0_S0() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::Disabled)] procedure N02_ND() begin H.Refused(); end;
    [Test] procedure S02_ND_S0() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::Restrictive)] procedure N03_NR() begin H.Refused(); end;
    [Test] procedure S03_NR_S0() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::NonRestrictive)] procedure N04_NV() begin H.Refused(); end;
    [Test] procedure S04_NV_S0() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::InheritFromTestCodeunit)] procedure N05_NI() begin H.Refused(); end;
    [Test] procedure S05_NI_S0() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N06_N0() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::Disabled)] procedure S06_N0_SD() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N07_N0() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::Restrictive)] procedure S07_N0_SR() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N08_N0() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::NonRestrictive)] procedure S08_N0_SV() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N09_N0() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::InheritFromTestCodeunit)] procedure S09_N0_SI() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::Disabled)] procedure N10_ND() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::Disabled)] procedure S10_ND_SD() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::Restrictive)] procedure N11_NR() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::Restrictive)] procedure S11_NR_SR() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::NonRestrictive)] procedure N12_NV() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::NonRestrictive)] procedure S12_NV_SV() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::Disabled)] procedure N13_ND() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::NonRestrictive)] procedure S13_ND_SV() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::NonRestrictive)] procedure N14_NV() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::Disabled)] procedure S14_NV_SD() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::Disabled)] procedure N15_ND() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::Restrictive)] procedure S15_ND_SR() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::Restrictive)] procedure N16_NR() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::Disabled)] procedure S16_NR_SD() begin H.Stale(); end;
}

codeunit 50147 "SWN Perm NonR Tests"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    var
        H: Codeunit "SWN Perm Steps";

    [Test]
    procedure M00_Seed()
    begin
        H.Seed();
    end;

    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::Disabled)] procedure N02_ND() begin H.Refused(); end;
    [Test] procedure S02_ND_S0() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N06_N0() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::Disabled)] procedure S06_N0_SD() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::Disabled)] procedure N10_ND() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::Disabled)] procedure S10_ND_SD() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::InheritFromTestCodeunit)] procedure N05_NI() begin H.Refused(); end;
    [Test] procedure S05_NI_S0() begin H.Stale(); end;
}

// Lock bodies under Disabled, no method attribute. BC's own error on an N_ method is the cell "BC refuses this body".
codeunit 50148 "SWN Perm Lock Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "SWN Perm Steps";

    [Test]
    procedure M00_Seed()
    begin
        H.Seed();
    end;

    [Test] [TransactionModel(TransactionModel::None)] procedure N01_UpdLockSetRange() var Row: Record "SWN Seeded"; begin Row.ReadIsolation := IsolationLevel::UpdLock; Row.SetRange(PK, 'A'); end;
    [Test] procedure S01() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N02_UpdLockReset() var Row: Record "SWN Seeded"; begin Row.ReadIsolation := IsolationLevel::UpdLock; Row.Reset(); end;
    [Test] procedure S02() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N03_UpdLockInit() var Row: Record "SWN Seeded"; begin Row.ReadIsolation := IsolationLevel::UpdLock; Row.Init(); end;
    [Test] procedure S03() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N04_RepeatableReadSetRange() var Row: Record "SWN Seeded"; begin Row.ReadIsolation := IsolationLevel::RepeatableRead; Row.SetRange(PK, 'A'); end;
    [Test] procedure S04() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N05_UpdLockGet() var Row: Record "SWN Seeded"; begin Row.ReadIsolation := IsolationLevel::UpdLock; Row.Get('A'); end;
    [Test] procedure S05() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N06_RepeatableReadGet() var Row: Record "SWN Seeded"; begin Row.ReadIsolation := IsolationLevel::RepeatableRead; Row.Get('A'); end;
    [Test] procedure S06() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N07_FindSetTrue() var Row: Record "SWN Seeded"; begin Row.FindSet(true); end;
    [Test] procedure S07() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N08_UpdLockFindSet() var Row: Record "SWN Seeded"; begin Row.ReadIsolation := IsolationLevel::UpdLock; Row.FindSet(); end;
    [Test] procedure S08() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N09_UpdLockFindFirst() var Row: Record "SWN Seeded"; begin Row.ReadIsolation := IsolationLevel::UpdLock; Row.FindFirst(); end;
    [Test] procedure S09() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N10_UpdLockCount() var Row: Record "SWN Seeded"; begin Row.ReadIsolation := IsolationLevel::UpdLock; if Row.Count() = 0 then Error('no row'); end;
    [Test] procedure S10() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N11_UpdLockIsEmpty() var Row: Record "SWN Seeded"; begin Row.ReadIsolation := IsolationLevel::UpdLock; if Row.IsEmpty() then Error('no row'); end;
    [Test] procedure S11() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N12_UpdLockGetMissing() var Row: Record "SWN Seeded"; begin Row.ReadIsolation := IsolationLevel::UpdLock; if Row.Get('Z') then Error('row'); end;
    [Test] procedure S12() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N13_LockTable() var Row: Record "SWN Seeded"; begin Row.LockTable(); end;
    [Test] procedure S13() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N14_LockTableSetRange() var Row: Record "SWN Seeded"; begin Row.LockTable(); Row.SetRange(PK, 'A'); end;
    [Test] procedure S14() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N15_LockTableGet() var Row: Record "SWN Seeded"; begin Row.LockTable(); Row.Get('A'); end;
    [Test] procedure S15() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N16_LockTableFindSet() var Row: Record "SWN Seeded"; begin Row.LockTable(); Row.FindSet(); end;
    [Test] procedure S16() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N17_Get() var Row: Record "SWN Seeded"; begin Row.Get('A'); end;
    [Test] procedure S17() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] procedure N18_Empty() begin end;
    [Test] procedure S18() begin H.Stale(); end;
}
