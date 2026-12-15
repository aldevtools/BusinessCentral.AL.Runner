// Neighbors of the order of the table-level triggers of table extensions across apps (assumption
// cross-app-table-ext-trigger-order, one rule for every shape) and of the placement of the bulk row record
// (table-ext-same-dependency-app). Apps: T holds the tables; A depends on T, B on A, C on B (a chain); SA and SB depend on T
// only (siblings); MS is an app of publisher Microsoft. The extension ids run against the visit order in every table.
codeunit 51820 "NB BBR Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BBR Log";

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

    // One extension of three does not declare OnModify: main's id order (B 51292 before A 51392).
    [Test]
    procedure OneNotDeclaring_Modify_MainsOrder()
    var
        Line: Record "NB BBR Partial";
    begin
        Line."Line No." := 1;
        Line.Insert(false);
        Log.Reset();
        Line.Qty := 1;
        Line.Modify(true);
        Check('B.OnModify;A.OnModify;');
    end;

    // Two extensions in one app: main's id order.
    [Test]
    procedure TwoInOneApp_Modify_MainsOrder()
    var
        Line: Record "NB BBR Two";
    begin
        Line."Line No." := 1;
        Line.Insert(false);
        Log.Reset();
        Line.Qty := 1;
        Line.Modify(true);
        Check('B.OnModify;A.OnModify;A2.OnModify;');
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

    // The table and an extension in an app of Microsoft's: main's id order (A 51396 before MS 51691).
    [Test]
    procedure MicrosoftTableApp_Modify_MainsOrder()
    var
        Line: Record "NB BBR Ms Own";
    begin
        Line."Line No." := 1;
        Line.Insert(false);
        Log.Reset();
        Line.Qty := 1;
        Line.Modify(true);
        Check('A.OnModify;MS.OnModify;');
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

    // SB declares no OnBeforeValidate: not measured (the app may or may not be a root of the before list), main's visit order
    // runs for both lists, unflagged.
    [Test]
    procedure Validate_BeforeOnlyInOneApp_MainsOrder()
    var
        Line: Record "NB BBR ValPart";
    begin
        Line."Line No." := 1;
        Line.Insert(false);
        Log.Reset();
        Line.Validate(Name, 'x');
        Check('SA.B;SB.A;SA.A;');
    end;

    local procedure Check(Expected: Text)
    begin
        if Log.Taken() <> Expected then
            Error('log %1, expected %2', Log.Taken(), Expected);
    end;
}
