codeunit 50110 "NB BHT Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        Seed: Codeunit "NB BHT Seed";
    begin
        Seed.Setup(NewMode, Used);
    end;

    local procedure Observe(Cell: Text)
    begin
        Error('%1 /// callee: %2 /// own: %3 /// xrec copy: %4 /// caller after: %5', Cell, Log.Take('callee'), Log.Take('own'), Log.Take('xrec copy'), Log.Take('caller'));
    end;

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

    [Test]
    [HandlerFunctions('ConfirmHandler')]
    [Scope('OnPrem')]
    procedure R01_Direct_Scope_Handler()
    begin
        Setup('full', false);
        Answer := false;
        RenameReal('R01_Direct_Scope_Handler', 'new');
    end;

    [Test]
    [Scope('OnPrem')]
    procedure R02_Direct_Scope_NoHandler()
    begin
        Setup('full', false);
        RenameReal('R02_Direct_Scope_NoHandler', 'new');
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler')]
    procedure R03_Direct_Handler_Only()
    begin
        Setup('full', false);
        RenameReal('R03_Direct_Handler_Only', 'new');
    end;

    [Test]
    [Scope('OnPrem')]
    procedure R04_Page_DrillDown_List()
    var
        Attrs: TestPage "NB BHT Attrs";
        Values: TestPage "NB BHT Values";
    begin
        Setup('full', false);
        Attrs.OpenEdit();
        Attrs.GotoKey(1);
        Values.Trap();
        Attrs.Values.DrillDown();
        Values.New();
        Values.Value.SetValue('pagenew');
        Values.Close();
        Attrs.Close();
        Observe('R04_Page_DrillDown_List');
    end;

    [Test]
    [Scope('OnPrem')]
    procedure R05_Page_DrillDown_Card()
    var
        Attrs: TestPage "NB BHT Attrs";
        Card: TestPage "NB BHT Attr Card";
        Values: TestPage "NB BHT Values";
    begin
        Setup('full', false);
        Attrs.OpenEdit();
        Attrs.GotoKey(1);
        Card.Trap();
        Attrs.Edit().Invoke();
        Values.Trap();
        Card.Values.DrillDown();
        Values.New();
        Values.Value.SetValue('pagenew');
        Values.Close();
        Card.Close();
        Observe('R05_Page_DrillDown_Card');
    end;

    [Test]
    [Scope('OnPrem')]
    procedure R06_Page_Plain_DrillDown_List()
    var
        Attrs: TestPage "NB BHT Attrs";
        Values: TestPage "NB BHT Values";
    begin
        Setup('plain', false);
        Attrs.OpenEdit();
        Attrs.GotoKey(1);
        Values.Trap();
        Attrs.Values.DrillDown();
        Values.New();
        Values.Value.SetValue('pagenew');
        Values.Close();
        Attrs.Close();
        Observe('R06_Page_Plain_DrillDown_List');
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
    procedure W01_Full_InsertUnrelatedTable()
    begin
        DrillDownWithWrite('W01_Full_InsertUnrelatedTable', 'full', 1);
    end;

    [Test]
    [Scope('OnPrem')]
    procedure W02_Full_InsertSameTable()
    begin
        DrillDownWithWrite('W02_Full_InsertSameTable', 'full', 2);
    end;

    [Test]
    [Scope('OnPrem')]
    procedure W03_Plain_InsertUnrelatedTable()
    begin
        DrillDownWithWrite('W03_Plain_InsertUnrelatedTable', 'plain', 1);
    end;

    [Test]
    procedure R07_OnOpenPageFromTable()
    var
        A: Record "NB BHT Attr";
        Values: TestPage "NB BHT Values";
    begin
        Setup('plain', false);
        A.FindFirst();
        Values.Trap();
        A.OpenValues();
        Values.New();
        Values.Value.SetValue('pagenew');
        Values.Close();
        Observe('R07_OnOpenPageFromTable');
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler,SecondConfirmHandler')]
    procedure N01_TwoHandlers_Refused()
    begin
        Setup('full', false);
        RenameReal('N01_TwoHandlers_Refused', 'new');
    end;

    [ConfirmHandler]
    procedure SecondConfirmHandler(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := false;
    end;

    [ConfirmHandler]
    procedure ConfirmHandler(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := Answer;
    end;
}
