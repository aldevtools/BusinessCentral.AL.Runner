codeunit 70407 "NXT Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXT Log";

    [Test]
    procedure SH_Insert_OneFieldExt()
    var
        SH: Record "Sales Header";
    begin
        Log.Reset();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH.Insert(true);
        Expect('SH.LOC', '');
    end;

    [Test]
    procedure SH_Delete_OneFieldExt()
    var
        SH: Record "Sales Header";
    begin
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH.Insert(true);
        SH."Applies-to ID" := 'NXTAPPLY';
        SH.Modify(false);
        Log.Reset();
        SH.Delete(true);
        Expect('SH.INC', 'NXTAPPLY');
    end;

    // A row of a DeleteAll(true): xRec is the row as DeleteAll read it, with the caller's filters (corpus PR 2010,
    // XRecOwnValidateTests.al SalesHeader_DeleteAll).
    [Test]
    procedure SH_DeleteAll_OneFieldExt()
    var
        SH: Record "Sales Header";
        Filters: Text;
    begin
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH.Insert(true);
        SH."Applies-to ID" := 'NXTAPPLY';
        SH.Modify(false);
        Log.Reset();
        SH.SetRange("Document Type", SH."Document Type");
        SH.SetRange("No.", SH."No.");
        Filters := SH.GetFilters();
        SH.DeleteAll(true);
        Expect('SH.INC', 'NXTAPPLY');
        Expect('SH.INCF', Filters);
    end;

    // A table without extensions: the rows of a DeleteAll(true) give the OnValidate the row as read with the caller's
    // filters (corpus PR 2010, XRecOwnValidateTests.al T0_DeleteAll_Range).
    [Test]
    procedure Plain_DeleteAll_Range()
    var
        R: Record "NXT Plain";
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
        Expect('PLAIN.AUX', 'ROW1/Entry No.: 1..2');
    end;

    // A procedure called on Rec, qualified, in the OnDelete of a DeleteAll(true) row of an app table: the row's fields (corpus
    // PR 2010 XRecOwnValidateTests.al:728 P.D) with the caller's filters (a chain: the trigger's xRec in a row,
    // XRecPartialDepTests.al:280 DepBI_DeleteAll_True; a procedure on Rec from a trigger gets that xRec, corpus PR 1938
    // Chain_* from :2619); main's blank xRec came from no call running.
    [Test]
    procedure PlainProc_DeleteAll_ProcOnRec()
    var
        R: Record "NXT Plain Proc";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        Expect('PLAINP.PROC', 'ROW1/Entry No.: 1..2');
    end;

    [Test]
    procedure PH_Insert_OneFieldExt()
    var
        PH: Record "Purchase Header";
    begin
        Log.Reset();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH.Insert(true);
        Expect('PH.SELL', '');
    end;

    [Test]
    procedure PH_Delete_OneFieldExt()
    var
        PH: Record "Purchase Header";
    begin
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH.Insert(true);
        PH."Applies-to ID" := 'NXTAPPLY';
        PH.Modify(false);
        Log.Reset();
        PH.Delete(true);
        Expect('PH.INC', 'NXTAPPLY');
    end;

    [Test]
    procedure Job_Insert_ExtDeclaresOnBeforeInsert()
    var
        Jb: Record Job;
    begin
        Log.Reset();
        Jb.Init();
        Jb.Insert(true);
        Expect('JOB.WPM', '');
    end;

    // A Validate in an OnAfterInsertEvent subscriber is not in a trigger of the call: it keeps main's xRec, Rec before
    // the Validate.
    [Test]
    procedure SH_Insert_SubscriberValidates()
    var
        SH: Record "Sales Header";
    begin
        Log.Reset();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."Your Reference" := 'NXTSUB';
        SH."Applies-to ID" := 'NXTCALL';
        SH.Insert(true);
        Expect('SH.INC', 'NXTSUB');
    end;

    // A temporary Sales Header: the same copy at the call (corpus PR 2010, XRecOwnValidateTests.al
    // SalesHeader_Insert_Temporary).
    [Test]
    procedure SH_Insert_Temporary()
    var
        SH: Record "Sales Header" temporary;
    begin
        Log.Reset();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH.Insert(true);
        Expect('SH.LOC', '');
    end;

    // DeleteAll(true) without filters, on the only Sales Header: xRec is the row as read (corpus PR 2010,
    // XRecOwnValidateTests.al T1_DeleteAll_NoFilter, an app table with one field-only extension).
    [Test]
    procedure SH_DeleteAll_NoFilter()
    var
        SH: Record "Sales Header";
    begin
        SH.DeleteAll(false);
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH.Insert(true);
        SH."Applies-to ID" := 'NXTAPPLY';
        SH.Modify(false);
        Log.Reset();
        SH.Reset();
        SH.DeleteAll(true);
        Expect('SH.INC', 'NXTAPPLY');
    end;

    [Test]
    procedure Own_Insert_ExtDeclaresOnBeforeInsert()
    var
        R: Record "NXT Own";
    begin
        Log.Reset();
        R.DeleteAll(false);
        R.Init();
        R."Entry No." := 1;
        R.Note := 'CALL';
        R.Insert(true);
        Expect('OWN.AUX', 'CALL');
    end;

    // The extension's OnBeforeInsert runs TestField on Rec and then writes Description: part (2) of the assumption (xRec
    // after the extension's OnBeforeInsert) is not measured after TestField, so the call hands the trigger's xRec out to no
    // Validate, and the Validate of WIP Posting Method keeps main's xRec, Rec before the Validate. The No. is set by the
    // caller, so main's xRec and the record at the call agree on it.
    [Test]
    procedure Job_Insert_ExtRunsTestField()
    var
        Jb: Record Job;
    begin
        Log.Reset();
        Jb.Init();
        Jb."No." := 'NXTJOB1';
        Jb.Description := 'CHECK';
        Jb.Insert(true);
        Expect('JOB.WPM', 'NXTJOB1');
    end;

    // Keeps main's answer, Rec before the Validate (review r43 of PR 10410). The expected values of these four are BC's on a
    // local Business Central 29.1, where main and head fail alike: no corpus cell measures the shape yet. A temporary Job:
    // the measured insert path (extension 70404 declares OnBeforeInsert) on a Microsoft table outside the cells of corpus
    // PR 2010 (Job_Insert ran on a normal record).
    [Test]
    procedure Job_Insert_Temporary_ExtDeclares()
    var
        Jb: Record Job temporary;
    begin
        Log.Reset();
        Jb.Init();
        Jb.Insert(true);
        Expect('JOB.WPM', '');
    end;

    // Keeps main's answer: a row of a DeleteAll(true) on a temporary record, which no cell runs (XRecOwnValidateTests.al
    // "Not measured").
    [Test]
    procedure Plain_DeleteAll_Temporary()
    var
        R: Record "NXT Plain" temporary;
    begin
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        R."Entry No." := 2;
        R.Note := 'ROW2';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        Expect('PLAIN.AUX', 'ROW1/');
    end;

    // Keeps main's view: a Validate in a table extension's OnBeforeDelete in a row of a DeleteAll(true), which no cell reads;
    // the copy's view follows Rec there, and only the table's own trigger gives it the caller's filters.
    [Test]
    procedure ExtRow_DeleteAll_ExtValidates()
    var
        R: Record "NXT Ext Row";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        Expect('EXTROW.AUX', 'ROW1/Entry No.: 1..2');
    end;

    // Keeps main's answer: G/L Budget Entry's OnInsert raises OnInsertOnAfterUpdateDimSets before its Validate, and a
    // subscriber of this app runs LockTable on Rec there, a record method outside the cell's own Microsoft code
    // (GLBudgetEntry_Insert), which ends the measured shape.
    [Test]
    procedure GLBE_Insert_SubscriberLocksRec()
    var
        GLBN: Record "G/L Budget Name";
        GLBE: Record "G/L Budget Entry";
    begin
        GLBE.SetRange("Budget Name", 'NXTB');
        GLBE.DeleteAll(false);
        if not GLBN.Get('NXTB') then begin
            GLBN.Init();
            GLBN.Name := 'NXTB';
            GLBN.Insert(false);
        end;
        Log.Reset();
        GLBE.Reset();
        GLBE.Init();
        GLBE."Budget Name" := 'NXTB';
        GLBE."G/L Account No." := 'NXTACC';
        GLBE.Date := WorkDate();
        GLBE.Description := 'CALLER';
        GLBE.Insert(true);
        Expect('GLBE.DIM', 'CALLER|Yes');
    end;

    // The refused runs come last: a test after a refused one is flagged ran-after-refused-step.

    // The extension's OnBeforeInsert runs SetFilter on Rec, which ends the measured shape: the run refuses on main and on the
    // head (neighbor-diff shows no difference), so the expectation is never reached.
    [Test]
    procedure Job_Insert_ExtTouchesRec()
    var
        Jb: Record Job;
    begin
        Log.Reset();
        Jb.Init();
        Jb.Description := 'TOUCH';
        Jb.Insert(true);
        Expect('JOB.WPM', '');
    end;

    local procedure Expect(Site: Text; Expected: Text)
    begin
        if Log.Get(Site) <> Expected then
            Error('%1: expected ''%2'', got ''%3''', Site, Expected, Log.Get(Site));
    end;
}
