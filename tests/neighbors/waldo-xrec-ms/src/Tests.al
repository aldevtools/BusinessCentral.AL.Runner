// Neighbors of the xRec gate widening (corpus PR 1829, XRecMsTablesTests.al) on partner tables: layouts of more than four
// extensions, record methods in the table's own trigger and call sites. Each extension trigger checks xRec.Name against the
// caller's record (NXS Log). The Microsoft-table cells are run from the probe itself (see the pull request).

codeunit 54800 "NXS Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXS Log";
        Setup: Codeunit "NXS Setup";

    [Test]
    procedure Four_Insert()
    var
        R: Record "NXS Four";
    begin
        Setup.Clean();
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Insert(true);
        Log.Verify(12);
    end;

    [Test]
    procedure Own_Validate_Insert()
    var
        R: Record "NXS Own";
    begin
        Setup.Clean();
        Setup.Seed(900, 'SEED');
        Log.SetMode('validate');
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Aux := 'AUX0';
        R.Insert(true);
        Log.SetMode('');
        Log.Verify(6);
    end;

    [Test]
    procedure Own_Validate_Delete()
    var
        R: Record "NXS Own";
    begin
        Setup.Clean();
        Setup.Seed(900, 'SEED');
        Setup.Seed(1, 'CALLER');
        Log.SetMode('validate');
        R.Get(1);
        Log.Reset('CALLER');
        R.Delete(true);
        Log.SetMode('');
        Log.Verify(6);
    end;

    [Test]
    procedure Own_TestField_Insert()
    var
        R: Record "NXS Own";
    begin
        Setup.Clean();
        Setup.Seed(900, 'SEED');
        Log.SetMode('testfield');
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Aux := 'AUX0';
        R.Insert(true);
        Log.SetMode('');
        Log.Verify(6);
    end;

    [Test]
    procedure Own_TestField_Delete()
    var
        R: Record "NXS Own";
    begin
        Setup.Clean();
        Setup.Seed(900, 'SEED');
        Setup.Seed(1, 'CALLER');
        Log.SetMode('testfield');
        R.Get(1);
        Log.Reset('CALLER');
        R.Delete(true);
        Log.SetMode('');
        Log.Verify(6);
    end;

    [Test]
    procedure Own_GetFilter_Insert()
    var
        R: Record "NXS Own";
    begin
        Setup.Clean();
        Setup.Seed(900, 'SEED');
        Log.SetMode('getfilter');
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Aux := 'AUX0';
        R.Insert(true);
        Log.SetMode('');
        Log.Verify(6);
    end;

    [Test]
    procedure Own_GetFilter_Delete()
    var
        R: Record "NXS Own";
    begin
        Setup.Clean();
        Setup.Seed(900, 'SEED');
        Setup.Seed(1, 'CALLER');
        Log.SetMode('getfilter');
        R.Get(1);
        Log.Reset('CALLER');
        R.Delete(true);
        Log.SetMode('');
        Log.Verify(6);
    end;

    [Test]
    procedure Own_LockTable_Insert()
    var
        R: Record "NXS Own";
    begin
        Setup.Clean();
        Setup.Seed(900, 'SEED');
        Log.SetMode('locktable');
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Aux := 'AUX0';
        R.Insert(true);
        Log.SetMode('');
        Log.Verify(6);
    end;

    [Test]
    procedure Own_LockTable_Delete()
    var
        R: Record "NXS Own";
    begin
        Setup.Clean();
        Setup.Seed(900, 'SEED');
        Setup.Seed(1, 'CALLER');
        Log.SetMode('locktable');
        R.Get(1);
        Log.Reset('CALLER');
        R.Delete(true);
        Log.SetMode('');
        Log.Verify(6);
    end;

    [Test]
    procedure Own_CalcFields_Insert()
    var
        R: Record "NXS Own";
    begin
        Setup.Clean();
        Setup.Seed(900, 'SEED');
        Log.SetMode('calcfields');
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Aux := 'AUX0';
        R.Insert(true);
        Log.SetMode('');
        Log.Verify(6);
    end;

    [Test]
    procedure Own_CalcFields_Delete()
    var
        R: Record "NXS Own";
    begin
        Setup.Clean();
        Setup.Seed(900, 'SEED');
        Setup.Seed(1, 'CALLER');
        Log.SetMode('calcfields');
        R.Get(1);
        Log.Reset('CALLER');
        R.Delete(true);
        Log.SetMode('');
        Log.Verify(6);
    end;

    [Test]
    procedure Own_GetOther_Delete()
    var
        R: Record "NXS Own";
    begin
        Setup.Clean();
        Setup.Seed(900, 'SEED');
        Setup.Seed(1, 'CALLER');
        Log.SetMode('getother');
        R.Get(1);
        Log.Reset('CALLER');
        R.Delete(true);
        Log.SetMode('');
        Log.Verify(6);
    end;

    [Test]
    procedure Own_NoMethod_Insert()
    var
        R: Record "NXS Own";
    begin
        Setup.Clean();
        Setup.Seed(900, 'SEED');
        Log.SetMode('');
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Aux := 'AUX0';
        R.Insert(true);
        Log.SetMode('');
        Log.Verify(6);
    end;

    [Test]
    procedure Loc_Insert_FromOtherTableOnInsert()
    var
        P: Record "NXS Parent";
        Loc: Record "NXS Loc";
        Ev: Codeunit "NXS Events";
    begin
        Setup.Clean();
        Log.Reset('CALLER');
        P."Entry No." := 1;
        P.Insert(true);
        Log.Verify(12);
    end;

    [Test]
    procedure Loc_Delete_FromOtherTableOnDelete()
    var
        P: Record "NXS Parent";
        Loc: Record "NXS Loc";
        Ev: Codeunit "NXS Events";
    begin
        Setup.Clean();
        Loc."Entry No." := 3;
        Loc.Name := 'CALLER';
        Loc.Insert(false);
        Log.Reset('CALLER');
        P."Entry No." := 2;
        P.Insert(false);
        P.Delete(true);
        Log.SetMode('');
        Log.Verify(12);
    end;

    [Test]
    procedure Loc_Insert_FromSubscriber()
    var
        P: Record "NXS Parent";
        Loc: Record "NXS Loc";
        Ev: Codeunit "NXS Events";
    begin
        Setup.Clean();
        Log.Reset('CALLER');
        Ev.Raise('ins');
        Log.SetMode('');
        Log.Verify(12);
    end;

    [Test]
    procedure Loc_Delete_FromSubscriber()
    var
        P: Record "NXS Parent";
        Loc: Record "NXS Loc";
        Ev: Codeunit "NXS Events";
    begin
        Setup.Clean();
        Loc."Entry No." := 3;
        Loc.Name := 'CALLER';
        Loc.Insert(false);
        Log.Reset('CALLER');
        Ev.Raise('del');
        Log.SetMode('');
        Log.Verify(12);
    end;
}

