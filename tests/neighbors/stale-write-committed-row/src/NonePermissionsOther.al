// The other two codeunit values with a [TestPermissions] on one of the two methods or on both (names as in NonePermissions.al).
codeunit 50149 "SWN Perm Restr Tests"
{
    Subtype = Test;
    TestPermissions = Restrictive;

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
    [Test] [TransactionModel(TransactionModel::None)] procedure N06_N0() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::Disabled)] procedure S06_N0_SD() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::Disabled)] procedure N10_ND() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::Disabled)] procedure S10_ND_SD() begin H.Stale(); end;
}

codeunit 50150 "SWN Perm Inherit Tests"
{
    Subtype = Test;
    TestPermissions = InheritFromTestCodeunit;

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
    [Test] [TransactionModel(TransactionModel::None)] procedure N06_N0() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::Disabled)] procedure S06_N0_SD() begin H.Stale(); end;
    [Test] [TransactionModel(TransactionModel::None)] [TestPermissions(TestPermissions::Disabled)] procedure N10_ND() begin H.Refused(); end;
    [Test] [TestPermissions(TestPermissions::Disabled)] procedure S10_ND_SD() begin H.Stale(); end;
}
