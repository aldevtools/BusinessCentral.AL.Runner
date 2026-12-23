codeunit 50120 "MG NoHandler Tests"
{
    Subtype = Test;

    [Test]
    procedure NoModalHandler_ClearsTheVariable()
    var
        Assert: Codeunit Assert;
        P: Page "MG Plain";
    begin
        P.SetG(5);
        P.LookupMode(true);
        asserterror P.RunModal();
        Assert.AreEqual('0 No MissingUIHandler', StrSubstNo('%1 %2 %3', P.GetG(), P.LookupMode(), GetLastErrorCode()), 'after');
    end;
}
