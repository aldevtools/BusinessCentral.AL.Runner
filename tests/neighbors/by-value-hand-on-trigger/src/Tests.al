codeunit 50110 "NB BHT Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB BHT Log";
        Answer: Boolean;

    local procedure Setup(NewMode: Text; Used: Boolean)
    var
        V: Record "NB BHT Value";
        M: Record "NB BHT Map";
        A: Record "NB BHT Attr";
    begin
        Log.Reset(NewMode);
        V.DeleteAll();
        M.DeleteAll();
        A.DeleteAll();
        AddValue(1, 1, 'alpha');
        AddValue(1, 2, 'beta');
        AddValue(1, 3, 'gamma');
        AddValue(2, 1, 'delta');
        A.ID := 1;
        A.Name := 'First';
        A.Insert();
        if Used then begin
            M."Attribute ID" := 1;
            M."Value ID" := 1;
            M.Insert();
        end;
    end;

    local procedure AddValue(Attr: Integer; NewId: Integer; NewValue: Text[250])
    var
        V: Record "NB BHT Value";
    begin
        V."Attribute ID" := Attr;
        V.ID := NewId;
        V.Value := NewValue;
        V.Insert(false);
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

    local procedure RunSender(Cell: Text; Direct: Boolean)
    var
        V: Record "NB BHT Value";
        Rep: Report "NB BHT Sender";
    begin
        Commit();
        V.SetRange("Attribute ID", 1);
        V.SetFilter(ID, '>0');
        Rep.SetTableView(V);
        Rep.UseRequestPage(false);
        if Direct then
            Rep.Run()
        else
            Rep.RunModal();
        Error('%1 /// item: %2 /// hand on: %3 /// after: %4 /// target: %5 /// sub after: %6', Cell, Log.Take('item'), Log.Take('hand on'), Log.Take('after setrecfilter'), Log.Take('target'), Log.Take('subscriber after'));
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler')]
    procedure B01_Sender_RunModal_Handler()
    begin
        Setup('plain', false);
        RunSender('B01_Sender_RunModal_Handler', false);
    end;

    [Test]
    procedure B02_Sender_Run_Plain()
    begin
        Setup('plain', false);
        RunSender('B02_Sender_Run_Plain', true);
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler,SecondConfirmHandler')]
    procedure N01_TwoHandlers_Refused()
    begin
        Setup('full', false);
        RenameReal('N01_TwoHandlers_Refused', 'new');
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

    [Test]
    procedure N03_TryFunctionCallee_Refused()
    begin
        Setup('tryfn', false);
        RenameReal('N03_TryFunctionCallee_Refused', 'new');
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

    [Test]
    procedure N06_TwoSubscribers_Refused()
    begin
        Setup('plain', false);
        RunSenderOf('N06_TwoSubscribers_Refused', 2);
    end;

    [Test]
    procedure N07_SubscriberOtherAttribute_Refused()
    begin
        Setup('plain', false);
        RunSenderOf('N07_SubscriberOtherAttribute_Refused', 3);
    end;

    local procedure RunSenderOf(Cell: Text; Which: Integer)
    var
        V: Record "NB BHT Value";
        Rep2: Report "NB BHT Sender2";
        Rep3: Report "NB BHT Sender3";
    begin
        Commit();
        V.SetRange("Attribute ID", 1);
        V.SetFilter(ID, '>0');
        if Which = 2 then begin
            Rep2.SetTableView(V);
            Rep2.UseRequestPage(false);
            Rep2.Run();
        end else begin
            Rep3.SetTableView(V);
            Rep3.UseRequestPage(false);
            Rep3.Run();
        end;
        Error('%1 /// item: %2 /// hand on: %3 /// after: %4 /// target: %5 /// sub after: %6', Cell, Log.Take('item'), Log.Take('hand on'), Log.Take('after setrecfilter'), Log.Take('target'), Log.Take('subscriber after'));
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
