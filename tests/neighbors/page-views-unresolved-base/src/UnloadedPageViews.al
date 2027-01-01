// al-runner issue 12907: views on a page of an app this run does not load. The shapes BC accepts keep compiling.
pageextension 50100 "Nb Unloaded Views Ext" extends "Customer List"
{
    views
    {
        addfirst
        {
            view(NbUnshared)
            {
                SharedLayout = false;
                layout
                {
                    modify(Name) { Visible = false; }
                }
            }
            view(NbFiltersOnly)
            {
                Caption = 'Filters only';
            }
        }
    }
}

codeunit 50100 "Nb Unloaded Views Tests"
{
    Subtype = Test;

    [Test]
    procedure AppWithAcceptedViewsRuns()
    var
        Total: Integer;
    begin
        Total := 1 + 1;
        if Total <> 2 then
            Error('Expected 2, got %1', Total);
    end;
}
