// A subscriber that an extension's OnAfterValidate raises moves Rec, then a '=' filter. No Business Central cell measures
// this: the head refuses it, as main does.

codeunit 80151 "XA HXW Pick Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure MovedAfterValidate_Bool()
    var
        P: TestPage "XA HXW Pick Host";
    begin
        P.OpenEdit();
        P.PickCtl.SetValue('Order');
        P.Fill.Invoke();
        P.Filter.SetFilter(IsHist, '=1');
        P.Close();
    end;
}
