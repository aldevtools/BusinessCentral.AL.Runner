// Review round 1 neighbors: a second instance of the store's codeunit, linked by no call, written before the ClearAll.
// No cell of corpus PR 1672 measures a written one; the expected value is the probe's fact text ("NoInit: the ClearAll
// does not touch it"), not a measurement. Both binaries refuse.
codeunit 88210 "CSR Second Instance"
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
    procedure NoInit_MyselfWritten_ClearAll()
    var
        Sess: Codeunit "CSH Self Sess A";
    begin
        Sess.Reset();
        Clear(S);
        Sess.GetSale(S);
        S.SetValue(42);
        S.SetViaMyself(9);
        ClearAll();
        Check(S.GetViaMyself(), 9);
    end;
}

codeunit 88211 "CSR Second Line"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        S: Codeunit "CSH Line Store";

    [Test]
    procedure LineNoInit_StoreWritten_ClearAll()
    var
        Sess: Codeunit "CSH Line Sess";
    begin
        Sess.Reset();
        Clear(S);
        Sess.GetSale(S);
        S.SetValue(42);
        S.SetViaLine(9);
        S.SetLineVal(3);
        ClearAll();
        if S.State() <> 'v=0 myself=0 line=9 lval=0' then
            Error('after %1', S.State());
    end;
}
