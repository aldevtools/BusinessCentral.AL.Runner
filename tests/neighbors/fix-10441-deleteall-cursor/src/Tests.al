// The DeleteAll statements whose rows keep main's snapshot, read before the first row runs, so a view change in a row
// does not end the loop: RecordRef.DeleteAll and a caller with its own load list, which no cell measures (the tests
// report only that a row ran), and the rows left after row code set the load fields.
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

    // DeleteAll(true), row 1 setting Rec's load fields: the rows left run as main's snapshot runs them (BC's next-row load
    // after SetLoadFields in row code is not modelled), and every row runs, as BC runs them (corpus PR 2032
    // DeleteAllRowViewTests.al DeleteAllTrue_SetLoadFieldsNoteInFirst_NextRowsGrpLoaded).
    [Test]
    procedure RowLoadFields_DeleteAllTrue_RowsLeftRunAsMain()
    var
        R: Record "NDC Row";
        Log: Codeunit "NDC Log";
    begin
        Seed(2);
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        if Log.Get() <> '1;2;' then
            Error('rows run: %1', Log.Get());
    end;

    // DeleteAll(true) of rows 1 to 5, row 1 narrowing Rec's view to rows 1, 4 and 5, row 4 setting Rec's load fields: the
    // rows left are the cursor's, row 5 only, after row 4 (rows 2 and 3 stay), not main's rows 2, 3 and 5 after row 4.
    [Test]
    procedure NarrowedThenLoadFields_DeleteAllTrue_RowsLeftAreTheCursors()
    var
        R: Record "NDC Row";
        Log: Codeunit "NDC Log";
        i: Integer;
    begin
        R.DeleteAll(false);
        for i := 1 to 5 do begin
            R."Entry No." := i;
            R.Mode := 0;
            if i = 1 then
                R.Mode := 3;
            if i = 4 then
                R.Mode := 2;
            R.Insert(false);
        end;
        Log.Reset();
        R.SetRange("Entry No.", 1, 5);
        R.DeleteAll(true);
        R.Reset();
        if Log.Get() + Format(R.Count()) <> '1;4;5;2' then
            Error('rows run: %1, rows left: %2', Log.Get(), R.Count());
    end;

    // DeleteAll(true) of a filtered caller with the Global Triggers' OnDatabaseDelete on: the rows run on main's snapshot,
    // and a Validate in the own OnDelete gets xRec as the row as read with the caller's filters, as #10410's row copy.
    [Test]
    procedure GlobalTriggers_DeleteAllTrue_OwnValidateRowCopy()
    var
        R: Record "NDC Own";
        Log: Codeunit "NDC Log";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        R."Entry No." := 2;
        R.Note := 'ROW2';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        if Log.Get() <> 'ROW1/Entry No.: 1..2;ROW2/Entry No.: 1..2;' then
            Error('xRec: %1', Log.Get());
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
