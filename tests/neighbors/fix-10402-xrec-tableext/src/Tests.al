codeunit 70407 "NXT Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXT Log";

    // A table without extensions: the rows of a DeleteAll(true) give the OnValidate the row as read with the caller's
    // filters (corpus PR 2010 at a4033236, XRecOwnValidateTests.al TP_DeleteAll_Range_Direct :1158).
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
    // PR 2010 XRecOwnValidateTests.al:803 P.D) with the caller's filters (a chain: the trigger's xRec in a row,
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

    // A whole write before the call (R := Other in the test method, one of the writes of corpus PR 1949 that
    // al-vm records/whole_write_cells.rs admits): no cell measures the table's own code after such a write, so the
    // Validate in its own OnInsert keeps main's xRec, Rec before the Validate. The test asserts that kept answer, not
    // BC's, so that a change serving it shows here.
    [Test]
    procedure Own_Insert_AfterWholeWrite()
    var
        R: Record "NXT Own";
        Other: Record "NXT Own";
    begin
        R.DeleteAll(false);
        R.Init();
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(true);
        Other.Get(1);
        R := Other;
        R."Entry No." := 2;
        R.Note := 'CALL';
        Log.Reset();
        R.Insert(true);
        Expect('OWN.AUX', 'TRIG');
    end;

    // The row as DeleteAll read it, with no filters: a row of a DeleteAll(true) on a temporary record of a table without
    // extensions, a chain of XRecOwnValidateTests.al T0_DeleteAll_Range_Temporary :1012 (the row with no filters on a
    // temporary record) and TP_DeleteAll_Range_Direct :1158 (a Validate called straight from the own OnDelete).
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
    // chain of XRecOwnValidateTests.al ER_DeleteAll_Range :1116 (one extension beside the own OnDelete) and
    // E3_DeleteAll_Range_FirstExt :1320 (the Validate in an extension's OnBeforeDelete).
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
    // the caller's filters, the shape of XRecOwnValidateTests.al EO_DeleteAll_Range_ExtProc :1268.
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

    // A Validate in a table extension's OnBeforeDelete in a row of a DeleteAll(true) on a table with three extensions of this
    // app: the row with the caller's filters (E3_DeleteAll_Range_FirstExt :1320).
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

    // The same with six extensions of this app: the number of extensions decides nothing (E3, E4 and E5_DeleteAll_Range_*
    // :1320-:1656 give one answer in every position), so the Validate gets the row with the caller's filters.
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
        Expect('EXTROW6.AUX', 'ROW1/Entry No.: 1..2');
    end;

    // One extension of this app on a table of another app (deps/dep-row) with no own trigger, its OnBeforeDelete validating
    // without DR's ReadX: the body differs from DR_DeleteAll_Range :1974's, so the Validate keeps main's xRec; the test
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

    // A copy of DR's table and extension: the row with the caller's filters (DR_DeleteAll_Range :1974).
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
    // field each: the row with the caller's filters (T6_DeleteAll_Range :1855).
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

    // The same with three extensions of this app, a field each (T3_DeleteAll_Range :1797).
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
    // the number of extensions decides nothing (TV_DeleteAll_SetFilterInTrigger :1718 with none,
    // TV1_DeleteAll_SetFilterInTrigger :1765 with one), so the Validate gets the row with Rec's filters.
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
        Expect('OWN2F.AUX', 'ROW1/Entry No.: 1..9');
    end;

    // On a temporary record of a table with one extension of this app, a field only: between the temporary cells with no
    // extension (T0_DeleteAll_Range_Temporary :1012) and one that declares OnBeforeDelete (T1D_DeleteAll_Range_Temporary
    // :1040), the number of extensions decides nothing, so the Validate gets the row with no filters (main gives the same).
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
    // extension only (T1D_DeleteAll_Range :857), so the Validate keeps main's xRec.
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
    // as T1D_DeleteAll_Range :857 has it (OnBeforeInsert and OnBeforeDelete, its bodies), so the Validate keeps main's xRec.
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

    // With one extension of this app as T1D_DeleteAll_Range :857's, its triggers and bodies the cell's: the Validate gets
    // the row with the caller's filters. A chain: this table's OnDelete validates straight, as TP_DeleteAll_Range_Direct
    // :1158's, where the cell's reads xRec first.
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

    // The T1D extension with a second extension of this app beside it, a field only: the row with the caller's filters
    // (T1D_DeleteAll_Range :857; field-only extensions are no shape, T0-T6, also beside declaring ones, E4 :1348, E5 :1376). A
    // chain with TP_DeleteAll_Range_Direct :1158, as OwnT1D_DeleteAll_OwnValidates.
    [Test]
    procedure OwnT1DPlus_DeleteAll_FieldExtBeside()
    var
        R: Record "NXT Own T1D Plus";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        Expect('OWNT1DP.AUX', 'ROW1/Entry No.: 1..2');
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
    // (T1_DeleteAll_Range :1674), so the Validate keeps main's xRec.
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
    // caller's filters (DX_DeleteAll_Range :1914).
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
    // (DR_DeleteAll_Range :1974 has no own trigger), so the Validate keeps main's xRec; the test reads its fields only.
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

    // A table of another app (deps/dep-row) with no extension, whose own OnDelete validates: the row with the caller's
    // filters (D0_DeleteAll_Range :1884).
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

    // The same with one extension of its own app, a field only (DS_DeleteAll_Range :1944).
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

    // The same with two extensions of its own app, a field each: the number decides nothing (D0 :1884 with none, DS :1944
    // with one), so the Validate gets the row with the caller's filters.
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
        ExpectDep('DEP2.AUX', 'ROW1/Entry No.: 1..2');
    end;

    // The same with two extensions of this app, a field each: the number decides nothing (DX_DeleteAll_Range :1914 with
    // one, as T0-T6 on a table of the app under test), so the Validate gets the row with the caller's filters.
    [Test]
    procedure DepOwnTwo_DeleteAll_OtherAppFieldExts()
    var
        R: Record "NXT Dep Own Two";
        DepLog: Codeunit "NXT Dep Log";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        DepLog.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectDep('DEPOWN2.AUX', 'ROW1/Entry No.: 1..2');
    end;

    // DR's copy with a second extension of this app beside DR's, a field only: the row with the caller's filters
    // (DR_DeleteAll_Range :1974; field-only extensions beside declaring ones are no shape, E4_DeleteAll_Range_FirstExt :1348,
    // E5_DeleteAll_Range_FirstExt :1376).
    [Test]
    procedure DepDRPlus_DeleteAll_FieldExtBeside()
    var
        R: Record "NXT Dep DR Plus";
        DepLog: Codeunit "NXT Dep Log";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        DepLog.Reset();
        R.SetRange("Entry No.", 1, 2);
        R.DeleteAll(true);
        ExpectDep('70498.AUX', 'ROW1/Entry No.: 1..2');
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

    // DR's layout, the Validate in a procedure the extension's OnBeforeDelete calls: DR_DeleteAll_Range :1974 measures it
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
    // (TV_DeleteAll_SetRangeInTrigger :1703).
    [Test]
    procedure View_DeleteAll_SetRangeInTrigger()
    begin
        DeleteAllView(1);
        Expect('VIEW1.AUX', 'ROW1/Entry No.: 1');
    end;

    // A SetFilter on the primary key that keeps both rows in the view, then a Validate: the same, for row 2 too, after its
    // own SetFilter (TV_DeleteAll_SetFilterInTrigger :1718, l1 and l2).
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

    // A SetFilter on a field outside the primary key: the cells filter on Entry No. only, so the Validate keeps main's xRec,
    // whose filters are Rec's, the caller's beside the act's (corpus PR 2032 DeleteAllRowViewTests.al
    // DeleteAllTrue_CallerKeyRange_RecCarriesCallerView). Only its filters are asserted.
    [Test]
    procedure View_DeleteAll_SetFilterOffKey()
    begin
        DeleteAllView(4);
        ExpectFilters('VIEW4.AUX', 'Entry No.: 1..2, Note: <>X');
    end;

    // The cells' SetFilter in the trigger, then the Validate in a procedure the trigger calls: the chain of
    // TV_DeleteAll_SetFilterInTrigger :1718 and TP_DeleteAll_Range_Proc :1144 (a hop is no shape).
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

    // The cells' SetFilter, then a procedure on Rec reads its xRec: the chain of TV_DeleteAll_SetFilterInTrigger :1718 and
    // T0_DeleteAll_Range :783 (P.D, the row's fields): the row's fields with Rec's filters.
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

    // Row 1 runs a SetFilter that leaves Rec's view at its own row, the view DeleteAllTrue_SetRangeOwnRowInFirst_EndsLoop's
    // SetRange leaves (corpus PR 2032 DeleteAllRowViewTests.al): the loop ends, row 2 does not run.
    [Test]
    procedure View_DeleteAll_RowAfterViewLeftOut()
    begin
        DeleteAllViews(7, 2);
        ExpectNotRun('VIEW2.AUX.2');
    end;

    // Row 1 runs a SetRange that keeps both rows (a view no cell reads), row 2 no write: row 2 enters with row 1's view,
    // which Rec carries (corpus PR 2032 at 6acb0cd2 DeleteAllRowViewTests.al:422
    // DeleteAllTrue_SetFilterWiderInFirst_DeletesRowOutsideCaller) and no cell reads an xRec in, so it keeps main's
    // xRec. Only its filters, Rec's, are asserted.
    [Test]
    procedure View_DeleteAll_RowAfterViewWritten()
    begin
        DeleteAllViews(8, 0);
        ExpectFilters('VIEW0.AUX.2', 'Entry No.: 1..9');
    end;

    // Row 1 runs SetCurrentKey on the key Rec already has, which leaves its view as it was, row 2 the cells' SetFilter:
    // row 2 enters with the caller's view and is TV_DeleteAll_SetFilterInTrigger's row (corpus PR 2010 at a4033236
    // XRecOwnValidateTests.al:1718): the row with Rec's filters.
    [Test]
    procedure View_DeleteAll_RowAfterOtherViewWrite()
    begin
        DeleteAllViews(13, 2);
        Expect('VIEW2.AUX.2', 'ROW2/Entry No.: 1..9');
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
    // left: no cell reads a SetRange in a row that inherited a view, so row 2 keeps main's xRec (only its filters are
    // asserted), and the loop ends: row 3 does not run (the loop follows Rec's view after every row, corpus PR 2032
    // DeleteAllRowViewTests.al; a SetRange to the own row in a later row is measured in its second round).
    [Test]
    procedure View_DeleteAll_InheritedSetRange()
    var
        Holder: Codeunit "NXT View Holder";
    begin
        InsertViewRows(2, 16, 0);
        Holder.DeleteAllRows(3);
        ExpectFilters('VIEW16.AUX.2', 'Entry No.: 2');
        ExpectNotRun('VIEW0.AUX.3');
    end;

    // Of three rows, row 1 sets the caller's filter to row 10 and runs a DeleteAll(true) on it (a DeleteAll in a trigger,
    // whose row keeps main's xRec as on main), row 2 the cells' SetFilter: the outer rows go on through their own record,
    // whose view the caller's write leaves alone (corpus PR 2032: Rec is the caller's copy), but no cell measures the copy
    // of a row whose caller's view changed, so row 2 keeps main's xRec. Only their filters are asserted.
    [Test]
    procedure View_DeleteAll_NestedDeleteAllKeepsRowsLeft()
    var
        Holder: Codeunit "NXT View Holder";
        R: Record "NXT Own View";
    begin
        InsertViewRows(17, 2, 0);
        R."Entry No." := 10;
        R.Note := 'ROW10';
        R.Mode := 14;
        R.Insert(false);
        Holder.DeleteAllRows(3);
        ExpectFilters('VIEW14.AUX.10', 'Entry No.: 10');
        ExpectFilters('VIEW2.AUX.2', 'Entry No.: 1..9');
    end;

    // Row 1 runs SetRecFilter, which leaves Rec's view at its own row, the view DeleteAllTrue_SetRangeOwnRowInFirst_EndsLoop's
    // SetRange leaves (corpus PR 2032 DeleteAllRowViewTests.al): the loop ends, row 2 does not run.
    [Test]
    procedure View_DeleteAll_RowAfterSetRecFilter()
    begin
        DeleteAllViews(18, 2);
        ExpectNotRun('VIEW2.AUX.2');
    end;

    // The trigger writes its xRec's view (a write of Rec's view in BC's statements, unmeasured in a row), then the
    // Validate: the row keeps main's xRec. Whether BC's Rec, and so row 2, takes that view is not measured: the test
    // reports that both Validates ran.
    [Test]
    procedure View_DeleteAll_XrecSetFilter()
    begin
        DeleteAllViews(19, 2);
        ExpectNoted('VIEW19.AUX');
        ExpectNoted('VIEW2.AUX.2');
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
    // view in BC (corpus PR 1938 Plain_Xw_*), so the row's view is written and the Validate keeps main's xRec, whose view
    // the runner does not share; the test reports that it ran.
    [Test]
    procedure View_DeleteAll_ModifyXrecSetFilter()
    begin
        DeleteAllView(22);
        ExpectNoted('VIEW22.AUX');
    end;

    // A Modify(true) of a record of another table whose OnModify writes its xRec's view, then the Validate: that xRec
    // is no xRec of the row's Rec and neither Rec's view nor its value passes through it, so the row keeps the copy
    // (TP_DeleteAll_Range_Direct :1158, V :1166).
    [Test]
    procedure View_DeleteAll_OtherTableXrecSetFilter()
    begin
        DeleteAllView(24);
        Expect('VIEW24.AUX', 'ROW1/Entry No.: 1..2');
    end;

    // The caller has row 1 marked with MarkedOnly off, so row 1 runs no call; its OnDelete clears the caller's marks,
    // and row 2, which then gets one, validates: Rec still holds the marks it took from the caller, a view no cell reads
    // an xRec in, so row 2 keeps main's xRec. Only its filters, Rec's, are asserted.
    [Test]
    procedure View_DeleteAll_CallerWrittenWithoutCall()
    var
        Holder: Codeunit "NXT View Holder";
    begin
        InsertViewRows(25, 0, 0);
        Holder.DeleteAllRowsMarked(2);
        ExpectFilters('VIEW0.AUX.2', 'Entry No.: 1..2');
    end;

    // Row 1 writes the view of the DeleteAll's caller, then validates, and row 2 validates with no write of its own:
    // Rec keeps its own view (corpus PR 2032: Rec is the caller's copy), but no cell measures the copy of a row whose
    // caller's view changed, so both keep main's xRec. Only row 2's filters, Rec's, are asserted.
    [Test]
    procedure View_DeleteAll_CallerViewWritten()
    var
        Holder: Codeunit "NXT View Holder";
    begin
        InsertViewRows(23, 0, 0);
        Holder.DeleteAllRows(2);
        ExpectFilters('VIEW0.AUX.2', 'Entry No.: 1..2');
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

    // SB cells: an OnBeforeDeleteEvent subscriber assigns Aux := 5 before the own OnDelete of each DeleteAll(true) row of a
    // table without extensions. The write stays in Rec, xRec stays the row as read: in the procedure the trigger calls
    // unqualified (P.D) and in the OnValidate of its Validate, with the caller's filters (T0_DeleteAll_Range_SubscriberAssigns
    // :2357). Main gave the procedure Rec as the subscriber left it and the OnValidate Rec before the Validate.
    [Test]
    procedure Sub_DeleteAll_PlainAssigns()
    begin
        SubPlainDeleteAll('ASSIGN', false);
        Expect('SUBP.PD', 'ROW1/2');
        Expect('SUBP.V9', 'ROW1/2');
        Expect('SUBP.VF9', 'Entry No.: 1..2');
    end;

    // The subscriber validates Aux to 5: its OnValidate gets the row as read too (T0_DeleteAll_Range_SubscriberValidates
    // :2374); the filters of that xRec are not asserted (issue 10441: the row's Rec lacks the caller's filters).
    [Test]
    procedure Sub_DeleteAll_PlainValidates()
    begin
        SubPlainDeleteAll('VALIDATE', false);
        Expect('SUBP.V5', 'ROW1/2');
        Expect('SUBP.PD', 'ROW1/2');
        Expect('SUBP.V9', 'ROW1/2');
        Expect('SUBP.VF9', 'Entry No.: 1..2');
    end;

    // The subscriber only reads Rec: the row as read (T0_DeleteAll_Range_SubscriberReads :2393).
    [Test]
    procedure Sub_DeleteAll_PlainReads()
    begin
        SubPlainDeleteAll('READ', false);
        Expect('SUBP.S', 'ROW1/2');
        Expect('SUBP.PD', 'ROW1/2');
        Expect('SUBP.V9', 'ROW1/2');
        Expect('SUBP.VF9', 'Entry No.: 1..2');
    end;

    // The subscriber runs GetFilters on Rec and nothing else, the record method the SB cells' subscribers run in their log
    // (T0_DeleteAll_Range_SubscriberReads :2393): the row as read. Its filters are not asserted (issue 10441: the row's
    // Rec lacks the caller's filters).
    [Test]
    procedure Sub_DeleteAll_PlainGetFilters()
    begin
        SubPlainDeleteAll('GETFILTERS', false);
        ExpectNoted('SUBP.SF');
        Expect('SUBP.PD', 'ROW1/2');
        Expect('SUBP.V9', 'ROW1/2');
        Expect('SUBP.VF9', 'Entry No.: 1..2');
    end;

    // The subscriber writes Sub, which the own trigger leaves: Rec keeps the write, P.D's xRec the row as read
    // (S0_DeleteAll_Range_SubscriberAssigns :2611, `P.D r=SUBS x=ROW1/2/`).
    [Test]
    procedure Sub_DeleteAll_KeepAssigns()
    var
        R: Record "NXT Sub Keep";
        Act: Codeunit "NXT Sub Act";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Aux := 2;
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        Act.SetAct('KEEP');
        R.DeleteAll(true);
        Act.SetAct('');
        Expect('SUBK.PD', 'SUBS|ROW1/');
    end;

    // The subscriber writes two fields: the cells' subscriber writes one, so the row keeps main's answer.
    [Test]
    procedure Sub_DeleteAll_PlainTwoFieldsKeepsMain()
    begin
        SubPlainDeleteAll('TWOFIELDS', false);
        ExpectNoted('SUBP.PD');
        ExpectNoted('SUBP.V9');
    end;

    // The subscriber writes the primary key: the cells' subscriber writes a field outside it, so the row keeps main's
    // answer. Row 1, the only row in the caller's filter, moves to key 3, a row outside it, which the delete then removes.
    [Test]
    procedure Sub_DeleteAll_PlainKeyWriteKeepsMain()
    var
        R: Record "NXT Sub Plain";
        Act: Codeunit "NXT Sub Act";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Aux := 2;
        R.Insert(false);
        R."Entry No." := 3;
        R.Note := 'ROW3';
        R.Aux := 6;
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        Act.SetAct('KEYWRITE');
        R.DeleteAll(true);
        Act.SetAct('');
        ExpectNoted('SUBP.PD');
        ExpectNoted('SUBP.V9');
    end;

    // The subscriber validates a field whose OnValidate assigns another field of Rec: two fields written, so the row keeps
    // main's answer.
    [Test]
    procedure Sub_DeleteAll_PlainValidateAssignsKeepsMain()
    begin
        SubPlainDeleteAll('VALASSIGNS', false);
        ExpectNoted('SUBP.PD');
        ExpectNoted('SUBP.V9');
    end;

    // The subscriber validates a field whose OnValidate runs TestField on Rec: a record method of the subscriber's act the
    // cells do not run, so the row keeps main's answer.
    [Test]
    procedure Sub_DeleteAll_PlainValidateMethodKeepsMain()
    begin
        SubPlainDeleteAll('VALMETHOD', false);
        ExpectNoted('SUBP.PD');
        ExpectNoted('SUBP.V9');
    end;

    // A subscriber that only reads Rec under a caller's SetFilter 1|2 (the A|B form of T4_DeleteAll_FilterAlternatives
    // :914, a table no subscriber runs on): no cell runs a subscriber under it, so the row keeps main's answer.
    [Test]
    procedure Sub_DeleteAll_PlainReadsOrFilterKeepsMain()
    var
        R: Record "NXT Sub Plain";
        Act: Codeunit "NXT Sub Act";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Aux := 2;
        R.Insert(false);
        R."Entry No." := 2;
        R.Note := 'ROW2';
        R.Aux := 4;
        R.Insert(false);
        Log.Reset();
        R.SetFilter("Entry No.", '1|2');
        Act.SetAct('READ');
        R.DeleteAll(true);
        Act.SetAct('');
        ExpectNoted('SUBP.S');
        ExpectNoted('SUBP.V9');
    end;

    // The assignment under a caller's SetRange of one value on a field outside the key (TV_DeleteAll_CallerOffKey_* :2238,
    // :2253 run the corpus subscriber under it, doing nothing to Rec): no SB cell measures an act there, so the row keeps
    // main's answer.
    [Test]
    procedure Sub_DeleteAll_PlainOtherFieldAssignKeepsMain()
    var
        R: Record "NXT Sub Plain";
        Act: Codeunit "NXT Sub Act";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Aux := 2;
        R.Insert(false);
        R."Entry No." := 2;
        R.Note := 'ROW2';
        R.Aux := 4;
        R.Insert(false);
        Log.Reset();
        R.SetRange(Note, 'ROW1');
        Act.SetAct('ASSIGN');
        R.DeleteAll(true);
        Act.SetAct('');
        ExpectNoted('SUBP.PD');
        ExpectNoted('SUBP.V9');
    end;

    // The assignment under a caller's SetRange of one value on the key (1..1): the SB cells' caller filters 1..2, two
    // different ends, so the row keeps main's answer.
    [Test]
    procedure Sub_DeleteAll_PlainKeyOneValueAssignKeepsMain()
    var
        R: Record "NXT Sub Plain";
        Act: Codeunit "NXT Sub Act";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Aux := 2;
        R.Insert(false);
        R."Entry No." := 2;
        R.Note := 'ROW2';
        R.Aux := 4;
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1);
        Act.SetAct('ASSIGN');
        R.DeleteAll(true);
        Act.SetAct('');
        ExpectNoted('SUBP.PD');
        ExpectNoted('SUBP.V9');
    end;

    // The assignment under a caller without a filter: the SB cells' caller filters the key, so the row keeps main's answer.
    [Test]
    procedure Sub_DeleteAll_PlainNoCallerFilterKeepsMain()
    var
        R: Record "NXT Sub Plain";
        Act: Codeunit "NXT Sub Act";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Aux := 2;
        R.Insert(false);
        Log.Reset();
        Act.SetAct('ASSIGN');
        R.DeleteAll(true);
        Act.SetAct('');
        ExpectNoted('SUBP.PD');
        ExpectNoted('SUBP.V9');
    end;

    // A subscriber that only reads Rec on the E3 layout (E3_DeleteAll_Range_FirstExt :1320), where no cell runs one: the
    // row keeps main's answer, the copy with Rec's view.
    [Test]
    procedure Sub_DeleteAll_ExtThreeReadsKeepsMain()
    var
        R: Record "NXT Sub Ext Three";
        Act: Codeunit "NXT Sub Act";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        Act.SetAct('READ');
        R.DeleteAll(true);
        Act.SetAct('');
        ExpectNoted('SUBE3.S');
        ExpectFilters('SUBE3.AUX', Log.Get('SUBE3.RF'));
    end;

    // The same assignment with one extension of the table's app that adds a field only (T1_DeleteAll_Range_SubscriberAssigns
    // :2410). Main gave the OnValidate the row without the caller's filters.
    [Test]
    procedure Sub_DeleteAll_OneAssigns()
    begin
        SubOneDeleteAll('ASSIGN');
        Expect('SUB1.PD', 'ROW1/2');
        Expect('SUB1.V9', 'ROW1/2');
        Expect('SUB1.VF9', 'Entry No.: 1..2');
    end;

    // The subscriber runs TestField on Rec before its assignment: no cell measures a record method of the subscriber but
    // GetFilters and a first Validate, so the row keeps main's answer (no call runs for it).
    [Test]
    procedure Sub_DeleteAll_PlainTestFieldKeepsMain()
    begin
        SubPlainDeleteAll('TESTFIELD', false);
        ExpectNoted('SUBP.PD');
        ExpectNoted('SUBP.V9');
    end;

    // The same with one field-only extension: main's measured call gives the copy Rec's view, not the caller's filters
    // (in BC Rec holds the caller's filters too, issue 10441, so xRec's filters are Rec's there as well).
    [Test]
    procedure Sub_DeleteAll_OneTestFieldKeepsMain()
    begin
        SubOneDeleteAll('TESTFIELD');
        ExpectNoted('SUB1.V9');
        ExpectSame('SUB1.VF9', Log.Get('SUB1.VF9'), Log.Get('SUB1.RF9'));
    end;

    // The subscriber assigns Note and then validates Aux: no cell measures a Validate after a write of the subscriber, so
    // the row keeps main's answer.
    [Test]
    procedure Sub_DeleteAll_PlainAssignThenValidateKeepsMain()
    begin
        SubPlainDeleteAll('ASSIGNVALIDATE', false);
        ExpectNoted('SUBP.V5');
        ExpectNoted('SUBP.PD');
        ExpectNoted('SUBP.V9');
    end;

    // The assignment on a temporary record: the SB cells run normal records only, so the row keeps main's answer.
    [Test]
    procedure Sub_DeleteAll_PlainTemporaryKeepsMain()
    begin
        SubPlainDeleteAll('ASSIGN', true);
        ExpectNoted('SUBP.PD');
        ExpectNoted('SUBP.V9');
    end;

    // The assignment, then LockTable on Rec in the own OnDelete before its procedure: from that record method on the row
    // keeps main's answer, also in the trigger's xRec the procedure shares.
    [Test]
    procedure Sub_DeleteAll_TouchInTriggerKeepsMain()
    var
        R: Record "NXT Sub Touch";
        Act: Codeunit "NXT Sub Act";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Aux := 2;
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        Act.SetAct('ASSIGN');
        R.DeleteAll(true);
        Act.SetAct('');
        ExpectNoted('SUBT.PD');
        ExpectNoted('SUBT.V9');
    end;

    // The assignment on a dependency app's table without extensions (D0_DeleteAll_Range :1884): the SB cells run tables of
    // the app under test only, so the row keeps main's answer.
    [Test]
    procedure Sub_DeleteAll_DepZeroKeepsMain()
    var
        R: Record "NXT Dep Zero Sub";
        DepLog: Codeunit "NXT Dep Log";
        Act: Codeunit "NXT Sub Act";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        DepLog.Reset();
        R.SetRange("Entry No.", 1, 2);
        Act.SetAct('ASSIGN');
        R.DeleteAll(true);
        Act.SetAct('');
        ExpectDepNoted('DEP0S.AUX');
    end;

    // The assignment on the T1D layout (T1D_DeleteAll_Range :857), whose extension declares triggers: the SB cells run
    // extensions that add fields only, so the row keeps main's answer, the copy with Rec's view.
    [Test]
    procedure Sub_DeleteAll_T1DKeepsMain()
    var
        R: Record "NXT Sub T1D";
        Act: Codeunit "NXT Sub Act";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        Act.SetAct('ASSIGN');
        R.DeleteAll(true);
        Act.SetAct('');
        ExpectNoted('SUBT1D.AUX');
        ExpectFilters('SUBT1D.AUX', Log.Get('SUBT1D.RF'));
    end;

    // Row 1 runs the TV cells' SetFilter that keeps both rows in the view (TV_DeleteAll_SetFilterInTrigger :1718); before
    // row 2, which enters with that view, the subscriber assigns Aux: the SB cells' rows enter with no such view, so row 2
    // keeps main's answer.
    [Test]
    procedure Sub_DeleteAll_InheritedViewKeepsMain()
    var
        Act: Codeunit "NXT Sub Act";
    begin
        Act.SetAct('ROW2');
        DeleteAllView(2);
        Act.SetAct('');
        Expect('VIEW2.AUX', 'ROW1/Entry No.: 1..9');
        ExpectNoted('VIEW2.AUX.2');
    end;

    // Rows 1 (ROW1, Aux 2) and 2 (ROW2, Aux 4) of "NXT Sub Plain", normal or temporary, deleted by DeleteAll(true) under the
    // filter 1..2 while the subscriber acts by SubAct.
    local procedure SubPlainDeleteAll(SubAct: Code[20]; IsTemp: Boolean)
    var
        R: Record "NXT Sub Plain";
        T: Record "NXT Sub Plain" temporary;
    begin
        if IsTemp then
            SubPlainRows(T, SubAct)
        else
            SubPlainRows(R, SubAct);
    end;

    local procedure SubPlainRows(var R: Record "NXT Sub Plain"; SubAct: Code[20])
    var
        Act: Codeunit "NXT Sub Act";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Aux := 2;
        R.Insert(false);
        R."Entry No." := 2;
        R.Note := 'ROW2';
        R.Aux := 4;
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        Act.SetAct(SubAct);
        R.DeleteAll(true);
        Act.SetAct('');
    end;

    // The same rows of "NXT Sub One".
    local procedure SubOneDeleteAll(SubAct: Code[20])
    var
        R: Record "NXT Sub One";
        Act: Codeunit "NXT Sub Act";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Aux := 2;
        R.Insert(false);
        R."Entry No." := 2;
        R.Note := 'ROW2';
        R.Aux := 4;
        R.Insert(false);
        Log.Reset();
        R.SetRange("Entry No.", 1, 2);
        Act.SetAct(SubAct);
        R.DeleteAll(true);
        Act.SetAct('');
    end;

    // The refused runs come last: a test after a refused one is flagged ran-after-refused-step.

    local procedure Expect(Site: Text; Expected: Text)
    begin
        if Log.Get(Site) <> Expected then
            Error('%1: expected ''%2'', got ''%3''', Site, Expected, Log.Get(Site));
    end;

    // For a layout no cell measures, where the Validate keeps main's xRec: reads xRec's fields only. Every measured layout
    // gives the row's fields with the caller's filters (T0_DeleteAll_Range :783 to T6_DeleteAll_Range :1855,
    // ER_DeleteAll_Range :1116), so main's empty filters there come from the bug and are not asserted.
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

    // The caller filters the first field of a two-field key, the row's SetRange on the second keeps this row only: Rec
    // carries the caller's filter beside the act's, so the Validate gets the row with both
    // (TK_DeleteAll_OtherKeyField_SetRangeInTrigger :2207).
    [Test]
    procedure View_DeleteAll_OtherKeyFieldSetRange()
    begin
        DeleteAllTwoKey(1);
        Expect('TK1.AUX', 'ROW1/Doc No.: 1, Line No.: 1');
    end;

    // The same with a SetFilter on the second field that keeps every row (TK_DeleteAll_OtherKeyField_SetFilterInTrigger
    // :2222).
    [Test]
    procedure View_DeleteAll_OtherKeyFieldSetFilter()
    begin
        DeleteAllTwoKey(2);
        Expect('TK2.AUX', 'ROW1/Doc No.: 1, Line No.: 1..9');
    end;

    // The caller filters a field outside the key (Mode), the row's SetRange on the key keeps this row only: the same
    // (TV_DeleteAll_CallerOffKey_SetRangeInTrigger :2238).
    [Test]
    procedure View_DeleteAll_CallerOffKeySetRange()
    begin
        DeleteAllViewsCaller(1, 1);
        Expect('VIEW1.AUX', 'ROW1/Entry No.: 1, Mode: 1');
    end;

    // The same with the cells' SetFilter, which keeps every row, for both rows
    // (TV_DeleteAll_CallerOffKey_SetFilterInTrigger :2253).
    [Test]
    procedure View_DeleteAll_CallerOffKeySetFilter()
    begin
        DeleteAllViewsCaller(2, 1);
        Expect('VIEW2.AUX', 'ROW1/Entry No.: 1..9, Mode: 2');
        Expect('VIEW2.AUX.2', 'ROW2/Entry No.: 1..9, Mode: 2');
    end;

    // The caller filters the key in filter group 2, the row's SetFilter writes the key in the standard group, which leaves
    // group 2 alone: no cell measures a caller's filter in another group (the caller's filters are measured in group 0
    // only, `filters_as_measured`), so the Validate keeps main's xRec; the test reports that it ran.
    [Test]
    procedure View_DeleteAll_CallerGroupTwoSetFilter()
    begin
        DeleteAllViewsCaller(2, 2);
        ExpectNoted('VIEW2.AUX');
    end;

    // No caller's filter, the row's SetRange keeps this row only: the row with Rec's filters
    // (TV_DeleteAll_NoCallerFilter_SetRangeInTrigger :2269).
    [Test]
    procedure View_DeleteAll_NoCallerFilterSetRange()
    begin
        DeleteAllViewsCaller(1, 0);
        Expect('VIEW1.AUX', 'ROW1/Entry No.: 1');
    end;

    // The same with the cells' SetFilter, for both rows (TV_DeleteAll_NoCallerFilter_SetFilterInTrigger :2284).
    [Test]
    procedure View_DeleteAll_NoCallerFilterSetFilter()
    begin
        DeleteAllViewsCaller(2, 0);
        Expect('VIEW2.AUX', 'ROW1/Entry No.: 1..9');
        Expect('VIEW2.AUX.2', 'ROW2/Entry No.: 1..9');
    end;

    // Rows 1 and 2 of "NXT Own View" in mode Mode, deleted by DeleteAll(true) under a filter on Mode (CallerFilter 1),
    // Entry No. 1..2 in filter group 2 (2) or none (0).
    local procedure DeleteAllViewsCaller(Mode: Integer; CallerFilter: Integer)
    var
        R: Record "NXT Own View";
    begin
        R.DeleteAll(false);
        R."Entry No." := 1;
        R.Note := 'ROW1';
        R.Mode := Mode;
        R.Insert(false);
        R."Entry No." := 2;
        R.Note := 'ROW2';
        R.Insert(false);
        Log.Reset();
        if CallerFilter = 1 then
            R.SetRange(Mode, Mode);
        if CallerFilter = 2 then begin
            R.FilterGroup(2);
            R.SetRange("Entry No.", 1, 2);
            R.FilterGroup(0);
        end;
        R.DeleteAll(true);
    end;

    // Rows (1, 1) and (1, 2) of "NXT Own Two Key" in mode Mode, deleted by DeleteAll(true) under the caller's filter on
    // Doc No.
    local procedure DeleteAllTwoKey(Mode: Integer)
    var
        R: Record "NXT Own Two Key";
    begin
        R.DeleteAll(false);
        R."Doc No." := 1;
        R."Line No." := 1;
        R.Note := 'ROW1';
        R.Mode := Mode;
        R.Insert(false);
        R."Line No." := 2;
        R.Note := 'ROW2';
        R.Insert(false);
        Log.Reset();
        R.SetRange("Doc No.", 1);
        R.DeleteAll(true);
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

    // For a row BC does not run: its OnValidate did not run.
    local procedure ExpectNotRun(Site: Text)
    begin
        if Log.Get(Site) <> '<not noted>' then
            Error('%1: the row ran: ''%2''', Site, Log.Get(Site));
    end;

    local procedure ExpectSame(Site: Text; Logged: Text; Expected: Text)
    begin
        if Logged <> Expected then
            Error('%1: expected ''%2'', got ''%3''', Site, Expected, Logged);
    end;

    local procedure ExpectRan(Site: Text; Logged: Text)
    begin
        if Logged = '<not noted>' then
            Error('%1: the OnValidate did not run', Site);
    end;
}
