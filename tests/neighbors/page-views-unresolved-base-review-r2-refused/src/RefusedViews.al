// A view added to a Card page of another app: BC gives AL0537, and AL0577 for its layout (al-runner issue 12907).
pageextension 50100 "Nb Other App Card Views Ext" extends "Nb Base Card"
{
    views
    {
        addlast
        {
            view(NbShared)
            {
                layout { }
            }
        }
    }
}

codeunit 50100 "Nb Refused Views Tests"
{
    Subtype = Test;

    [Test]
    procedure AppWithViewsOnAnotherAppCardPage()
    var
        Total: Integer;
    begin
        Total := 1 + 1;
        if Total <> 2 then
            Error('Expected 2, got %1', Total);
    end;
}
