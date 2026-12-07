// What a DeleteAll that is not a DeleteAll(true) statement of AL code on a Record variable does: it keeps main's rows,
// read before the first row runs, so a view change in a row does not end the loop. No cell measures these (corpus PR
// 2032 measures DeleteAll(true) of AL code on a Record variable), so the tests report only that a row ran.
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

    // DeleteAll(false) with an OnBeforeDeleteEvent subscriber that sets Rec's view to its own row: the rows read first
    // run.
    [Test]
    procedure DeleteAllFalse_Subscriber_RowsReadFirstRun()
    var
        E: Record "NDC Evt";
        Log: Codeunit "NDC Log";
    begin
        E.DeleteAll(false);
        E."Entry No." := 1;
        E.Mode := 1;
        E.Insert(false);
        E."Entry No." := 2;
        E.Mode := 0;
        E.Insert(false);
        Log.Reset();
        E.SetRange("Entry No.", 1, 2);
        E.DeleteAll(false);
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
