// Review round 1 neighbors: (owner, other holder) pairs corpus PR 1672 does not measure. The probe measures a
// SingleInstance owner only with a test-codeunit or SingleInstance holder (SelfSess_HolderClearAll
// ClearSharedCodeunitSelfHold.al:405, SIOwner_Sess_ClearAll :740), a Subtype Normal owner only with no holder or a
// SingleInstance holder (:718, :687), and the store's own ClearAll only with the test global and a SingleInstance
// global (SelfSess_StoreClearAllSelf :432). Both binaries refuse.
codeunit 88212 "CSR SI Owner Self"
{
    SingleInstance = true;

    var
        S: Codeunit "CSH Self Store";
        Marker: Integer;

    procedure Reset()
    begin
        Clear(S);
    end;

    procedure InitSelf()
    begin
        S.Init(S);
    end;

    procedure SetValue(NewValue: Integer)
    begin
        S.SetValue(NewValue);
        Marker := 1;
    end;

    procedure GetValue(): Integer
    begin
        exit(S.GetValue());
    end;

    procedure ClearAllGlobals()
    begin
        ClearAll();
    end;
}

codeunit 88213 "CSR Normal Owner"
{
    Subtype = Normal;

    var
        S: Codeunit "CSH Self Store";
        Marker: Integer;

    procedure TakeFromHolder(var H: Codeunit "CSH Self Holder")
    begin
        H.GetSale(S);
    end;

    procedure SetValue(NewValue: Integer)
    begin
        S.SetValue(NewValue);
        Marker := 1;
    end;

    procedure GetValue(): Integer
    begin
        exit(S.GetValue());
    end;

    procedure ClearAllGlobals()
    begin
        ClearAll();
    end;
}

codeunit 88214 "CSR Holder Pairs"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        S: Codeunit "CSH Self Store";

    local procedure Check(Actual: Integer; Expected: Integer)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure SIOwner_NoHolder_ClearAll()
    var
        Owner: Codeunit "CSR SI Owner Self";
    begin
        Owner.Reset();
        Owner.InitSelf();
        Owner.SetValue(42);
        Owner.ClearAllGlobals();
        Check(Owner.GetValue(), 0);
        Owner.Reset();
    end;

    [Test]
    procedure NormalOwner_PlainHolder_ClearAll()
    var
        Owner: Codeunit "CSR Normal Owner";
        H: Codeunit "CSH Self Holder";
    begin
        H.Start();
        Owner.TakeFromHolder(H);
        Owner.SetValue(42);
        Owner.ClearAllGlobals();
        Check(Owner.GetValue(), 0);
    end;

    [Test]
    procedure StoreClearAllSelf_TestGlobalOnly()
    begin
        Clear(S);
        S.Init(S);
        S.SetValue(42);
        S.ClearAllSelf();
        Check(S.GetValue(), 0);
    end;
}
