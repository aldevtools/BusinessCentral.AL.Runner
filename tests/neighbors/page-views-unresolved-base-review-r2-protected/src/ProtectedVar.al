// A page customization names a `protected var` of the page it customizes: BC accepts it.
page 50100 "Nb Own Vars"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(NbFlag; Flag) { }
        }
    }

    var
        Flag: Boolean;

    protected var
        ProtectedFlag: Boolean;
}

pagecustomization "Nb Own Vars Cust" customizes "Nb Own Vars"
{
    layout
    {
        modify(NbFlag)
        {
            Editable = ProtectedFlag;
        }
    }
}

pagecustomization "Nb Base Vars Cust" customizes "Nb Base Vars"
{
    layout
    {
        modify(NbFlag)
        {
            Editable = ProtectedFlag;
        }
    }
}

codeunit 50100 "Nb Protected Var Tests"
{
    Subtype = Test;

    [Test]
    procedure AppWithCustomizationOfProtectedVarRuns()
    var
        Total: Integer;
    begin
        Total := 1 + 1;
        if Total <> 2 then
            Error('Expected 2, got %1', Total);
    end;
}
