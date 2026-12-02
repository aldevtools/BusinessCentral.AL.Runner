codeunit 50140 "NB BHT N08"
{
    // N08_TwoInsertsBetween_Refused: in a codeunit of its own, so a refusal of another row does not stop it (review of PR 9888, round 1).
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure Observe(Cell: Text)
    begin
        Error('%1 /// callee: %2 /// own: %3 /// xrec copy: %4 /// caller after: %5', Cell, Log.Take('callee'), Log.Take('own'), Log.Take('xrec copy'), Log.Take('caller'));
    end;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    local procedure DrillDownWithWrite(Cell: Text; Mode: Text; Kind: Integer)
    var
        Seed: Codeunit "NB BHT Seed";
        M: Record "NB BHT Map";
        Attrs: TestPage "NB BHT Attrs";
        Values: TestPage "NB BHT Values";
    begin
        Setup(Mode, false);
        M."Attribute ID" := 7;
        M."Value ID" := 7;
        M.Insert();
        Attrs.OpenEdit();
        Attrs.GotoKey(1);
        Values.Trap();
        Attrs.Values.DrillDown();
        Values.New();
        Seed.WriteGap(Kind);
        Values.Value.SetValue('pagenew');
        Values.Close();
        Attrs.Close();
        Observe(Cell);
    end;

    [Test]
    [Scope('OnPrem')]
    procedure N08_TwoInsertsBetween_Refused()
    begin
        DrillDownWithWrite('N08_TwoInsertsBetween_Refused', 'full', 3);
    end;
}

codeunit 50141 "NB BHT N09"
{
    // N09_InsertThenModifyBetween_Refused: in a codeunit of its own, so a refusal of another row does not stop it (review of PR 9888, round 1).
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure Observe(Cell: Text)
    begin
        Error('%1 /// callee: %2 /// own: %3 /// xrec copy: %4 /// caller after: %5', Cell, Log.Take('callee'), Log.Take('own'), Log.Take('xrec copy'), Log.Take('caller'));
    end;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    local procedure DrillDownWithWrite(Cell: Text; Mode: Text; Kind: Integer)
    var
        Seed: Codeunit "NB BHT Seed";
        M: Record "NB BHT Map";
        Attrs: TestPage "NB BHT Attrs";
        Values: TestPage "NB BHT Values";
    begin
        Setup(Mode, false);
        M."Attribute ID" := 7;
        M."Value ID" := 7;
        M.Insert();
        Attrs.OpenEdit();
        Attrs.GotoKey(1);
        Values.Trap();
        Attrs.Values.DrillDown();
        Values.New();
        Seed.WriteGap(Kind);
        Values.Value.SetValue('pagenew');
        Values.Close();
        Attrs.Close();
        Observe(Cell);
    end;

    [Test]
    [Scope('OnPrem')]
    procedure N09_InsertThenModifyBetween_Refused()
    begin
        DrillDownWithWrite('N09_InsertThenModifyBetween_Refused', 'full', 4);
    end;
}

codeunit 50142 "NB BHT N10"
{
    // N10_ModifySameTableBetween_Refused: in a codeunit of its own, so a refusal of another row does not stop it (review of PR 9888, round 1).
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure Observe(Cell: Text)
    begin
        Error('%1 /// callee: %2 /// own: %3 /// xrec copy: %4 /// caller after: %5', Cell, Log.Take('callee'), Log.Take('own'), Log.Take('xrec copy'), Log.Take('caller'));
    end;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    local procedure DrillDownWithWrite(Cell: Text; Mode: Text; Kind: Integer)
    var
        Seed: Codeunit "NB BHT Seed";
        M: Record "NB BHT Map";
        Attrs: TestPage "NB BHT Attrs";
        Values: TestPage "NB BHT Values";
    begin
        Setup(Mode, false);
        M."Attribute ID" := 7;
        M."Value ID" := 7;
        M.Insert();
        Attrs.OpenEdit();
        Attrs.GotoKey(1);
        Values.Trap();
        Attrs.Values.DrillDown();
        Values.New();
        Seed.WriteGap(Kind);
        Values.Value.SetValue('pagenew');
        Values.Close();
        Attrs.Close();
        Observe(Cell);
    end;

    [Test]
    [Scope('OnPrem')]
    procedure N10_ModifySameTableBetween_Refused()
    begin
        DrillDownWithWrite('N10_ModifySameTableBetween_Refused', 'full', 5);
    end;
}

