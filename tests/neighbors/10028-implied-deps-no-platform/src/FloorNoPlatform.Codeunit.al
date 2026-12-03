// al-runner issue 10028: an app with application and no platform, no dependencies. Not the form corpus PR 1843
// measures. The aggregate and its dependency are stand-ins (deps/).
codeunit 50291 "NB Floor No Platform Tests"
{
    Subtype = Test;

    // Uses a table of the app the aggregate depends on, without declaring it.
    [Test]
    procedure UsesTableOfAggregateDependency()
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
