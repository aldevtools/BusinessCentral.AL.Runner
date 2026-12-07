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
    // filters (corpus PR 2010, XRecOwnValidateTests.al TP_DeleteAll_Range_Direct :1095).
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
    // PR 2010 XRecOwnValidateTests.al:738 P.D) with the caller's filters (a chain: the trigger's xRec in a row,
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

    // The copy at the call, BC's empty No. before the number series fills it: a temporary Job on the measured insert path
    // (extension 70404 declares OnBeforeInsert), the shape of XRecOwnValidateTests.al Job_Insert_Temporary.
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

    // The row as DeleteAll read it, with no filters: a row of a DeleteAll(true) on a temporary record of a table without
    // extensions, a chain of XRecOwnValidateTests.al T0_DeleteAll_Range_Temporary :947 (the row with no filters on a
    // temporary record) and TP_DeleteAll_Range_Direct :1095 (a Validate called straight from the own OnDelete).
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

    // The row with the caller's filters: a Validate in a table extension's OnBeforeDelete in a row of a DeleteAll(true), the
    // chain of XRecOwnValidateTests.al ER_DeleteAll_Range :1053 (one extension beside the own OnDelete) and
    // E3_DeleteAll_Range_FirstExt :1225 (the Validate in an extension's OnBeforeDelete).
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

    // The shape above on a temporary record: no cell measures a Validate in a table extension's trigger of a temporary
    // DeleteAll(true) row, so it keeps main's answer, the row with no filters.
    [Test]
    procedure ExtRow_DeleteAll_Temporary()
    var
        R: Record "NXT Ext Row" temporary;
    begin
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        Expect('EXTROW.AUX', 'ROW1/');
    end;

    // A Validate in a procedure that a table extension's OnBeforeDelete calls, in a row of a DeleteAll(true): the row with
    // the caller's filters, the shape of XRecOwnValidateTests.al EO_DeleteAll_Range_ExtProc :1186.
    [Test]
    procedure ExtRowProc_DeleteAll_ProcValidates()
    var
        R: Record "NXT Ext Row Proc";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        Expect('EXTROWP.AUX', 'ROW1/Entry No.: 1..2');
    end;

    // The copy at the call: G/L Budget Entry's OnInsert raises OnInsertOnAfterUpdateDimSets before its Validate, and a
    // subscriber of this app runs LockTable on Rec there, the shape of XRecOwnValidateTests.al
    // GLBudgetEntry_Insert_SubscriberLocksRec.
    [Test]
    procedure GLBE_Insert_SubscriberLocksRec()
    begin
        InsertBudgetEntry('NXTB');
        Expect('GLBE.DIM', 'CALLER|Yes');
    end;

    // Keep-main neighbors: the shapes the cells do not measure keep main's answer.

    // A DeleteAll(true) on a temporary Sales Header, which no cell measures (XRecOwnValidateTests.al header, "Not
    // measured"): Sales Header's own Validate keeps main's xRec.
    [Test]
    procedure SH_DeleteAll_Temporary()
    var
        SH: Record "Sales Header" temporary;
    begin
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'NXTTMP1';
        SH."Applies-to ID" := 'NXTAPPLY';
        SH.Insert(false);
        Log.Reset();
        SH.SetRange("No.", 'NXTTMP1');
        SH.DeleteAll(true);
        Expect('SH.INC', '');
    end;

    // FieldNo on Rec in the subscriber of OnInsertOnAfterUpdateDimSets: the cell measures FieldNo by Microsoft's code only
    // (GLBudgetEntry_Insert :368), so the Validate keeps main's xRec.
    [Test]
    procedure GLBE_Insert_SubscriberFieldNo()
    begin
        InsertBudgetEntry('NXTF');
        Expect('GLBE.DIM', 'CALLER|No');
    end;

    // LockTable on Rec in a procedure the subscriber calls: the cell measures it in the subscriber's own body only
    // (GLBudgetEntry_Insert_SubscriberLocksRec :923), so the Validate keeps main's xRec.
    [Test]
    procedure GLBE_Insert_SubscriberProcLocksRec()
    begin
        InsertBudgetEntry('NXTP');
        Expect('GLBE.DIM', 'CALLER|No');
    end;

    // LockTable on Rec in a subscriber whose body differs from the cell's in its text only (it writes Rec first, and calls
    // no procedure): the cell measures its own body only (XRecOwnValidateObjects.al:620-623), so the Validate keeps main's
    // xRec.
    [Test]
    procedure GLBE_Insert_SubscriberOtherBody()
    begin
        InsertBudgetEntry('NXTW');
        Expect('GLBE.DIM', 'SUBS|No');
    end;

    // The cell's body in a subscriber that also subscribes to a second event: the cell's subscriber subscribes to
    // OnInsertOnAfterUpdateDimSets only (XRecOwnValidateObjects.al:618), so the Validate keeps main's xRec.
    [Test]
    procedure GLBE_Insert_SubscriberTwoEvents()
    begin
        InsertBudgetEntry('NXTS');
        Expect('GLBE.DIM', 'CALLER|No');
    end;

    // A Validate in a table extension's OnBeforeDelete in a row of a DeleteAll(true) on a table with three extensions of this
    // app: the row with the caller's filters (E3_DeleteAll_Range_FirstExt :1225).
    [Test]
    procedure ExtRowThree_DeleteAll_ExtValidates()
    var
        R: Record "NXT Ext Row Three";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        Expect('EXTROW3.AUX', 'ROW1/Entry No.: 1..2');
    end;

    // The same with six extensions of this app: the cells measure one to five (E5_DeleteAll_Range_FirstExt :1279), so the
    // copy follows Rec's view, as on main; the test reads its fields only.
    [Test]
    procedure ExtRowSix_DeleteAll_ExtValidates()
    var
        R: Record "NXT Ext Row Six";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectFields('EXTROW6.AUX', 'ROW1');
    end;

    // One extension of this app on a table of another app (deps/dep-row) with no own trigger, its OnBeforeDelete validating
    // without DR's ReadX: the body differs from DR_DeleteAll_Range :1832's, so the Validate keeps main's xRec; the test
    // reports that it ran.
    [Test]
    procedure DepRow_DeleteAll_OtherAppExtValidates()
    var
        R: Record "NXT Dep Row";
        DepLog: Codeunit "NXT Dep Log";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        DepLog.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectDepNoted('DEPROW.AUX');
    end;

    // A copy of DR's table and extension: the row with the caller's filters (DR_DeleteAll_Range :1832).
    [Test]
    procedure DepDR_DeleteAll_CellCopy()
    var
        R: Record "NXT Dep DR";
        DepLog: Codeunit "NXT Dep Log";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        DepLog.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectDep('70493.AUX', 'ROW1/Entry No.: 1..2');
    end;

    // DR's copy, its extension declaring a second trigger: DR's declares OnBeforeDelete only, so the Validate keeps main's
    // xRec; the test reports that it ran.
    [Test]
    procedure DepDR_DeleteAll_SecondTrigger()
    var
        R: Record "NXT Dep DR Two Trig";
        DepLog: Codeunit "NXT Dep Log";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        DepLog.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectDepNoted('70494.AUX');
    end;

    // DR's copy, its extension declaring a field trigger: the same.
    [Test]
    procedure DepDR_DeleteAll_FieldTrigger()
    var
        R: Record "NXT Dep DR Field Trig";
        DepLog: Codeunit "NXT Dep Log";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        DepLog.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectDepNoted('70495.AUX');
    end;

    // DR's extension on a table whose ReadX differs from DR's: the same.
    [Test]
    procedure DepDR_DeleteAll_OtherCallee()
    var
        R: Record "NXT Dep DR Callee";
        DepLog: Codeunit "NXT Dep Log";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        DepLog.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectDepNoted('70496.AUX');
    end;

    // A Validate in the table's own OnDelete in a row of a DeleteAll(true) on a table with six extensions of this app, a
    // field each: the row with the caller's filters (T6_DeleteAll_Range :1709).
    [Test]
    procedure OwnSix_DeleteAll_OwnValidates()
    var
        R: Record "NXT Own Six";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        Expect('OWN6.AUX', 'ROW1/Entry No.: 1..2');
    end;

    // The same with three extensions of this app, a field each (T3_DeleteAll_Range :1649).
    [Test]
    procedure OwnThree_DeleteAll_OwnValidates()
    var
        R: Record "NXT Own Three";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        Expect('OWN3.AUX', 'ROW1/Entry No.: 1..2');
    end;

    // With two extensions of this app, a field each, and a SetFilter on Rec in the table's own OnDelete before the Validate:
    // the cells measure that SetFilter with none and one extension only (TV_DeleteAll_SetFilterInTrigger :1575,
    // TV1_DeleteAll_SetFilterInTrigger :1619), so the SetFilter ends the measured shape and the Validate keeps main's xRec.
    // Only its filters, Rec's at the Validate in both cells, are asserted: main's fields there come from the bug.
    [Test]
    procedure OwnTwoFlt_DeleteAll_SetFilterInTrigger()
    var
        R: Record "NXT Own Two Flt";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectFilters('OWN2F.AUX', 'Entry No.: 1..9');
    end;

    // On a temporary record of a table with one extension of this app, a field only: a temporary row's own trigger is
    // measured with no extension (T0_DeleteAll_Range_Temporary :947) or one that declares OnBeforeDelete
    // (T1D_DeleteAll_Range_Temporary :975), so the Validate keeps main's xRec.
    [Test]
    procedure OwnOneTemp_DeleteAll_OwnValidates()
    var
        R: Record "NXT Own One" temporary;
    begin
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        Expect('OWN1.AUX', 'ROW1/');
    end;

    // With two extensions of this app that declare OnBeforeDelete: a row's own trigger is measured with one such
    // extension only (T1D_DeleteAll_Range :792), so the Validate keeps main's xRec.
    [Test]
    procedure OwnTwoTrig_DeleteAll_OwnValidates()
    var
        R: Record "NXT Own Two Trig";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectFields('OWN2T.AUX', 'ROW1');
    end;

    // With one extension of this app that declares OnDelete: a row's own trigger is measured with a declaring extension only
    // as T1D_DeleteAll_Range :792 has it (OnBeforeInsert and OnBeforeDelete, its bodies), so the Validate keeps main's xRec.
    [Test]
    procedure OwnExtOnDelete_DeleteAll_OwnValidates()
    var
        R: Record "NXT Own Ext OnDelete";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectFields('OWNOD.AUX', 'ROW1');
    end;

    // With one extension of this app as T1D_DeleteAll_Range :792's, its triggers and bodies the cell's: the Validate gets
    // the row with the caller's filters. A chain: this table's OnDelete validates straight, as TP_DeleteAll_Range_Direct
    // :1095's, where the cell's reads xRec first.
    [Test]
    procedure OwnT1D_DeleteAll_OwnValidates()
    var
        R: Record "NXT Own T1D";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        Expect('OWNT1D.AUX', 'ROW1/Entry No.: 1..2');
    end;

    // The T1D extension without its OnBeforeInsert: the trigger set is not the cell's, so the Validate keeps main's xRec.
    [Test]
    procedure OwnBDOnly_DeleteAll_OwnValidates()
    var
        R: Record "NXT Own BD Only";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectFields('OWNBD.AUX', 'ROW1');
    end;

    // The T1D extension whose OnBeforeDelete also writes Rec: that body is not the cell's, so the Validate keeps main's xRec.
    [Test]
    procedure OwnT1DWrites_DeleteAll_OwnValidates()
    var
        R: Record "NXT Own T1D Writes";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectFields('OWNT1DW.AUX', 'ROW1');
    end;

    // The T1D extension whose OnBeforeInsert logs Rec: that body is not the cell's (a row never runs it), so the Validate
    // keeps main's xRec.
    [Test]
    procedure OwnT1DBIDiffers_DeleteAll_OwnValidates()
    var
        R: Record "NXT Own T1D BI Differs";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectFields('OWNT1DBI.AUX', 'ROW1');
    end;

    // The T1D extension calling a log whose Add differs: the procedure is not the cell's, so the Validate keeps main's xRec.
    [Test]
    procedure OwnT1DCallee_DeleteAll_OwnValidates()
    var
        R: Record "NXT Own T1D Callee";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectFields('OWNT1DC.AUX', 'ROW1');
    end;

    // The T1D extension whose field declares OnValidate: the trigger set is not the cell's, so the Validate keeps main's xRec.
    [Test]
    procedure OwnT1DFieldTrig_DeleteAll_OwnValidates()
    var
        R: Record "NXT Own T1D Field Trig";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectFields('OWNT1DF.AUX', 'ROW1');
    end;

    // One extension of this app whose field declares OnValidate: the field-only cells' extensions declare no trigger
    // (T1_DeleteAll_Range :1532), so the Validate keeps main's xRec.
    [Test]
    procedure OwnFieldTrig_DeleteAll_OwnValidates()
    var
        R: Record "NXT Own Field Trig";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectFields('OWNFT.AUX', 'ROW1');
    end;

    // The same on a table of another app (deps/dep-row) with one extension of this app, a field only: the row with the
    // caller's filters (DX_DeleteAll_Range :1770).
    [Test]
    procedure DepOwn_DeleteAll_OtherAppFieldExt()
    var
        R: Record "NXT Dep Own";
        DepLog: Codeunit "NXT Dep Log";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        DepLog.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        if DepLog.Get('DEPOWN.AUX') <> 'ROW1/Entry No.: 1..2' then
            Error('DEPOWN.AUX: expected ''ROW1/Entry No.: 1..2'', got ''%1''', DepLog.Get('DEPOWN.AUX'));
    end;

    // The same with an extension of this app that declares OnBeforeDelete: no cell measures the table's own trigger there
    // (DR_DeleteAll_Range :1832 has no own trigger), so the Validate keeps main's xRec; the test reads its fields only.
    [Test]
    procedure DepOwnTrig_DeleteAll_OtherAppTriggerExt()
    var
        R: Record "NXT Dep Own Trig";
        DepLog: Codeunit "NXT Dep Log";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        DepLog.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        if FieldsOf(DepLog.Get('DEPOWNT.AUX')) <> 'ROW1' then
            Error('DEPOWNT.AUX: expected fields ''ROW1'', got ''%1''', DepLog.Get('DEPOWNT.AUX'));
    end;

    // Delete(true) on a temporary Purchase Header, which no cell measures (OWN_VALIDATE_CELLS has Delete on a temporary
    // Sales Header only): Purchase Header's own Validate keeps main's xRec.
    [Test]
    procedure PH_Delete_Temporary()
    var
        PH: Record "Purchase Header" temporary;
    begin
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'NXTTMP1';
        PH."Applies-to ID" := 'NXTAPPLY';
        PH.Insert(false);
        Log.Reset();
        PH.Delete(true);
        Expect('PH.INC', '');
    end;

    // A Validate in the OnBeforeDelete of a table extension of this app on Standard Text, a Microsoft table, in a row of a
    // DeleteAll(true): the cells measure extensions in the table's own app on a table outside Microsoft's apps
    // (ER_DeleteAll_Range :1053), so the copy follows Rec's view, as on main.
    [Test]
    procedure ST_DeleteAll_ExtValidates()
    var
        ST: Record "Standard Text";
    begin
        ST.SetRange(Code, 'NXT1', 'NXT2');
        ST.DeleteAll(false);
        ST.Init();
        ST.Code := 'NXT1';
        ST.Description := 'ROW1';
        ST.Insert(false);
        Log.Reset();
        ST.DeleteAll(true);
        ExpectFields('ST.DESC', 'ROW1');
    end;

    // A table of another app (deps/dep-row) with no extension, whose own OnDelete validates: the row with the caller's
    // filters (D0_DeleteAll_Range :1739).
    [Test]
    procedure DepZero_DeleteAll_OwnValidates()
    var
        R: Record "NXT Dep Zero";
        DepLog: Codeunit "NXT Dep Log";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        DepLog.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectDep('DEP0.AUX', 'ROW1/Entry No.: 1..2');
    end;

    // The same with one extension of its own app, a field only (DS_DeleteAll_Range :1801).
    [Test]
    procedure DepSelf_DeleteAll_OwnValidates()
    var
        R: Record "NXT Dep Self";
        DepLog: Codeunit "NXT Dep Log";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        DepLog.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectDep('DEPS.AUX', 'ROW1/Entry No.: 1..2');
    end;

    // The same with two extensions of its own app, a field each: the cells measure none or one there (D0, DS), so the
    // Validate keeps main's xRec; the test reports that it ran.
    [Test]
    procedure DepTwo_DeleteAll_OwnValidates()
    var
        R: Record "NXT Dep Two";
        DepLog: Codeunit "NXT Dep Log";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        DepLog.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectDepNoted('DEP2.AUX');
    end;

    // D0's table on a temporary record: no cell measures a temporary row on a dependency app's table, so the Validate keeps
    // main's xRec; the test reports that it ran.
    [Test]
    procedure DepZeroTemp_DeleteAll_OwnValidates()
    var
        R: Record "NXT Dep Zero" temporary;
        DepLog: Codeunit "NXT Dep Log";
    begin
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        DepLog.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectDepNoted('DEP0.AUX');
    end;

    // DR's layout, the Validate in a procedure the extension's OnBeforeDelete calls: DR_DeleteAll_Range :1832 measures it
    // in the trigger only, so the Validate keeps main's xRec; the test reports that it ran.
    [Test]
    procedure DepRowProc_DeleteAll_ExtProcValidates()
    var
        R: Record "NXT Dep Row Proc";
        DepLog: Codeunit "NXT Dep Log";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        DepLog.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectDepNoted('DEPRP.AUX');
    end;

    // DR's layout on a table that declares a table-level trigger of its own (OnModify, which a delete never runs): DR's
    // table declares none, so the Validate keeps main's xRec; the test reports that it ran.
    [Test]
    procedure DepRowOwnTrig_DeleteAll_ExtValidates()
    var
        R: Record "NXT Dep Row Own Trig";
        DepLog: Codeunit "NXT Dep Log";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        DepLog.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectDepNoted('DEPRT.AUX');
    end;

    // A SetRange on Rec in the table's own OnDelete of a row, then a Validate: the row's fields with Rec's filters
    // (TV_DeleteAll_SetRangeInTrigger :1561).
    [Test]
    procedure View_DeleteAll_SetRangeInTrigger()
    begin
        DeleteAllView(1);
        Expect('VIEW1.AUX', 'ROW1/Entry No.: 1');
    end;

    // A SetFilter on the primary key that keeps both rows in the view, then a Validate: the same, for row 2 too, after its
    // own SetFilter (TV_DeleteAll_SetFilterInTrigger :1575, l1 and l2).
    [Test]
    procedure View_DeleteAll_SetFilterInTrigger()
    begin
        DeleteAllView(2);
        Expect('VIEW2.AUX', 'ROW1/Entry No.: 1..9');
        Expect('VIEW2.AUX.2', 'ROW2/Entry No.: 1..9');
    end;

    // A SetFilter on the primary key that leaves the row out of the view: the cells keep both rows in it, so the Validate
    // keeps main's xRec. Only its filters, Rec's at the Validate in every TV cell, are asserted.
    [Test]
    procedure View_DeleteAll_SetFilterRowOut()
    begin
        DeleteAllView(3);
        ExpectFilters('VIEW3.AUX', 'Entry No.: 2..9');
    end;

    // A SetFilter on a field outside the primary key: the cells filter on Entry No. only, so the Validate keeps main's xRec.
    [Test]
    procedure View_DeleteAll_SetFilterOffKey()
    begin
        DeleteAllView(4);
        ExpectFilters('VIEW4.AUX', 'Note: <>X');
    end;

    // The cells' SetFilter in the trigger, then the Validate in a procedure the trigger calls: the chain of
    // TV_DeleteAll_SetFilterInTrigger :1575 and TP_DeleteAll_Range_Proc :1082 (a hop is no shape).
    [Test]
    procedure View_DeleteAll_SetFilterThenProcValidates()
    begin
        DeleteAllView(5);
        Expect('VIEW5.AUX', 'ROW1/Entry No.: 1..9');
    end;

    // The cells' SetFilter in a procedure the trigger calls, then the Validate in the trigger: the same chain.
    [Test]
    procedure View_DeleteAll_ProcSetFilterThenValidates()
    begin
        DeleteAllView(6);
        Expect('VIEW6.AUX', 'ROW1/Entry No.: 1..9');
    end;

    // A SetFilter that keeps this row and drops the next: the SetFilter cells keep both rows in the view, so the Validate
    // keeps main's xRec. Only its filters are asserted.
    [Test]
    procedure View_DeleteAll_SetFilterNarrows()
    begin
        DeleteAllView(7);
        ExpectFilters('VIEW7.AUX', 'Entry No.: 1');
    end;

    // A SetRange that keeps both rows: the SetRange cells keep this row only, so the Validate keeps main's xRec. Only its
    // filters are asserted.
    [Test]
    procedure View_DeleteAll_SetRangeKeepsRows()
    begin
        DeleteAllView(8);
        ExpectFilters('VIEW8.AUX', 'Entry No.: 1..9');
    end;

    // The cells' SetFilter written twice: each TV cell writes Rec's view once, so the Validate keeps main's xRec.
    [Test]
    procedure View_DeleteAll_SetFilterTwice()
    begin
        DeleteAllView(9);
        ExpectFilters('VIEW9.AUX', 'Entry No.: 1..9');
    end;

    // A SetRange, then the cells' SetFilter: the same.
    [Test]
    procedure View_DeleteAll_SetRangeThenSetFilter()
    begin
        DeleteAllView(10);
        ExpectFilters('VIEW10.AUX', 'Entry No.: 1..9');
    end;

    // The cells' SetFilter, then a procedure on Rec reads its xRec: the chain of TV_DeleteAll_SetFilterInTrigger :1575 and
    // T0_DeleteAll_Range :718 (P.D, the row's fields): the row's fields with Rec's filters.
    [Test]
    procedure View_DeleteAll_SetFilterThenProcReads()
    begin
        DeleteAllView(11);
        Expect('VIEWP11', 'ROW1/Entry No.: 1..9');
    end;

    // A SetFilter that keeps this row and drops the next, then a procedure on Rec reads its xRec: the procedure keeps
    // main's xRec. Only its filters are asserted.
    [Test]
    procedure View_DeleteAll_SetFilterNarrowsThenProcReads()
    begin
        DeleteAllView(12);
        ExpectFilters('VIEWP12', 'Entry No.: 1');
    end;

    // Row 1 runs a SetFilter that leaves row 2 out of its view (BC runs no row after it), row 2 the cells' SetFilter: row 2
    // keeps main's xRec. Only its filters, Rec's at the Validate, are asserted.
    [Test]
    procedure View_DeleteAll_RowAfterViewLeftOut()
    begin
        DeleteAllViews(7, 2);
        ExpectFilters('VIEW2.AUX.2', 'Entry No.: 1..9');
    end;

    // Row 1 runs a SetRange that keeps both rows (a view no cell reads), row 2 no write: row 2 enters with row 1's view in
    // BC, which no cell reads, so it keeps main's xRec. Only its filters are asserted: '' is the runner's, whose row
    // record does not carry row 1's view.
    [Test]
    procedure View_DeleteAll_RowAfterViewWritten()
    begin
        DeleteAllViews(8, 0);
        ExpectFilters('VIEW0.AUX.2', '');
    end;

    // Row 1 writes Rec's view with a SetCurrentKey (a write outside the cells' SetFilter that keeps both rows), row 2
    // the cells' SetFilter: which view row 2 enters with no cell reads, so row 2 keeps main's xRec. Only its filters
    // are asserted.
    [Test]
    procedure View_DeleteAll_RowAfterOtherViewWrite()
    begin
        DeleteAllViews(13, 2);
        ExpectFilters('VIEW2.AUX.2', 'Entry No.: 1..9');
    end;

    // Row 1 runs a SetFilter 1..8 that keeps both rows, row 2 the cells' SetFilter 1..9: the cell's row 2 sets the view
    // it inherited again, this one another view, so row 2 keeps main's xRec. Only its filters are asserted.
    [Test]
    procedure View_DeleteAll_RowAfterOtherKeptView()
    begin
        DeleteAllViews(15, 2);
        ExpectFilters('VIEW2.AUX.2', 'Entry No.: 1..9');
    end;

    // Of three rows, row 1 runs the cells' SetFilter, row 2 a SetRange on its own key that keeps it only of the two
    // left: no cell reads a SetRange in a row that inherited a view, so row 2 keeps main's xRec, and row 3 after it
    // too. Only their filters are asserted.
    [Test]
    procedure View_DeleteAll_InheritedSetRange()
    var
        Holder: Codeunit "NXT View Holder";
    begin
        InsertViewRows(2, 16, 0);
        Holder.DeleteAllRows(3);
        ExpectFilters('VIEW16.AUX.2', 'Entry No.: 2');
        ExpectFilters('VIEW0.AUX.3', '');
    end;

    // Of three rows, row 1 runs a SetFilter that leaves the others out of its view (BC runs no row after it), row 2
    // sets the caller's filter to row 10 and runs a DeleteAll(true) on it (a DeleteAll in a trigger, whose row keeps
    // main's xRec as on main), row 3 the cells' SetFilter: row 3 still keeps main's xRec, the mark of the outer
    // DeleteAll back after the inner one (dropped, row 3's SetFilter would keep every row of the caller's filter). Only
    // their filters are asserted.
    [Test]
    procedure View_DeleteAll_NestedDeleteAllKeepsRowsLeft()
    var
        Holder: Codeunit "NXT View Holder";
        R: Record "NXT Own View";
    begin
        InsertViewRows(7, 17, 2);
        R."Entry No." := 10;
        R.Note := 'ROW10';
        R.Mode := 14;
        R.Insert(false);
        Holder.DeleteAllRows(3);
        ExpectFilters('VIEW14.AUX.10', 'Entry No.: 10');
        ExpectFilters('VIEW2.AUX.3', 'Entry No.: 1..9');
    end;

    // Row 1 runs SetRecFilter, a write of Rec's view outside the cells' SetFilter that leaves row 2 out (BC runs no row
    // after it), row 2, which the runner still runs, the cells' SetFilter: row 2 keeps main's xRec. Only its filters
    // are asserted.
    [Test]
    procedure View_DeleteAll_RowAfterSetRecFilter()
    begin
        DeleteAllViews(18, 2);
        ExpectFilters('VIEW2.AUX.2', 'Entry No.: 1..9');
    end;

    // The trigger writes its xRec's view (a write of Rec's view in BC's statements, unmeasured in a row), then the
    // Validate: the row keeps main's xRec, and so does row 2 after it. Only their filters are asserted.
    [Test]
    procedure View_DeleteAll_XrecSetFilter()
    begin
        DeleteAllViews(19, 2);
        ExpectFilters('VIEW19.AUX', '');
        ExpectFilters('VIEW2.AUX.2', 'Entry No.: 1..9');
    end;

    // The cells' SetFilter, then MarkedOnly: a second write of Rec's view, so the Validate keeps main's xRec. Only its
    // filters are asserted.
    [Test]
    procedure View_DeleteAll_SetFilterThenMarkedOnly()
    begin
        DeleteAllView(20);
        ExpectFilters('VIEW20.AUX', 'Entry No.: 1..9');
    end;

    // A SetFilter that clears the key's filter: the cells' acts each leave a filter on the key, so the Validate keeps
    // main's xRec. Only its filters are asserted.
    [Test]
    procedure View_DeleteAll_SetFilterClears()
    begin
        DeleteAllView(21);
        ExpectFilters('VIEW21.AUX', '');
    end;

    // A Modify(true) of Rec whose OnModify writes its xRec's view, then the Validate: the statement's xRec shares Rec's
    // view in BC (corpus PR 1938 Plain_Xw_*), so the row's view is written and the Validate keeps main's xRec. Only its
    // filters are asserted.
    [Test]
    procedure View_DeleteAll_ModifyXrecSetFilter()
    begin
        DeleteAllView(22);
        ExpectFilters('VIEW22.AUX', '');
    end;

    // A Modify(true) of a record of another table whose OnModify writes its xRec's view, then the Validate: that xRec
    // is no xRec of the row's Rec and neither Rec's view nor its value passes through it, so the row keeps the copy
    // (TP_DeleteAll_Range_Direct :1095, V :1102).
    [Test]
    procedure View_DeleteAll_OtherTableXrecSetFilter()
    begin
        DeleteAllView(24);
        Expect('VIEW24.AUX', 'ROW1/Entry No.: 1..2');
    end;

    // The caller has row 1 marked with MarkedOnly off, so row 1 runs no call; its OnDelete clears the caller's marks,
    // and row 2, which then would get one, validates: the copy would hold the caller's filters, which no cell measures
    // after a write of the caller's view, so row 2 keeps main's xRec. Only its filters are asserted.
    [Test]
    procedure View_DeleteAll_CallerWrittenWithoutCall()
    var
        Holder: Codeunit "NXT View Holder";
    begin
        InsertViewRows(25, 0, 0);
        Holder.DeleteAllRowsMarked(2);
        ExpectFilters('VIEW0.AUX.2', '');
    end;

    // Row 1 writes the view of the DeleteAll's caller, then validates, and row 2 validates with no write of its own:
    // the copies would hold the caller's filters, which no cell measures after a write of them, so both keep main's
    // xRec. Only row 2's filters are asserted.
    [Test]
    procedure View_DeleteAll_CallerViewWritten()
    var
        Holder: Codeunit "NXT View Holder";
    begin
        InsertViewRows(23, 0, 0);
        Holder.DeleteAllRows(2);
        ExpectFilters('VIEW0.AUX.2', '');
    end;

    // A SetFilter on each row's own key: it leaves row 2 out of row 1's view, so BC runs no row after row 1, and row 2,
    // which the runner still runs, keeps main's xRec as row 1 does (a narrowing SetFilter). Only row 1's filters are
    // asserted.
    [Test]
    procedure View_DeleteAll_SetFilterOnOwnKey()
    begin
        DeleteAllView(14);
        ExpectFilters('VIEW14.AUX', 'Entry No.: 1');
    end;

    // The cells' SetFilter on a temporary record: the TV cells delete normal rows, so the Validate keeps main's xRec; the
    // test reports that it ran.
    [Test]
    procedure View_DeleteAll_TemporarySetFilter()
    var
        R: Record "NXT Own View" temporary;
    begin
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Mode := 2;
        R.Insert(false);
        R."Entry No." := 2;
        R.Note := 'ROW2';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectNoted('VIEW2.AUX');
    end;

    // A SetRange in a table extension's OnBeforeDelete, then the Validate there: the TV cells write the view in the table's
    // own trigger only, so the Validate keeps main's xRec. Only its filters are asserted.
    [Test]
    procedure ExtView_DeleteAll_SetRangeInExtTrigger()
    var
        R: Record "NXT Ext View";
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
        ExpectFilters('EXTVIEW.AUX', 'Entry No.: 1');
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

    local procedure InsertBudgetEntry(BudgetName: Code[10])
    var
        GLBN: Record "G/L Budget Name";
        GLBE: Record "G/L Budget Entry";
    begin
        GLBE.SetRange("Budget Name", BudgetName);
        GLBE.DeleteAll(false);
        if not GLBN.Get(BudgetName) then begin
            GLBN.Init();
            GLBN.Name := BudgetName;
            GLBN.Insert(false);
        end;
        Log.Reset();
        GLBE.Reset();
        GLBE.Init();
        GLBE."Budget Name" := BudgetName;
        GLBE."G/L Account No." := 'NXTACC';
        GLBE.Date := WorkDate();
        GLBE.Description := 'CALLER';
        GLBE.Insert(true);
    end;

    local procedure Expect(Site: Text; Expected: Text)
    begin
        if Log.Get(Site) <> Expected then
            Error('%1: expected ''%2'', got ''%3''', Site, Expected, Log.Get(Site));
    end;

    // For a layout no cell measures, where the Validate keeps main's xRec: reads xRec's fields only. Every measured layout
    // gives the row's fields with the caller's filters (T0_DeleteAll_Range :718 to T6_DeleteAll_Range :1709,
    // ER_DeleteAll_Range :1053), so main's empty filters there come from the bug and are not asserted.
    local procedure ExpectFields(Site: Text; Expected: Text)
    begin
        if FieldsOf(Log.Get(Site)) <> Expected then
            Error('%1: expected fields ''%2'', got ''%3''', Site, Expected, Log.Get(Site));
    end;

    local procedure FieldsOf(Logged: Text): Text
    begin
        if StrPos(Logged, '/') = 0 then
            exit(Logged);
        exit(CopyStr(Logged, 1, StrPos(Logged, '/') - 1));
    end;

    local procedure ExpectFilters(Site: Text; Expected: Text)
    var
        Logged: Text;
    begin
        Logged := Log.Get(Site);
        if CopyStr(Logged, StrPos(Logged, '/') + 1) <> Expected then
            Error('%1: expected filters ''%2'', got ''%3''', Site, Expected, Logged);
    end;

    // Rows 1 (ROW1) and 2 (ROW2) of "NXT Own View" in mode Mode, deleted by DeleteAll(true) under the filter 1..2, as the TV
    // cells; the log keeps row 1's note.
    local procedure DeleteAllView(Mode: Integer)
    begin
        DeleteAllViews(Mode, Mode);
    end;

    // Rows 1, 2 and 3 of "NXT Own View" in modes Mode1, Mode2 and Mode3, the log empty.
    local procedure InsertViewRows(Mode1: Integer; Mode2: Integer; Mode3: Integer)
    var
        R: Record "NXT Own View";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Mode := Mode1;
        R.Insert(false);
        R."Entry No." := 2;
        R.Note := 'ROW2';
        R.Mode := Mode2;
        R.Insert(false);
        R."Entry No." := 3;
        R.Note := 'ROW3';
        R.Mode := Mode3;
        R.Insert(false);
        Log.Reset();
    end;

    // The same with row 1 in mode Mode1 and row 2 in mode Mode2.
    local procedure DeleteAllViews(Mode1: Integer; Mode2: Integer)
    var
        R: Record "NXT Own View";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Mode := Mode1;
        R.Insert(false);
        R."Entry No." := 2;
        R.Note := 'ROW2';
        R.Mode := Mode2;
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
    end;

    local procedure ExpectDep(Site: Text; Expected: Text)
    var
        DepLog: Codeunit "NXT Dep Log";
    begin
        if DepLog.Get(Site) <> Expected then
            Error('%1: expected ''%2'', got ''%3''', Site, Expected, DepLog.Get(Site));
    end;

    // For a layout no cell measures, where main's xRec there may come from the bug: reports only that the OnValidate ran
    // (principle: a neighbor never asserts a value a cell shows BC does not give).
    local procedure ExpectNoted(Site: Text)
    begin
        ExpectRan(Site, Log.Get(Site));
    end;

    // The same for the log of the dependency app.
    local procedure ExpectDepNoted(Site: Text)
    var
        DepLog: Codeunit "NXT Dep Log";
    begin
        ExpectRan(Site, DepLog.Get(Site));
    end;

    local procedure ExpectRan(Site: Text; Logged: Text)
    begin
        if Logged = '<not noted>' then
            Error('%1: the OnValidate did not run', Site);
    end;
}
