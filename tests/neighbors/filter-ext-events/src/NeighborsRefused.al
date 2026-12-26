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

    [Test]
    procedure ExtensionEventWithSender_EqOne()
    var
        P: TestPage "HXV Host Sender";
    begin
        P.OpenEdit();
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=1');
        P.Close();
    end;
}