codeunit 50143 "NB BHT N11"
{
    // N11_DeleteBetween_Refused: in a codeunit of its own, so a refusal of another row does not stop it (review of PR 9888, round 1).
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure Observe(Cell: Text)
    begin
        Error('%1 /// callee: %2 /// own: %3 /// xrec copy: %4 /// caller after: %5', Cell, Log.Take('callee'), Log.Take('own'), Log.Take('xrec copy'), Log.Take('caller'));
    end;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    local procedure DrillDownWithWrite(Cell: Text; Mode: Text; Kind: Integer)
    var
        Seed: Codeunit "NB BHT Seed";
        M: Record "NB BHT Map";
        Attrs: TestPage "NB BHT Attrs";
        Values: TestPage "NB BHT Values";
    begin
        Setup(Mode, false);
        M."Attribute ID" := 7;
        M."Value ID" := 7;
        M.Insert();
        Attrs.OpenEdit();
        Attrs.GotoKey(1);
        Values.Trap();
        Attrs.Values.DrillDown();
        Values.New();
        Seed.WriteGap(Kind);
        Values.Value.SetValue('pagenew');
        Values.Close();
        Attrs.Close();
        Observe(Cell);
    end;

    [Test]
    [Scope('OnPrem')]
    procedure N11_DeleteBetween_Refused()
    begin
        DrillDownWithWrite('N11_DeleteBetween_Refused', 'full', 6);
    end;
}

codeunit 50144 "NB BHT N12"
{
    // N12_ModifyAllBetween_Refused: in a codeunit of its own, so a refusal of another row does not stop it (review of PR 9888, round 1).
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure Observe(Cell: Text)
    begin
        Error('%1 /// callee: %2 /// own: %3 /// xrec copy: %4 /// caller after: %5', Cell, Log.Take('callee'), Log.Take('own'), Log.Take('xrec copy'), Log.Take('caller'));
    end;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    local procedure DrillDownWithWrite(Cell: Text; Mode: Text; Kind: Integer)
    var
        Seed: Codeunit "NB BHT Seed";
        M: Record "NB BHT Map";
        Attrs: TestPage "NB BHT Attrs";
        Values: TestPage "NB BHT Values";
    begin
        Setup(Mode, false);
        M."Attribute ID" := 7;
        M."Value ID" := 7;
        M.Insert();
        Attrs.OpenEdit();
        Attrs.GotoKey(1);
        Values.Trap();
        Attrs.Values.DrillDown();
        Values.New();
        Seed.WriteGap(Kind);
        Values.Value.SetValue('pagenew');
        Values.Close();
        Attrs.Close();
        Observe(Cell);
    end;

    [Test]
    [Scope('OnPrem')]
    procedure N12_ModifyAllBetween_Refused()
    begin
        DrillDownWithWrite('N12_ModifyAllBetween_Refused', 'full', 7);
    end;
}

codeunit 50145 "NB BHT N13"
{
    // N13_ModifyRowOfTheViewBetween_Refused: in a codeunit of its own, so a refusal of another row does not stop it (review of PR 9888, round 1).
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure Observe(Cell: Text)
    begin
        Error('%1 /// callee: %2 /// own: %3 /// xrec copy: %4 /// caller after: %5', Cell, Log.Take('callee'), Log.Take('own'), Log.Take('xrec copy'), Log.Take('caller'));
    end;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    local procedure DrillDownWithWrite(Cell: Text; Mode: Text; Kind: Integer)
    var
        Seed: Codeunit "NB BHT Seed";
        M: Record "NB BHT Map";
        Attrs: TestPage "NB BHT Attrs";
        Values: TestPage "NB BHT Values";
    begin
        Setup(Mode, false);
        M."Attribute ID" := 7;
        M."Value ID" := 7;
        M.Insert();
        Attrs.OpenEdit();
        Attrs.GotoKey(1);
        Values.Trap();
        Attrs.Values.DrillDown();
        Values.New();
        Seed.WriteGap(Kind);
        Values.Value.SetValue('pagenew');
        Values.Close();
        Attrs.Close();
        Observe(Cell);
    end;

    [Test]
    [Scope('OnPrem')]
    procedure N13_ModifyRowOfTheViewBetween_Refused()
    begin
        DrillDownWithWrite('N13_ModifyRowOfTheViewBetween_Refused', 'full', 8);
    end;
}

