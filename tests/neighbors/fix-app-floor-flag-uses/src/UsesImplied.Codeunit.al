// An app with platform and application floors and no dependencies list that uses a table of an app it sees only
// through the implied dependencies (stand-ins in deps/). On the corpus path its compile uses an implied dependency,
// so the run keeps the application-floor-implies-dependencies flag (al-sema workspace/implied_use.rs).
codeunit 50291 "NB Floor Uses Implied Tests"
{
    Subtype = Test;

    [Test]
    procedure UsesTableOfImpliedApp()
    var
        Item: Record "NB Base Item";
    begin
        Item."No." := 'A';
        Item.Insert();
        if not Item.Get('A') then
            Error('not found');
    end;
}