// The shapes that keep main's answer (a refusal while the test runs), apart from the served ones above, so that no served
// pass runs after a refused step of its codeunit (review of PR 9995 r1, L3).
codeunit 54806 "NXS Kept Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXS Log";
        Setup: Codeunit "NXS Setup";

    [Test]
    procedure Many8_Insert()
    var
        R: Record "NXS Many8";
    begin
        Setup.Clean();
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Insert(true);
        Log.Verify(24);
    end;

    [Test]
    procedure Many8_Delete()
    var
        R: Record "NXS Many8";
    begin
        Setup.Clean();
        R."Entry No." := 2;
        R.Name := 'CALLER';
        R.Insert(false);
        Clear(R);
        R.Get(2);
        Log.Reset('CALLER');
        R.Delete(true);
        Log.Verify(24);
    end;

    [Test]
    procedure Many10_Insert()
    var
        R: Record "NXS Many10";
    begin
        Setup.Clean();
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Insert(true);
        Log.Verify(30);
    end;

    [Test]
    procedure Many10_Delete()
    var
        R: Record "NXS Many10";
    begin
        Setup.Clean();
        R."Entry No." := 2;
        R.Name := 'CALLER';
        R.Insert(false);
        Clear(R);
        R.Get(2);
        Log.Reset('CALLER');
        R.Delete(true);
        Log.Verify(30);
    end;

    [Test]
    procedure Many10C_Insert()
    var
        R: Record "NXS Many10C";
    begin
        Setup.Clean();
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Insert(true);
        Log.Verify(30);
    end;

    [Test]
    procedure Many10T_Insert()
    var
        R: Record "NXS Many10T";
    begin
        Setup.Clean();
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Insert(true);
        Log.Verify(30);
    end;

    [Test]
    procedure Many9_Insert()
    var
        R: Record "NXS Many9";
    begin
        Setup.Clean();
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Insert(true);
        Log.Verify(27);
    end;

    [Test]
    procedure Many11_Insert()
    var
        R: Record "NXS Many11";
    begin
        Setup.Clean();
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Insert(true);
        Log.Verify(33);
    end;

    [Test]
    procedure Many8U_Insert()
    var
        R: Record "NXS Many8U";
    begin
        Setup.Clean();
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Insert(true);
        Log.Verify(24);
    end;

    [Test]
    procedure Many5_Insert()
    var
        R: Record "NXS Many5";
    begin
        Setup.Clean();
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Insert(true);
        Log.Verify(15);
    end;

    // Many8's counts (two in each of three dependency apps, two in the app under test), but the three dependency apps do
    // not depend on each other (E instead of C): not the placement of XApp B, D and C in the cell.
    [Test]
    procedure Many8I_Insert()
    var
        R: Record "NXS Many8I";
    begin
        Setup.Clean();
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Insert(true);
        Log.Verify(24);
    end;

    // The layout of the Microsoft-table cells (one each in B, D and C, two in the app under test) on a partner table: no
    // cell measures it there.
    [Test]
    procedure Three5_Insert()
    var
        R: Record "NXS Three5";
    begin
        Setup.Clean();
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Insert(true);
        Log.Verify(15);
    end;

    [Test]
    procedure Six_Insert()
    var
        R: Record "NXS Six";
    begin
        Setup.Clean();
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Insert(true);
        Log.Verify(18);
    end;

    [Test]
    procedure Six_Delete()
    var
        R: Record "NXS Six";
    begin
        Setup.Clean();
        R."Entry No." := 2;
        R.Name := 'CALLER';
        R.Insert(false);
        Clear(R);
        R.Get(2);
        Log.Reset('CALLER');
        R.Delete(true);
        Log.Verify(18);
    end;

    [Test]
    procedure SixDeps_Insert()
    var
        R: Record "NXS SixDeps";
    begin
        Setup.Clean();
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Insert(true);
        Log.Verify(18);
    end;

    [Test]
    procedure Seven_Insert()
    var
        R: Record "NXS Seven";
    begin
        Setup.Clean();
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Insert(true);
        Log.Verify(21);
    end;

    [Test]
    procedure Own_GetOther_Insert()
    var
        R: Record "NXS Own";
    begin
        Setup.Clean();
        Setup.Seed(900, 'SEED');
        Log.SetMode('getother');
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Aux := 'AUX0';
        R.Insert(true);
        Log.SetMode('');
        Log.Verify(6);
    end;

    [Test]
    procedure Own_SetRange_Insert()
    var
        R: Record "NXS Own";
    begin
        Setup.Clean();
        Setup.Seed(900, 'SEED');
        Log.SetMode('setrange');
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Aux := 'AUX0';
        R.Insert(true);
        Log.SetMode('');
        Log.Verify(6);
    end;

    [Test]
    procedure Own_SetFilter_Insert()
    var
        R: Record "NXS Own";
    begin
        Setup.Clean();
        Setup.Seed(900, 'SEED');
        Log.SetMode('setfilter');
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Aux := 'AUX0';
        R.Insert(true);
        Log.SetMode('');
        Log.Verify(6);
    end;

    [Test]
    procedure Own_Find_Delete()
    var
        R: Record "NXS Own";
    begin
        Setup.Clean();
        Setup.Seed(900, 'SEED');
        Setup.Seed(1, 'CALLER');
        Log.SetMode('find');
        R.Get(1);
        Log.Reset('CALLER');
        R.Delete(true);
        Log.SetMode('');
        Log.Verify(6);
    end;

    [Test]
    procedure Own_Modify_Delete()
    var
        R: Record "NXS Own";
    begin
        Setup.Clean();
        Setup.Seed(900, 'SEED');
        Setup.Seed(1, 'CALLER');
        Log.SetMode('modify');
        R.Get(1);
        Log.Reset('CALLER');
        R.Delete(true);
        Log.SetMode('');
        Log.Verify(6);
    end;

    [Test]
    procedure Own_ExtTriggerValidate_Insert()
    var
        R: Record "NXS Own";
    begin
        Setup.Clean();
        Setup.Seed(900, 'SEED');
        Log.SetMode('extvalidate');
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Aux := 'AUX0';
        R.Insert(true);
        Log.SetMode('');
        Log.Verify(6);
    end;

    [Test]
    procedure Loc_Insert_FromOtherTableOnModify()
    var
        P: Record "NXS Parent";
        Loc: Record "NXS Loc";
        Ev: Codeunit "NXS Events";
    begin
        Setup.Clean();
        Log.Reset('CALLER');
        P."Entry No." := 2;
        P.Insert(false);
        P.Modify(true);
        Log.SetMode('');
        Log.Verify(12);
    end;

    [Test]
    procedure Loc_Delete_FromOtherTableOnInsert()
    var
        P: Record "NXS Parent";
        Loc: Record "NXS Loc";
        Ev: Codeunit "NXS Events";
    begin
        Setup.Clean();
        Loc."Entry No." := 3;
        Loc.Name := 'CALLER';
        Loc.Insert(false);
        Log.SetMode('pardel');
        Log.Reset('CALLER');
        P."Entry No." := 1;
        P.Insert(true);
        Log.SetMode('');
        Log.Verify(12);
    end;

    [Test]
    procedure Loc_Insert_FromOtherTableOnInsertInCodeunitRun()
    var
        P: Record "NXS Parent";
        Loc: Record "NXS Loc";
        Ev: Codeunit "NXS Events";
    begin
        Setup.Clean();
        Log.SetMode('parent');
        Log.Reset('CALLER');
        Codeunit.Run(Codeunit::"NXS Poster");
        Log.SetMode('');
        Log.Verify(12);
    end;

    [Test]
    procedure Loc_Insert_FromTableExtensionOnInsert()
    var
        PX: Record "NXS ParentX";
    begin
        Setup.Clean();
        Log.Reset('CALLER');
        PX."Entry No." := 1;
        PX.Insert(true);
        Log.Verify(12);
    end;

    [Test]
    procedure Loc_Insert_FromOwnTableOnInsert()
    var
        P: Record "NXS Parent";
        Loc: Record "NXS Loc";
        Ev: Codeunit "NXS Events";
    begin
        Setup.Clean();
        Log.SetMode('self');
        Log.Reset('CALLER');
        Loc.Init();
        Loc."Entry No." := 1;
        Loc.Validate(Name, 'CALLER');
        Loc.Insert(true);
        Log.SetMode('');
        Log.Verify(12);
    end;

    [Test]
    procedure Loc_Insert_FromSubscriberProcedure()
    var
        P: Record "NXS Parent";
        Loc: Record "NXS Loc";
        Ev: Codeunit "NXS Events";
    begin
        Setup.Clean();
        Log.Reset('CALLER');
        Ev.Raise('subproc');
        Log.SetMode('');
        Log.Verify(12);
    end;

    [Test]
    procedure Loc_Insert_FromBusinessEventSubscriber()
    var
        P: Record "NXS Parent";
        Loc: Record "NXS Loc";
        Ev: Codeunit "NXS Events";
    begin
        Setup.Clean();
        Log.Reset('CALLER');
        Ev.RaiseBiz('ins');
        Log.SetMode('');
        Log.Verify(12);
    end;

    [Test]
    procedure Loc_Insert_FromTableIntegrationEventSubscriber()
    var
        P: Record "NXS Parent";
        Loc: Record "NXS Loc";
        Ev: Codeunit "NXS Events";
    begin
        Setup.Clean();
        Log.SetMode('tableraise');
        Log.Reset('CALLER');
        P."Entry No." := 1;
        P.Insert(true);
        Log.SetMode('');
        Log.Verify(12);
    end;

    [Test]
    procedure Loc_Insert_FromSubscriberOfEventRaisedInTrigger()
    var
        P: Record "NXS Parent";
        Loc: Record "NXS Loc";
        Ev: Codeunit "NXS Events";
    begin
        Setup.Clean();
        Log.SetMode('cuevent');
        Log.Reset('CALLER');
        P."Entry No." := 1;
        P.Insert(true);
        Log.SetMode('');
        Log.Verify(12);
    end;

    [Test]
    procedure Loc_Insert_FromTableEventSubscriber()
    var
        P: Record "NXS Parent";
        Loc: Record "NXS Loc";
        Ev: Codeunit "NXS Events";
    begin
        Setup.Clean();
        Log.SetMode('tableevent');
        Log.Reset('CALLER');
        P."Entry No." := 1;
        P.Insert(false);
        Log.SetMode('');
        Log.Verify(12);
    end;

    [Test]
    procedure Loc_Insert_FromCodeunitRun()
    var
        P: Record "NXS Parent";
        Loc: Record "NXS Loc";
        Ev: Codeunit "NXS Events";
    begin
        Setup.Clean();
        Log.SetMode('ins');
        Log.Reset('CALLER');
        Codeunit.Run(Codeunit::"NXS Poster");
        Log.SetMode('');
        Log.Verify(12);
    end;

    [Test]
    procedure Loc_Delete_FromCodeunitRun()
    var
        P: Record "NXS Parent";
        Loc: Record "NXS Loc";
        Ev: Codeunit "NXS Events";
    begin
        Setup.Clean();
        Loc."Entry No." := 3;
        Loc.Name := 'CALLER';
        Loc.Insert(false);
        Log.SetMode('del');
        Log.Reset('CALLER');
        Codeunit.Run(Codeunit::"NXS Poster");
        Log.SetMode('');
        Log.Verify(12);
    end;

    [Test]
    procedure Loc_Insert_FromCodeunitRunWithTableNo()
    var
        P: Record "NXS Parent";
        Loc: Record "NXS Loc";
        Ev: Codeunit "NXS Events";
    begin
        Setup.Clean();
        Log.Reset('CALLER');
        Codeunit.Run(Codeunit::"NXS Poster TableNo", Loc);
        Log.SetMode('');
        Log.Verify(12);
    end;

    [Test]
    procedure Loc_Insert_FromProcedureOfOnRun()
    var
        P: Record "NXS Parent";
        Loc: Record "NXS Loc";
        Ev: Codeunit "NXS Events";
    begin
        Setup.Clean();
        Log.Reset('CALLER');
        Codeunit.Run(Codeunit::"NXS Poster Nested");
        Log.SetMode('');
        Log.Verify(12);
    end;

    // Review of PR 9995 r1, H2: a row of DeleteAll(true) whose table's own OnDelete runs a record method of the single
    // Delete(true) cells (XRecMsTablesTests.al:851, :1207); no cell measures it per row of a DeleteAll.
    [Test]
    procedure Own_Validate_DeleteAll()
    var
        R: Record "NXS Own";
    begin
        Setup.Clean();
        Setup.Seed(900, 'SEED');
        Setup.Seed(1, 'CALLER');
        Log.SetMode('validate');
        R.SetRange("Entry No.", 1);
        Log.Reset('CALLER');
        R.DeleteAll(true);
        Log.SetMode('');
        Log.Verify(6);
    end;

    [Test]
    procedure Own_GetOther_DeleteAll()
    var
        R: Record "NXS Own";
    begin
        Setup.Clean();
        Setup.Seed(900, 'SEED');
        Setup.Seed(1, 'CALLER');
        Log.SetMode('getother');
        R.SetRange("Entry No.", 1);
        Log.Reset('CALLER');
        R.DeleteAll(true);
        Log.SetMode('');
        Log.Verify(6);
    end;

    // H2: the Delete(true) of the parent's OnDelete (XRecMsTablesTests.al:1395) where a DeleteAll(true) of the parent runs it.
    [Test]
    procedure Loc_Delete_FromOtherTableDeleteAll()
    var
        P: Record "NXS Parent";
        Loc: Record "NXS Loc";
    begin
        Setup.Clean();
        Loc."Entry No." := 3;
        Loc.Name := 'CALLER';
        Loc.Insert(false);
        Log.Reset('CALLER');
        P."Entry No." := 2;
        P.Insert(false);
        P.DeleteAll(true);
        Log.SetMode('');
        Log.Verify(12);
    end;

    // H3: IsTemporary on Rec in a partner table's own OnInsert; the cells read it only in Base Application's subscribers of
    // the Microsoft tables (XRecMsTablesTests.al:109-612).
    [Test]
    procedure Own_IsTemporary_Insert()
    var
        R: Record "NXS Own";
    begin
        Setup.Clean();
        Log.SetMode('istemporary');
        Log.Reset('CALLER');
        R.Init();
        R."Entry No." := 1;
        R.Name := 'CALLER';
        R.Insert(true);
        Log.SetMode('');
        Log.Verify(6);
    end;
}

