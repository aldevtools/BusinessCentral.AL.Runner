// Review round 2 neighbor: the test-codeunit holder of a self-holding store is a variable of another test codeunit, not
// the test codeunit that runs the test. Corpus PR 1672 measures only the global of the running test codeunit
// (SelfSess_HolderClearAll ClearSharedCodeunitSelfHold.al:405, SelfSess_StoreClearAllSelf :432). Main refuses; the ClearAll
// walk (assumption clear-all-walk) serves it: see differences.tsv.
codeunit 88220 "CSR Other Test Holder"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        S: Codeunit "CSH Self Store";

    procedure TakeFrom(var Sess: Codeunit "CSH Self Sess A")
    begin
        Sess.GetSale(S);
    end;

    procedure SetValue(NewValue: Integer)
    begin
        S.SetValue(NewValue);
    end;

    procedure GetValue(): Integer
    begin
        exit(S.GetValue());
    end;
}

codeunit 88221 "CSR Other Test Holders"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Check(Actual: Integer; Expected: Integer)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure OtherTestCodeunitHolder()
    var
        Sess: Codeunit "CSH Self Sess A";
        Other: Codeunit "CSR Other Test Holder";
    begin
        Sess.Reset();
        Sess.Start();
        Other.TakeFrom(Sess);
        Other.SetValue(42);
        Sess.ClearAllSess();
        Check(Other.GetValue(), 0);
        Sess.Reset();
    end;
}
