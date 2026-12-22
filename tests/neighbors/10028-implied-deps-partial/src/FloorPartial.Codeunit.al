// al-runner issue 10028: an app with platform and application that declares a System Application stand-in only, not
// the Base stand-in (deps/). Not the form corpus PR 1843 measures.
codeunit 50291 "NB Floor Partial Tests"
{
    Subtype = Test;

    // Uses a table of the declared app.
    [Test]
    procedure UsesTableOfDeclaredApp()
    var
        Setup: Record "NB SysApp Setup";
    begin
        Setup.Code := 'A';
        Setup.Insert();
        Setup.Get('A');
    end;

    // Uses a table of the app the aggregate depends on, not declared.
    [Test]
    procedure UsesTableOfUndeclaredAggregateDependency()
    var
        Item: Record "NB Base Item";
    begin
        Item."No." := 'A';
        Item.Insert();
        Item.Get('A');
    end;

    // Uses nothing of another app.
    [Test]
    procedure UsesOwnCodeOnly()
    begin
        if 1 + 1 <> 2 then
            Error('arithmetic');
    end;
}
