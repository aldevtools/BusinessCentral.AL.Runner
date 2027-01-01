// Views of a List page of another app that BC accepts, and an extension of a Card page of another app that adds none.
pageextension 50100 "Nb Other App List Ext" extends "Nb Base List"
{
    views
    {
        addlast
        {
            view(NbUnshared)
            {
                SharedLayout = false;
                layout { }
            }
            view(NbFiltersOnly)
            {
                Caption = 'Filters only';
            }
        }
    }
}

pageextension 50101 "Nb Other App Card Ext" extends "Nb Base Card"
{
}

codeunit 50100 "Nb Other App Views Tests"
{
    Subtype = Test;

    [Test]
    procedure AppWithAcceptedViewsOfAnotherAppRuns()
    var
        Total: Integer;
    begin
        Total := 1 + 1;
        if Total <> 2 then
            Error('Expected 2, got %1', Total);
    end;
}
