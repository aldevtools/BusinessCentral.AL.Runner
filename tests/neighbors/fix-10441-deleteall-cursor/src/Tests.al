// The DeleteAll statements whose rows keep main's snapshot, read before the first row runs, so a view change in a row
// does not end the loop: RecordRef.DeleteAll, a caller with its own load list, a caller ChangeCompany moved to another
// company with a delete subscriber or a second filter or called to its own, a table with DataPerCompany = false in
// another company and a TableType = Temporary table with a delete subscriber, which no cell measures (the tests report
// only that a row ran); the rows left as main runs a row after a row no cell measures (load fields that read no field
// outside them or under another caller, an act in another company the cells do not run); the cursor's rows in another
// company, on a TableType = Temporary table and after load fields a row set (corpus PR 2032 DeleteAllRowViewTests.al
// at 6acb0cd2).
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

    // DeleteAll(true) of rows 1 to 3, row 1 setting Rec's load fields to Mode: row 2 is read under them, and its code reads
    // no field outside them, after which no cell measures how BC reads a row; row 3 runs as main's snapshot runs it, and
    // every row runs, as BC runs them (corpus PR 2032 DeleteAllRowViewTests.al:1335
    // DeleteAllTrue_SetLoadFieldsNoteInFirst_NextRowsGrpLoaded).
    [Test]
    procedure RowLoadFields_DeleteAllTrue_RowsLeftRunAsMain()
    var
        R: Record "NDC Row";
        Log: Codeunit "NDC Log";
    begin
        Seed(2);
        R."Entry No." := 3;
        R.Mode := 0;
        R.Insert(false);
        R.SetRange("Entry No.", 1, 3);
        R.DeleteAll(true);
        if Log.Get() <> '1;2;3;' then
            Error('rows run: %1', Log.Get());
    end;

    // DeleteAll(true) of rows 1 to 3 under 1..3, row 1 setting Rec's load fields to Note: row 2 is read under them with the
    // caller's filter (Grp not loaded), reads Mode outside them, and row 3 is read whole (corpus PR 2032
    // DeleteAllRowViewTests.al:1360 DeleteAllTrue_SetLoadFieldsNoteModeInFirst_NextRowGrpNotLoaded, row 2 `ld=n`, row 3
    // `ld=y`; :1335). Main ran each row without the caller's filter.
    [Test]
    procedure LoadFieldsThenReadOutside_DeleteAllTrue_RowsAfterWhole()
    var
        R: Record "NDC Load Row";
        Log: Codeunit "NDC Log";
        i: Integer;
    begin
        R.DeleteAll(false);
        for i := 1 to 3 do begin
            R."Entry No." := i;
            R.Mode := 0;
            if i = 1 then
                R.Mode := 1;
            R.Grp := 10 * i;
            R.Insert(false);
        end;
        Log.Reset();
        R.SetRange("Entry No.", 1, 3);
        R.DeleteAll(true);
        if Log.Get() <> '1 Entry No.: 1..3;2 Entry No.: 1..3 No;3 Entry No.: 1..3 Yes;' then
            Error('rows: %1', Log.Get());
    end;

    // DeleteAll(true) of a caller ChangeCompany moved to another company, rows 1 and 2 there and here, row 1 setting Rec's
    // view to its own row: the loop ends, row 2 of that company stays, and so do this company's rows (corpus PR 2032
    // DeleteAllRowViewTests.al:1830 DeleteAllTrue_ChangeCompany_SetRangeOwnRowInFirst). Main ran both rows.
    [Test]
    procedure OtherCompany_DeleteAllTrue_SetRangeOwnRowEndsLoop()
    var
        R: Record "NDC Row";
        O: Record "NDC Row";
        Here: Record "NDC Row";
        Log: Codeunit "NDC Log";
    begin
        Seed(1);
        O.ChangeCompany(OtherCompany());
        O.DeleteAll(false);
        InsertRow(O, 1, 1);
        InsertRow(O, 2, 0);
        Log.Reset();
        R.ChangeCompany(OtherCompany());
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        O.Reset();
        if Log.Get() + Format(O.Count()) + Format(Here.Count()) <> '1;12' then
            Error('rows run: %1, left there: %2, here: %3', Log.Get(), O.Count(), Here.Count());
    end;

    // The same on a table with a delete event subscriber, which no cell measures in another company: main's snapshot.
    [Test]
    procedure OtherCompanySubscriber_DeleteAllTrue_RowsReadFirstRun()
    var
        R: Record "NDC Evt Row";
        Log: Codeunit "NDC Log";
    begin
        R.ChangeCompany(OtherCompany());
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Mode := 1;
        R.Insert(false);
        R."Entry No." := 2;
        R.Mode := 0;
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        if Log.Get() = '' then
            Error('no row ran');
    end;

    // ChangeCompany to the session's own company, which no cell measures: main's snapshot.
    [Test]
    procedure OwnCompanyByName_DeleteAllTrue_RowsReadFirstRun()
    var
        R: Record "NDC Row";
        Log: Codeunit "NDC Log";
    begin
        Seed(1);
        R.ChangeCompany(CompanyName());
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        if Log.Get() = '' then
            Error('no row ran');
    end;

    // DeleteAll(true) on a TableType = Temporary table, row 1 setting Rec's view to its own row: the loop ends and row 2
    // stays (corpus PR 2032 DeleteAllRowViewTests.al:1918 DeleteAllTrue_TableTypeTemporary_SetRangeOwnRowInFirst). Main
    // ran both rows.
    [Test]
    procedure TableTypeTemporary_DeleteAllTrue_SetRangeOwnRowEndsLoop()
    var
        R: Record "NDC TT Row";
        Log: Codeunit "NDC Log";
    begin
        R."Entry No." := 1;
        R.Mode := 1;
        R.Insert(false);
        R."Entry No." := 2;
        R.Mode := 0;
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        R.Reset();
        if Log.Get() + Format(R.Count()) <> '1;1' then
            Error('rows run: %1, left: %2', Log.Get(), R.Count());
    end;

    // The same with a delete event subscriber, which no cell measures on a TableType = Temporary table: main's snapshot.
    [Test]
    procedure TableTypeTemporarySubscriber_DeleteAllTrue_RowsReadFirstRun()
    var
        R: Record "NDC TT Evt Row";
        Log: Codeunit "NDC Log";
    begin
        R."Entry No." := 1;
        R.Mode := 1;
        R.Insert(false);
        R."Entry No." := 2;
        R.Mode := 0;
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        if Log.Get() = '' then
            Error('no row ran');
    end;

    // DeleteAll(true) of rows 1 to 5, row 1 narrowing Rec's view to rows 1, 4 and 5, row 4 setting Rec's load fields: the
    // load fields change no row the cursor reads, row 5 runs after row 4 (rows 2 and 3 stay), not main's rows 2, 3 and 5
    // (corpus PR 2032 DeleteAllRowViewTests.al:2050 DeleteAllTrue_NarrowKeyInFirst_SetLoadFieldsInFourth).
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

    // In another company, row 1 narrowing Rec's view with SetFilter("Entry No.", '1|4..5'), an act the cells of the other
    // company do not run (corpus PR 2032 DeleteAllRowViewTests.al:1808-:1895 run none, a SetRange to the own row, a wider
    // SetFilter and a SetRange removing the filter): rows 2 and 3 stay out, and rows 4 and 5, the rows the cursor would
    // still read, run as main runs a row. Main ran rows 1-5.
    [Test]
    procedure OtherCompanyUnmeasuredAct_DeleteAllTrue_RowsLeftAsMain()
    var
        R: Record "NDC Row";
        O: Record "NDC Row";
        Log: Codeunit "NDC Log";
        i: Integer;
    begin
        O.ChangeCompany(OtherCompany());
        O.DeleteAll(false);
        for i := 1 to 5 do
            if i = 1 then
                InsertRow(O, i, 3)
            else
                InsertRow(O, i, 0);
        Log.Reset();
        R.ChangeCompany(OtherCompany());
        R.SetRange("Entry No.", 1, 5);
        R.DeleteAll(true);
        if Log.Get() <> '1;4;5;' then
            Error('rows run: %1', Log.Get());
    end;

    // In another company, row 1 setting Rec's view to row 3, another row than its own, which no cell of the other company
    // measures (corpus PR 2032 DeleteAllRowViewTests.al:1830 sets the own row): row 3, the row the cursor would still read,
    // runs as main runs a row. Main ran rows 1-4.
    [Test]
    procedure OtherCompanyOtherRow_DeleteAllTrue_RowsLeftAsMain()
    var
        R: Record "NDC Row";
        O: Record "NDC Row";
        Log: Codeunit "NDC Log";
        i: Integer;
    begin
        O.ChangeCompany(OtherCompany());
        O.DeleteAll(false);
        for i := 1 to 4 do
            if i = 1 then
                InsertRow(O, i, 4)
            else
                InsertRow(O, i, 0);
        Log.Reset();
        R.ChangeCompany(OtherCompany());
        R.SetRange("Entry No.", 1, 4);
        R.DeleteAll(true);
        if Log.Get() <> '1;3;' then
            Error('rows run: %1', Log.Get());
    end;

    // In another company under a caller that also filters Mode, which no cell measures there: main's snapshot.
    [Test]
    procedure OtherCompanyTwoFilters_DeleteAllTrue_RowsReadFirstRun()
    var
        R: Record "NDC Row";
        O: Record "NDC Row";
        Log: Codeunit "NDC Log";
    begin
        O.ChangeCompany(OtherCompany());
        O.DeleteAll(false);
        InsertRow(O, 1, 1);
        InsertRow(O, 2, 0);
        Log.Reset();
        R.ChangeCompany(OtherCompany());
        R.SetRange("Entry No.", 1, 2);
        R.SetRange(Mode, 0, 1);
        R.DeleteAll(true);
        if Log.Get() = '' then
            Error('no row ran');
    end;

    // A table with DataPerCompany = false after ChangeCompany, which no cell measures: main's snapshot.
    [Test]
    procedure OtherCompanySharedTable_DeleteAllTrue_RowsReadFirstRun()
    var
        R: Record "NDC Shared Row";
        Log: Codeunit "NDC Log";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Mode := 1;
        R.Insert(false);
        R."Entry No." := 2;
        R.Mode := 0;
        R.Insert(false);
        Log.Reset();
        R.ChangeCompany(OtherCompany());
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        if Log.Get() = '' then
            Error('no row ran');
    end;

    // Row 1 setting Rec's load fields under a caller that also filters Mode, which no load-field cell measures (corpus PR
    // 2032 DeleteAllRowViewTests.al:1335, :1360 filter the primary key only): rows 2 and 3 run as main runs a row.
    [Test]
    procedure CallerTwoFiltersLoadFields_DeleteAllTrue_RowsLeftAsMain()
    var
        R: Record "NDC Row";
        Log: Codeunit "NDC Log";
    begin
        Seed(2);
        InsertRow(R, 3, 0);
        R.SetRange("Entry No.", 1, 3);
        R.SetRange(Mode, 0, 2);
        R.DeleteAll(true);
        if Log.Get() <> '1;2;3;' then
            Error('rows run: %1', Log.Get());
    end;

    // The first company other than this one (the run names two, flags.txt).
    local procedure OtherCompany(): Text
    var
        Company: Record Company;
    begin
        Company.SetFilter(Name, '<>%1', CompanyName());
        Company.FindFirst();
        exit(Company.Name);
    end;

    local procedure InsertRow(var R: Record "NDC Row"; EntryNo: Integer; Mode: Integer)
    begin
        R."Entry No." := EntryNo;
        R.Mode := Mode;
        R.Insert(false);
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