codeunit 50146 "NB BHT N02"
{
    // N02_OtherTestAttribute_Refused: in a codeunit of its own, so a refusal of another row does not stop it (review of PR 9888, round 1).
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure Translation(A: Record "NB BHT Attr"; V: Record "NB BHT Value") Name: Text[250]
    var
        M: Record "NB BHT Map";
    begin
        M.Init();
        M."Attribute ID" := A.ID;
        M."Value ID" := V.ID + 100;
        M.Insert();
        Name := 'translated';
    end;

    local procedure Observe(Cell: Text)
    begin
        Error('%1 /// callee: %2 /// own: %3 /// xrec copy: %4 /// caller after: %5', Cell, Log.Take('callee'), Log.Take('own'), Log.Take('xrec copy'), Log.Take('caller'));
    end;

    [ConfirmHandler]
    procedure ConfirmHandler(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := Answer;
    end;

    local procedure RenameReal(Cell: Text; NewName: Text[250])
    var
        A: Record "NB BHT Attr";
        V: Record "NB BHT Value";
    begin
        A.FindFirst();
        V.SetRange("Attribute ID", A.ID);
        V.FindFirst();
        Translation(A, V);
        V.Validate(Value, NewName);
        V.Modify();
        Log.Put('caller', Log.Describe(V));
        Observe(Cell);
    end;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler')]
    [Scope('OnPrem')]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure N02_OtherTestAttribute_Refused()
    begin
        Setup('full', false);
        RenameReal('N02_OtherTestAttribute_Refused', 'new');
    end;
}

codeunit 50147 "NB BHT N03"
{
    // N03_TryFunctionCallee_Refused: in a codeunit of its own, so a refusal of another row does not stop it (review of PR 9888, round 1).
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure Translation(A: Record "NB BHT Attr"; V: Record "NB BHT Value") Name: Text[250]
    var
        M: Record "NB BHT Map";
    begin
        M.Init();
        M."Attribute ID" := A.ID;
        M."Value ID" := V.ID + 100;
        M.Insert();
        Name := 'translated';
    end;

    local procedure Observe(Cell: Text)
    begin
        Error('%1 /// callee: %2 /// own: %3 /// xrec copy: %4 /// caller after: %5', Cell, Log.Take('callee'), Log.Take('own'), Log.Take('xrec copy'), Log.Take('caller'));
    end;

    local procedure RenameReal(Cell: Text; NewName: Text[250])
    var
        A: Record "NB BHT Attr";
        V: Record "NB BHT Value";
    begin
        A.FindFirst();
        V.SetRange("Attribute ID", A.ID);
        V.FindFirst();
        Translation(A, V);
        V.Validate(Value, NewName);
        V.Modify();
        Log.Put('caller', Log.Describe(V));
        Observe(Cell);
    end;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    [Test]
    procedure N03_TryFunctionCallee_Refused()
    begin
        Setup('tryfn', false);
        RenameReal('N03_TryFunctionCallee_Refused', 'new');
    end;
}

codeunit 50148 "NB BHT N04"
{
    // N04_TestFieldFromTestCodeunit_Refused: in a codeunit of its own, so a refusal of another row does not stop it (review of PR 9888, round 1).
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure Observe(Cell: Text)
    begin
        Error('%1 /// callee: %2 /// own: %3 /// xrec copy: %4 /// caller after: %5', Cell, Log.Take('callee'), Log.Take('own'), Log.Take('xrec copy'), Log.Take('caller'));
    end;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    [Test]
    procedure N04_TestFieldFromTestCodeunit_Refused()
    var
        A: Record "NB BHT Attr";
        V: Record "NB BHT Value";
    begin
        Setup('plain', false);
        A.FindFirst();
        V.SetRange("Attribute ID", A.ID);
        V.FindFirst();
        V.TestField(Value);
        V.Validate(Value, 'new');
        V.Modify();
        Observe('N04_TestFieldFromTestCodeunit_Refused');
    end;
}

codeunit 50149 "NB BHT N05"
{
    // N05_PageFilterGroup3_Refused: in a codeunit of its own, so a refusal of another row does not stop it (review of PR 9888, round 1).
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure Observe(Cell: Text)
    begin
        Error('%1 /// callee: %2 /// own: %3 /// xrec copy: %4 /// caller after: %5', Cell, Log.Take('callee'), Log.Take('own'), Log.Take('xrec copy'), Log.Take('caller'));
    end;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    [Test]
    procedure N05_PageFilterGroup3_Refused()
    var
        A: Record "NB BHT Attr";
        Values: TestPage "NB BHT Values G3";
    begin
        Setup('plain', false);
        A.FindFirst();
        Values.Trap();
        A.OpenValuesGroup3();
        Values.New();
        Values.Value.SetValue('pagenew');
        Values.Close();
        Observe('N05_PageFilterGroup3_Refused');
    end;
}

codeunit 50150 "NB BHT N14"
{
    // N14_InsertIntoTheViewBetween_Refused: in a codeunit of its own, so a refusal of another row does not stop it (review of PR 9888, round 1).
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure Observe(Cell: Text)
    begin
        Error('%1 /// callee: %2 /// own: %3 /// xrec copy: %4 /// caller after: %5', Cell, Log.Take('callee'), Log.Take('own'), Log.Take('xrec copy'), Log.Take('caller'));
    end;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    local procedure DrillDownWithWrite(Cell: Text; Mode: Text; Kind: Integer)
    var
        Seed: Codeunit "NB BHT Seed";
        M: Record "NB BHT Map";
        Attrs: TestPage "NB BHT Attrs";
        Values: TestPage "NB BHT Values";
    begin
        Setup(Mode, false);
        M."Attribute ID" := 7;
        M."Value ID" := 7;
        M.Insert();
        Attrs.OpenEdit();
        Attrs.GotoKey(1);
        Values.Trap();
        Attrs.Values.DrillDown();
        Values.New();
        Seed.WriteGap(Kind);
        Values.Value.SetValue('pagenew');
        Values.Close();
        Attrs.Close();
        Observe(Cell);
    end;

    // Review of PR 9888, round 1: an Insert into the page's own view (HIGH 4).
    [Test]
    [Scope('OnPrem')]
    procedure N14_InsertIntoTheViewBetween_Refused()
    begin
        DrillDownWithWrite('N14_InsertIntoTheViewBetween_Refused', 'full', 9);
    end;
}

codeunit 50151 "NB BHT N15"
{
    // N15_InsertTrueWithTriggerBetween_Refused: in a codeunit of its own, so a refusal of another row does not stop it (review of PR 9888, round 1).
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure Observe(Cell: Text)
    begin
        Error('%1 /// callee: %2 /// own: %3 /// xrec copy: %4 /// caller after: %5', Cell, Log.Take('callee'), Log.Take('own'), Log.Take('xrec copy'), Log.Take('caller'));
    end;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    local procedure DrillDownWithWrite(Cell: Text; Mode: Text; Kind: Integer)
    var
        Seed: Codeunit "NB BHT Seed";
        M: Record "NB BHT Map";
        Attrs: TestPage "NB BHT Attrs";
        Values: TestPage "NB BHT Values";
    begin
        Setup(Mode, false);
        M."Attribute ID" := 7;
        M."Value ID" := 7;
        M.Insert();
        Attrs.OpenEdit();
        Attrs.GotoKey(1);
        Values.Trap();
        Attrs.Values.DrillDown();
        Values.New();
        Seed.WriteGap(Kind);
        Values.Value.SetValue('pagenew');
        Values.Close();
        Attrs.Close();
        Observe(Cell);
    end;

    // An Insert(true) into a table whose OnInsert has code (HIGH 4).
    [Test]
    [Scope('OnPrem')]
    procedure N15_InsertTrueWithTriggerBetween_Refused()
    begin
        DrillDownWithWrite('N15_InsertTrueWithTriggerBetween_Refused', 'full', 10);
    end;
}

codeunit 50152 "NB BHT N16"
{
    // N16_XRecFromOnInsert_Refused: in a codeunit of its own, so a refusal of another row does not stop it (review of PR 9888, round 1).
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure Observe(Cell: Text)
    begin
        Error('%1 /// callee: %2 /// own: %3 /// xrec copy: %4 /// caller after: %5', Cell, Log.Take('callee'), Log.Take('own'), Log.Take('xrec copy'), Log.Take('caller'));
    end;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    // xRec handed on from OnInsert, OnModify and a global procedure (HIGH 1): the cells hand it on from OnValidate only.
    [Test]
    procedure N16_XRecFromOnInsert_Refused()
    var
        X: Record "NB BHT Value X";
    begin
        Setup('plain', false);
        X."Attribute ID" := 1;
        X.ID := 1;
        X.Value := 'alpha';
        X.Insert(true);
        Observe('N16_XRecFromOnInsert_Refused');
    end;
}

codeunit 50153 "NB BHT N17"
{
    // N17_XRecFromOnModify_Refused: in a codeunit of its own, so a refusal of another row does not stop it (review of PR 9888, round 1).
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure Observe(Cell: Text)
    begin
        Error('%1 /// callee: %2 /// own: %3 /// xrec copy: %4 /// caller after: %5', Cell, Log.Take('callee'), Log.Take('own'), Log.Take('xrec copy'), Log.Take('caller'));
    end;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    [Test]
    procedure N17_XRecFromOnModify_Refused()
    var
        X: Record "NB BHT Value X";
    begin
        Setup('plain', false);
        X."Attribute ID" := 1;
        X.ID := 1;
        X.Value := 'alpha';
        X.Insert(false);
        X.SetRange("Attribute ID", 1);
        X.FindFirst();
        X.Value := 'beta';
        X.Modify(true);
        Observe('N17_XRecFromOnModify_Refused');
    end;
}

codeunit 50154 "NB BHT N18"
{
    // N18_XRecFromGlobalProcedure_Refused: in a codeunit of its own, so a refusal of another row does not stop it (review of PR 9888, round 1).
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure Observe(Cell: Text)
    begin
        Error('%1 /// callee: %2 /// own: %3 /// xrec copy: %4 /// caller after: %5', Cell, Log.Take('callee'), Log.Take('own'), Log.Take('xrec copy'), Log.Take('caller'));
    end;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    [Test]
    procedure N18_XRecFromGlobalProcedure_Refused()
    var
        X: Record "NB BHT Value X";
    begin
        Setup('plain', false);
        X."Attribute ID" := 1;
        X.ID := 1;
        X.Value := 'alpha';
        X.Insert(false);
        X.SetRange("Attribute ID", 1);
        X.FindFirst();
        X.CallOwnXRec();
        Observe('N18_XRecFromGlobalProcedure_Refused');
    end;
}

codeunit 50155 "NB BHT N19"
{
    // N19_TestFieldOtherFieldInOnValidate_Refused: in a codeunit of its own, so a refusal of another row does not stop it (review of PR 9888, round 1).
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure Observe(Cell: Text)
    begin
        Error('%1 /// callee: %2 /// own: %3 /// xrec copy: %4 /// caller after: %5', Cell, Log.Take('callee'), Log.Take('own'), Log.Take('xrec copy'), Log.Take('caller'));
    end;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    // TestField of another field than the one validated (HIGH 2).
    [Test]
    procedure N19_TestFieldOtherFieldInOnValidate_Refused()
    var
        A: Record "NB BHT Attr";
        V: Record "NB BHT Value";
    begin
        Setup('testfield-other', false);
        A.FindFirst();
        V.SetRange("Attribute ID", A.ID);
        V.FindFirst();
        V.Validate(Value, 'new');
        V.Modify();
        Log.Put('caller', Log.Describe(V));
        Observe('N19_TestFieldOtherFieldInOnValidate_Refused');
    end;
}

codeunit 50156 "NB BHT N20"
{
    // N20_OnOpenPageExtraFilter_Refused: in a codeunit of its own, so a refusal of another row does not stop it (review of PR 9888, round 1).
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure Observe(Cell: Text)
    begin
        Error('%1 /// callee: %2 /// own: %3 /// xrec copy: %4 /// caller after: %5', Cell, Log.Take('callee'), Log.Take('own'), Log.Take('xrec copy'), Log.Take('caller'));
    end;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    // The list page's OnOpenPage with one more filter in group 2 (HIGH 5), and the same flow on the cells' page.
    [Test]
    procedure N20_OnOpenPageExtraFilter_Refused()
    var
        A: Record "NB BHT Attr";
        Values: TestPage "NB BHT Values Wider";
    begin
        Setup('plain', false);
        A.FindFirst();
        Values.Trap();
        A.OpenValuesWider();
        Values.New();
        Values.Value.SetValue('pagenew');
        Values.Close();
        Observe('N20_OnOpenPageExtraFilter_Refused');
    end;
}

codeunit 50170 "NB BHT N06"
{
    // N06_TwoSubscribers_Refused: in a codeunit of its own, so a refusal of another row does not stop it (review of PR 9888, round 1).
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure RunSenderOf(Cell: Text; Which: Integer)
    var
        V: Record "NB BHT Value";
        Rep2: Report "NB BHT Sender2";
        Rep3: Report "NB BHT Sender3";
        Rep4: Report "NB BHT Sender LF";
        Rep5: Report "NB BHT Sender Tmp";
    begin
        Commit();
        V.SetRange("Attribute ID", 1);
        V.SetFilter(ID, '>0');
        case Which of
            2:
                begin
                    Rep2.SetTableView(V);
                    Rep2.UseRequestPage(false);
                    Rep2.Run();
                end;
            3:
                begin
                    Rep3.SetTableView(V);
                    Rep3.UseRequestPage(false);
                    Rep3.Run();
                end;
            4:
                begin
                    Rep4.SetTableView(V);
                    Rep4.UseRequestPage(false);
                    Rep4.Run();
                end;
            5:
                begin
                    Rep5.SetTableView(V);
                    Rep5.UseRequestPage(false);
                    Rep5.Run();
                end;
        end;
        Error('%1 /// item: %2 /// hand on: %3 /// after: %4 /// target: %5 /// sub after: %6', Cell, Log.Take('item'), Log.Take('hand on'), Log.Take('after setrecfilter'), Log.Take('target'), Log.Take('subscriber after'));
    end;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    [Test]
    procedure N06_TwoSubscribers_Refused()
    begin
        Setup('plain', false);
        RunSenderOf('N06_TwoSubscribers_Refused', 2);
    end;
}

codeunit 50171 "NB BHT N07"
{
    // N07_SubscriberOtherAttribute_Refused: in a codeunit of its own, so a refusal of another row does not stop it (review of PR 9888, round 1).
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure RunSenderOf(Cell: Text; Which: Integer)
    var
        V: Record "NB BHT Value";
        Rep2: Report "NB BHT Sender2";
        Rep3: Report "NB BHT Sender3";
        Rep4: Report "NB BHT Sender LF";
        Rep5: Report "NB BHT Sender Tmp";
    begin
        Commit();
        V.SetRange("Attribute ID", 1);
        V.SetFilter(ID, '>0');
        case Which of
            2:
                begin
                    Rep2.SetTableView(V);
                    Rep2.UseRequestPage(false);
                    Rep2.Run();
                end;
            3:
                begin
                    Rep3.SetTableView(V);
                    Rep3.UseRequestPage(false);
                    Rep3.Run();
                end;
            4:
                begin
                    Rep4.SetTableView(V);
                    Rep4.UseRequestPage(false);
                    Rep4.Run();
                end;
            5:
                begin
                    Rep5.SetTableView(V);
                    Rep5.UseRequestPage(false);
                    Rep5.Run();
                end;
        end;
        Error('%1 /// item: %2 /// hand on: %3 /// after: %4 /// target: %5 /// sub after: %6', Cell, Log.Take('item'), Log.Take('hand on'), Log.Take('after setrecfilter'), Log.Take('target'), Log.Take('subscriber after'));
    end;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    [Test]
    procedure N07_SubscriberOtherAttribute_Refused()
    begin
        Setup('plain', false);
        RunSenderOf('N07_SubscriberOtherAttribute_Refused', 3);
    end;
}

codeunit 50172 "NB BHT N21"
{
    // N21_DataItemSetLoadFields_Refused: in a codeunit of its own, so a refusal of another row does not stop it (review of PR 9888, round 1).
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure RunSenderOf(Cell: Text; Which: Integer)
    var
        V: Record "NB BHT Value";
        Rep2: Report "NB BHT Sender2";
        Rep3: Report "NB BHT Sender3";
        Rep4: Report "NB BHT Sender LF";
        Rep5: Report "NB BHT Sender Tmp";
    begin
        Commit();
        V.SetRange("Attribute ID", 1);
        V.SetFilter(ID, '>0');
        case Which of
            2:
                begin
                    Rep2.SetTableView(V);
                    Rep2.UseRequestPage(false);
                    Rep2.Run();
                end;
            3:
                begin
                    Rep3.SetTableView(V);
                    Rep3.UseRequestPage(false);
                    Rep3.Run();
                end;
            4:
                begin
                    Rep4.SetTableView(V);
                    Rep4.UseRequestPage(false);
                    Rep4.Run();
                end;
            5:
                begin
                    Rep5.SetTableView(V);
                    Rep5.UseRequestPage(false);
                    Rep5.Run();
                end;
        end;
        Error('%1 /// item: %2 /// hand on: %3 /// after: %4 /// target: %5 /// sub after: %6', Cell, Log.Take('item'), Log.Take('hand on'), Log.Take('after setrecfilter'), Log.Take('target'), Log.Take('subscriber after'));
    end;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    // A data item with SetLoadFields in OnPreDataItem, and one with UseTemporary (HIGH 3): no cell has either.
    [Test]
    procedure N21_DataItemSetLoadFields_Refused()
    begin
        Setup('plain', false);
        RunSenderOf('N21_DataItemSetLoadFields_Refused', 4);
    end;
}

codeunit 50173 "NB BHT N22"
{
    // N22_DataItemUseTemporary_Refused: in a codeunit of its own, so a refusal of another row does not stop it (review of PR 9888, round 1).
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure RunSenderOf(Cell: Text; Which: Integer)
    var
        V: Record "NB BHT Value";
        Rep2: Report "NB BHT Sender2";
        Rep3: Report "NB BHT Sender3";
        Rep4: Report "NB BHT Sender LF";
        Rep5: Report "NB BHT Sender Tmp";
    begin
        Commit();
        V.SetRange("Attribute ID", 1);
        V.SetFilter(ID, '>0');
        case Which of
            2:
                begin
                    Rep2.SetTableView(V);
                    Rep2.UseRequestPage(false);
                    Rep2.Run();
                end;
            3:
                begin
                    Rep3.SetTableView(V);
                    Rep3.UseRequestPage(false);
                    Rep3.Run();
                end;
            4:
                begin
                    Rep4.SetTableView(V);
                    Rep4.UseRequestPage(false);
                    Rep4.Run();
                end;
            5:
                begin
                    Rep5.SetTableView(V);
                    Rep5.UseRequestPage(false);
                    Rep5.Run();
                end;
        end;
        Error('%1 /// item: %2 /// hand on: %3 /// after: %4 /// target: %5 /// sub after: %6', Cell, Log.Take('item'), Log.Take('hand on'), Log.Take('after setrecfilter'), Log.Take('target'), Log.Take('subscriber after'));
    end;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    [Test]
    procedure N22_DataItemUseTemporary_Refused()
    begin
        Setup('plain', false);
        RunSenderOf('N22_DataItemUseTemporary_Refused', 5);
    end;
}
