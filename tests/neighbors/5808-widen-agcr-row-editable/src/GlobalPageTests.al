// A TestPage global to the test codeunit stays open into the next test method (corpus:"LT Y47 QC Left Open"/
// Y47_T12_GlobalVariable_NextTest). The open of the first test reads on past the window; the Last of the second test moves
// over the rows read on (corpus PR 2147 OpenByTest_OpenLog_ReadsOfTheOpen `last`), so the second test passes through the
// assumption too (al-vm pages/open_read_on.rs `note_read_on_used`), not clean.
codeunit 58091 "NB5808 Global Page Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB5808 Log";
        P: TestPage "NB5808 Flat";

    local procedure Check(Cell: Text; Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected [%2] but was [%3]', Cell, Expected, Actual);
    end;

    [Test]
    procedure A_OpenThirtyRows()
    var
        Row: Record "NB5808 Row";
    begin
        Row.FillGroups(10);
        P.OpenEdit();
        Log.Take();
        Check('open', 'H1', P.CodeCtl.Value());
    end;

    [Test]
    procedure B_LastInTheNextTest()
    begin
        Check('last', 'Yes|C10|RC10;RC10;CC10;', Format(P.Last()) + '|' + P.CodeCtl.Value() + '|' + Log.Take());
        P.Close();
    end;
}
