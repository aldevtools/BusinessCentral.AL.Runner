// Neighbor shapes that keep the refusal of main: no cell of BC measures them.

codeunit 50100 "HXV Refused Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RaisedInSourceExpression_EqOne()
    var
        P: TestPage "HXV Host Source";
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=1');
        P.Close();
    end;

    [Test]
    procedure RaisedByUnknownCaller_EqOne()
    var
        P: TestPage "HXV Host Other";
        Caller: Codeunit "HXV Caller";
    begin
        Caller.Go();
        P.OpenEdit();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=1');
        P.Close();
    end;
}

// The interface is called in an app that does not depend on the app of the implementation
codeunit 50101 "HXV Iface Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RaisedThroughInterfaceOfLowerApp_EqOne()
    var
        P: TestPage "HXV Host Iface";
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=1');
        P.Close();
    end;
}
