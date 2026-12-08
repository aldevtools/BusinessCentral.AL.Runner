// The DeleteAll statements whose rows keep main's snapshot, read before the first row runs, so a view change in a row
// does not end the loop: RecordRef.DeleteAll, and a caller with its own load list. No cell measures these (corpus PR
// 2032 measures DeleteAll of AL code on a Record variable without one), so the tests report only that a row ran.
codeunit 70804 "NDC Tests"
{
    Subtype = Test;

    // RecordRef.DeleteAll(true): row 1 sets Rec's view to its own row; the rows read first run.
    [Test]
    procedure RecordRef_DeleteAllTrue_RowsReadFirstRun()
    var
        R: Record "NDC Row";
        RR: RecordRef;
        Log: Codeunit "NDC Log";
    begin
        Seed(1);
        R.SetRange("Entry No.", 1, 2);
        RR.GetTable(R);
        RR.DeleteAll(true);
        if Log.Get() = '' then
            Error('no row ran');
    end;

    // DeleteAll(true) on a caller with a load list of its own (SetLoadFields(Mode)), row 1 setting Rec's view to its own
    // row: no cell measures a caller's load list (corpus PR 2032 lists it as not measured), so the rows read first run.
    [Test]
    procedure CallerLoadFields_DeleteAllTrue_RowsReadFirstRun()
    var
        R: Record "NDC Row";
        Log: Codeunit "NDC Log";
    begin
        Seed(1);
        R.SetLoadFields(Mode);
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        if Log.Get() = '' then
            Error('no row ran');
    end;

    // Rows 1 and 2 of "NDC Row", row 1 in mode Mode1; the log empty.
    local procedure Seed(Mode1: Integer)
    var
        R: Record "NDC Row";
        Log: Codeunit "NDC Log";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Mode := Mode1;
        R.Insert(false);
        R."Entry No." := 2;
        R.Mode := 0;
        R.Insert(false);
        Log.Reset();
    end;
}