// Clean and Seed of both test codeunits.
codeunit 54805 "NXS Setup"
{
    var
        Log: Codeunit "NXS Log";

    procedure Clean()
    var
        T0: Record "NXS Loc";
        T1: Record "NXS Many8";
        T2: Record "NXS Many10";
        T3: Record "NXS Many10C";
        T4: Record "NXS Many10T";
        T5: Record "NXS Many9";
        T6: Record "NXS Many11";
        T7: Record "NXS Many8U";
        T8: Record "NXS Many5";
        T9: Record "NXS Six";
        T10: Record "NXS SixDeps";
        T11: Record "NXS Seven";
        T12: Record "NXS Four";
        T13: Record "NXS Own";
        T14: Record "NXS Parent";
        T15: Record "NXS ParentX";
        T16: Record "NXS Many8I";
        T17: Record "NXS Three5";
    begin
        T0.DeleteAll(false);
        T1.DeleteAll(false);
        T2.DeleteAll(false);
        T3.DeleteAll(false);
        T4.DeleteAll(false);
        T5.DeleteAll(false);
        T6.DeleteAll(false);
        T7.DeleteAll(false);
        T8.DeleteAll(false);
        T9.DeleteAll(false);
        T10.DeleteAll(false);
        T11.DeleteAll(false);
        T12.DeleteAll(false);
        T13.DeleteAll(false);
        T14.DeleteAll(false);
        T15.DeleteAll(false);
        T16.DeleteAll(false);
        T17.DeleteAll(false);
        Log.SetMode('');
    end;

    procedure Seed(EntryNo: Integer; NewName: Text[30])
    var
        Row: Record "NXS Own";
    begin
        Row."Entry No." := EntryNo;
        Row.Name := NewName;
        Row.Insert(false);
    end;
}
