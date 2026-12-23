// Neighbors of the order of the table-level triggers of table extensions across apps (assumption
// cross-app-table-ext-trigger-order, one rule for every shape) and of the placement of the bulk row record
// (table-ext-same-dependency-app). Apps: T holds the tables; A depends on T, B on A, C on B (a chain); SA and SB depend on T
// only (siblings); MS is an app of publisher Microsoft. The extension ids run against the visit order in every table.
codeunit 51820 "NB BBR Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BBR Log";

    // The extra extension in A (corpus PR 2284 has no cell of two in one app and one in the others for these triggers): main's
    // answer stays. A holds a second extension that adds a field only; main ran A, B, C (the declaring apps, one each).
    [Test]
    procedure ChainFieldOnly_Insert()
    var
        Line: Record "NB BBR ChainFld";
    begin
        Line."Line No." := 1;
        Log.Reset();
        Line.Insert(true);
        Check('A.OnInsert;B.OnInsert;C.OnInsert;');
    end;

    [Test]
    procedure ChainFieldOnly_Delete()
    var
        Line: Record "NB BBR ChainFld";
    begin
        Line."Line No." := 2;
        Line.Insert(false);
        Log.Reset();
        Line.Delete(true);
        Check('A.OnDelete;B.OnDelete;C.OnDelete;');
    end;

    // The extra extension in A declares the trigger too: the one list, app by app, by object id inside A, for every trigger.
    [Test]
    procedure ChainSecondDeclaring_Insert()
    var
        Line: Record "NB BBR ChainDecl";
    begin
        Line."Line No." := 3;
        Log.Reset();
        Line.Insert(true);
        Check('A.OnBeforeInsert;A2.OnBeforeInsert;B.OnBeforeInsert;C.OnBeforeInsert;A.OnInsert;A2.OnInsert;B.OnInsert;C.OnInsert;');
    end;

    // Several per app with a partial declaration (the extra extension in A does not declare OnModify): it is skipped, the list stays.
    [Test]
    procedure ChainSecondNotDeclaring_Modify()
    var
        Line: Record "NB BBR ChainPart";
    begin
        Line."Line No." := 4;
        Line.Insert(false);
        Log.Reset();
        Line.Qty := 1;
        Line.Modify(true);
        Check('A.OnModify;B.OnModify;C.OnModify;');
    end;

    // A chain of three apps beside the table's app, no extension in the table's own app: A, B, C (corpus PR 2262 Cell_M2).
    [Test]
    procedure Chain_Insert()
    var
        Line: Record "NB BBR Chain";
    begin
        Log.Reset();
        Line."Line No." := 1;
        Line.Insert(true);
        Check('A.OnInsert;B.OnInsert;C.OnInsert;');
    end;

    [Test]
    procedure Chain_Modify()
    var
        Line: Record "NB BBR Chain";
    begin
        Line."Line No." := 2;
        Line.Insert(false);
        Log.Reset();
        Line.Qty := 1;
        Line.Modify(true);
        Check('A.OnModify;B.OnModify;C.OnModify;');
    end;

    [Test]
    procedure Chain_Delete()
    var
        Line: Record "NB BBR Chain";
    begin
        Line."Line No." := 3;
        Line.Insert(false);
        Log.Reset();
        Line.Delete(true);
        Check('A.OnDelete;B.OnDelete;C.OnDelete;');
    end;

    [Test]
    procedure Chain_Rename()
    var
        Line: Record "NB BBR Chain";
    begin
        Line."Line No." := 4;
        Line.Insert(false);
        Log.Reset();
        Line.Rename(5);
        Check('A.OnBeforeRename;B.OnBeforeRename;C.OnBeforeRename;A.OnRename;B.OnRename;C.OnRename;A.OnAfterRename;B.OnAfterRename;C.OnAfterRename;');
    end;

    // Two apps that do not depend on each other: ascending app id, SA before SB, against the object ids (Cell_M3).
    [Test]
    procedure Siblings_Modify()
    var
        Line: Record "NB BBR Sib";
    begin
        Line."Line No." := 1;
        Line.Insert(false);
        Log.Reset();
        Line.Qty := 1;
        Line.Modify(true);
        Check('SA.OnModify;SB.OnModify;');
    end;

    // The same pair with an app of no extension, lower id than SA, depending on SB alone (Z): SA before SB still (matrix of corpus
    // PR 2262 layouts g2 to g5, o4: an app with no extension starts no walk). The bodies assign Name and Qty: the stored row is
    // what the order decides.
    [Test]
    procedure Siblings_SameField_Modify()
    var
        Line: Record "NB BBR SibSet";
    begin
        Line."Line No." := 1;
        Line.Name := 'b';
        Line.Insert(false);
        Line.Qty := 5;
        Line.Modify(true);
        Line.Get(1);
        if (Line.Name <> 'b>SA>SB') or (Line.Qty <> 2) then
            Error('stored %1 %2', Line.Name, Line.Qty);
    end;

    // The first trigger in the order stops the sequence: SA errors, SB never runs.
    [Test]
    procedure Siblings_StopSequence_Modify()
    var
        Line: Record "NB BBR SibErr";
    begin
        Line."Line No." := 1;
        Line.Insert(false);
        Log.Reset();
        Line.Qty := 5;
        asserterror Line.Modify(true);
        Check('SA;');
        if GetLastErrorText() <> 'SA stop' then
            Error('error %1', GetLastErrorText());
    end;

    // An extension in the table's own app and two more: the table's app first (corpus PR 1812 SameABM).
    [Test]
    procedure OwnApp_Modify()
    var
        Line: Record "NB BBR Own";
    begin
        Line."Line No." := 1;
        Line.Insert(false);
        Log.Reset();
        Line.Qty := 1;
        Line.Modify(true);
        Check('T.OnModify;A.OnModify;B.OnModify;');
    end;

    // One extension of three does not declare OnModify: it is skipped, the others run in the list (A before B; corpus PR 2284 K4).
    [Test]
    procedure OneNotDeclaring_Modify()
    var
        Line: Record "NB BBR Partial";
    begin
        Line."Line No." := 1;
        Line.Insert(false);
        Log.Reset();
        Line.Qty := 1;
        Line.Modify(true);
        Check('A.OnModify;B.OnModify;');
    end;

    // Two extensions in A and one in B, OnModify: the one list (the number of extensions in an app is no shape).
    [Test]
    procedure TwoInOneApp_Modify()
    var
        Line: Record "NB BBR Two";
    begin
        Line."Line No." := 1;
        Line.Insert(false);
        Log.Reset();
        Line.Qty := 1;
        Line.Modify(true);
        Check('A.OnModify;A2.OnModify;B.OnModify;');
    end;

    // The order does not read the caller: the install code of this app (Modify after Insert), and the same Modify in this test.
    [Test]
    procedure Install_Modify()
    var
        Saved: Record "NB BBR Saved";
        Line: Record "NB BBR Chain";
    begin
        Saved.Get(1);
        if Saved.Name <> 'A.OnModify;B.OnModify;C.OnModify;' then
            Error('install log %1', Saved.Name);
        Line.Get(77);
        Log.Reset();
        Line.Qty := 2;
        Line.Modify(true);
        Check('A.OnModify;B.OnModify;C.OnModify;');
    end;

    // ... and an OnRun of a codeunit.
    [Test]
    procedure OnRun_Modify()
    begin
        Log.Reset();
        Codeunit.Run(Codeunit::"NB BBR Runner");
        Check('A.OnModify;B.OnModify;C.OnModify;');
    end;

    // The row record of a ModifyAll with a subscriber, from a test of an app that depends on the table's app (corpus PR 1812
    // XRecSameDepSubTests.al Sub*_ModifyAll_*): the primary key is the row's current key.
    [Test]
    procedure ModifyAll_TestDependsOnTableApp_RowKey()
    var
        Line: Record "NB BBR Dwn";
    begin
        Line."Line No." := 1;
        Line.Name := 'a';
        Line.Insert(false);
        Line.SetCurrentKey(Name);
        Line.SetRange("Line No.", 1, 2);
        Log.Reset();
        Line.ModifyAll(Qty, 5, false);
        Check('SA.BM rk=Line No. xk=Line No.;');
    end;

    // The test stands in the table's own app: main's row record (the caller's key).
    [Test]
    procedure ModifyAll_TestInTableApp_MainsRow()
    var
        Line: Record "NB BBR Mine";
    begin
        Line."Line No." := 1;
        Line.Name := 'a';
        Line.Insert(false);
        Line.SetCurrentKey(Name);
        Line.SetRange("Line No.", 1, 2);
        Log.Reset();
        Line.ModifyAll(Qty, 5, false);
        Check('SM.BM rk=Name xk=Name;');
    end;

    // The table and an extension in an app of Microsoft's: the publisher moves nothing, A depends on MS, so MS first (corpus PR 2284 K6).
    [Test]
    procedure MicrosoftTableApp_Modify()
    var
        Line: Record "NB BBR Ms Own";
    begin
        Line."Line No." := 1;
        Line.Insert(false);
        Log.Reset();
        Line.Qty := 1;
        Line.Modify(true);
        Check('MS.OnModify;A.OnModify;');
    end;

    // Validate of a field every extension declares OnBeforeValidate and OnAfterValidate for, one per app: the list of the cells
    // (SA before SB in both lists; Z, of lower id, depends on SB alone and does not move it).
    [Test]
    procedure Validate_Measured_ListOrder()
    var
        Line: Record "NB BBR ValSet";
    begin
        Line."Line No." := 1;
        Line.Insert(false);
        Log.Reset();
        Line.Validate(Name, 'x');
        Check('SA.B;SB.B;SA.A;SB.A;');
    end;

    // SB declares no OnBeforeValidate: it is skipped in the before list, SA then SB in the after list (corpus PR 2284 K8).
    [Test]
    procedure Validate_BeforeOnlyInOneApp()
    var
        Line: Record "NB BBR ValPart";
    begin
        Line."Line No." := 1;
        Line.Insert(false);
        Log.Reset();
        Line.Validate(Name, 'x');
        Check('SA.B;SA.A;SB.A;');
    end;

    // Z extends nothing and depends on SB: it moves nothing, SA (lower app id) before SB (corpus PR 2284 ExtensionTriggers_FiveApps_DependenciesFirst). Main walked from every app and reached SB through Z.
    [Test]
    procedure ZNothing_Insert()
    var
        Line: Record "NB BBR ZIns0";
    begin
        Line."Line No." := 1;
        Log.Reset();
        Line.Insert(true);
        Check('SA.OnInsert;SB.OnInsert;');
    end;

    // The same for the delete triggers: the walk from every app is not the pinned cells' layout.
    [Test]
    procedure ZNothing_Delete()
    var
        Line: Record "NB BBR ZIns0";
    begin
        Line."Line No." := 2;
        Line.Insert(false);
        Log.Reset();
        Line.Delete(true);
        Check('SA.OnDelete;SB.OnDelete;');
    end;

    // Z extends the table with OnModify only and depends on SB: a root (corpus PR 2284 K4), SB before Z before SA; OnInsert runs SB, SA.
    [Test]
    procedure ZModifyOnly_Insert()
    var
        Line: Record "NB BBR ZIns1";
    begin
        Line."Line No." := 2;
        Log.Reset();
        Line.Insert(true);
        Check('SB.OnInsert;SA.OnInsert;');
    end;

    // Z declares OnInsert too: in the list between SB and SA (corpus PR 2284 K3).
    [Test]
    procedure ZDeclaresInsert_Insert()
    var
        Line: Record "NB BBR ZIns2";
    begin
        Line."Line No." := 1;
        Log.Reset();
        Line.Insert(true);
        Check('SB.OnInsert;Z.OnInsert;SA.OnInsert;');
    end;

    // SA two extensions (ids 51598, 51570) and SB one (51498), OnModify: the one list, SA before SB by app id, by object id inside SA.
    [Test]
    procedure Mixed_OneAndTwoInOneApp_Modify()
    var
        Line: Record "NB BBR MixMod";
    begin
        Line."Line No." := 1;
        Line.Insert(false);
        Log.Reset();
        Line.Qty := 1;
        Line.Modify(true);
        Check('SA2.OnModify;SA1.OnModify;SB.OnModify;');
    end;

    // The same shape for OnBeforeInsert, measured for any number per app (corpus PRs 1829 and 1928): the apps in the list.
    [Test]
    procedure Mixed_OneAndTwoInOneApp_BeforeInsert()
    var
        Line: Record "NB BBR MixBef";
    begin
        Line."Line No." := 1;
        Log.Reset();
        Line.Insert(true);
        Check('SA1.OnBeforeInsert;SA2.OnBeforeInsert;SB.OnBeforeInsert;');
    end;

    // Three extensions in SA and one in SB (the shape the local measurement covers, BC 27.5, 28.5, 29.0, SB's id between SA's):
    // the one list, SA by object id, then SB, on OnModify, the three rename triggers and the Validate triggers.
    [Test]
    procedure ThreeInOneApp_Modify()
    var
        Line: Record "NB BBR Three";
    begin
        Line."Line No." := 1;
        Line.Insert(false);
        Log.Reset();
        Line.Qty := 1;
        Line.Modify(true);
        Check('SA1.OnModify;SA2.OnModify;SA3.OnModify;SB.OnModify;');
    end;

    [Test]
    procedure ThreeInOneApp_Rename()
    var
        Line: Record "NB BBR Three";
    begin
        Line."Line No." := 2;
        Line.Insert(false);
        Log.Reset();
        Line.Rename(3);
        Check('SA1.OnBeforeRename;SA2.OnBeforeRename;SA3.OnBeforeRename;SB.OnBeforeRename;SA1.OnRename;SA2.OnRename;SA3.OnRename;SB.OnRename;SA1.OnAfterRename;SA2.OnAfterRename;SA3.OnAfterRename;SB.OnAfterRename;');
    end;

    [Test]
    procedure ThreeInOneApp_Validate()
    var
        Line: Record "NB BBR Three";
    begin
        Line."Line No." := 4;
        Line.Insert(false);
        Log.Reset();
        Line.Validate(Name, 'x');
        Check('SA1.B;SA2.B;SA3.B;SB.B;SA1.A;SA2.A;SA3.A;SB.A;');
    end;

    // Validate of a field of a table, four extensions in one app: served by the one list (the count is no shape; corpus PR 2284 measures one to three).
    [Test]
    procedure FourInOneApp_Validate()
    var
        Line: Record "NB BBR Four";
    begin
        Line."Line No." := 1;
        Line.Insert(false);
        Log.Reset();
        Line.Validate(Name, 'x');
        Check('F1.B;F2.B;F3.B;F4.B;F1.A;F2.A;F3.A;F4.A;');
    end;

    // Three extensions in one app, names against object ids: the object id (probe K0, corpus PR 2284 TxNameTests.al).
    [Test]
    procedure ThreeInOneApp_NamesAgainstIds_Validate()
    var
        Line: Record "NB BBR ThreeRev";
    begin
        Line."Line No." := 1;
        Line.Insert(false);
        Log.Reset();
        Line.Validate(Name, 'x');
        Check('R3.B;R2.B;R1.B;R3.A;R2.A;R1.A;');
    end;

    // Three extensions in the table's own app next to one in SB: the table's app first, by object id (probe K7).
    [Test]
    procedure ThreeInTableApp_OneInOther_Validate()
    var
        Line: Record "NB BBR ThreeOwn";
    begin
        Line."Line No." := 1;
        Line.Insert(false);
        Log.Reset();
        Line.Validate(Name, 'x');
        Check('O1.B;O2.B;O3.B;SB.B;O1.A;O2.A;O3.A;SB.A;');
    end;

    // Four extensions in the table's own app, names against object ids, no other app (probe K9).
    [Test]
    procedure FourInTableApp_NamesAgainstIds()
    var
        Line: Record "NB BBR FourOwn";
    begin
        Line."Line No." := 1;
        Line.Insert(false);
        Log.Reset();
        Line.Validate(Name, 'x');
        Check('Td.B;Tc.B;Tb.B;Ta.B;Td.A;Tc.A;Tb.A;Ta.A;');
        Log.Reset();
        Line.Modify(true);
        Check('Td.M;Tc.M;Tb.M;Ta.M;');
    end;

    // Three in SA with names against object ids and one in SB, OnModify through the table-level list (probe K4).
    [Test]
    procedure NamesAgainstIds_OtherApp()
    var
        Line: Record "NB BBR RevMix";
    begin
        Line."Line No." := 1;
        Line.Insert(false);
        Log.Reset();
        Line.Validate(Name, 'x');
        Check('Sc.B;Sb.B;Sa.B;Z.B;Sc.A;Sb.A;Sa.A;Z.A;');
        Log.Reset();
        Line.Modify(true);
        Check('Sc.M;Sb.M;Sa.M;Z.M;');
    end;

    local procedure Check(Expected: Text)
    begin
        if Log.Taken() <> Expected then
            Error('log %1, expected %2', Log.Taken(), Expected);
    end;
}
