codeunit 61003 "RAC Card Variable"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "RAC Data";
        Step: Text;
        Which: Code[10];

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Set_Record()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        Pg.SetRecord(R);
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Clean_Set_Record()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        Pg.SetRecord(R);
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Pg.GetRecord(Other);
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Clean_Set_Record_Cancel()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := 'cancel';
        Data.Rows(R, 'A');
        Which := 'A';
        Pg.SetRecord(R);
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Pg.GetRecord(Other);
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Set_View()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        Pg.SetTableView(R);
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Set_RecordThenView()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        Pg.SetRecord(R);
        Pg.SetTableView(R);
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Set_ViewThenRecord()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        Pg.SetTableView(R);
        Pg.SetRecord(R);
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Set_Nothing()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure GetRecordNeverRead()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        Pg.SetRecord(R);
        Pg.SetTableView(R);
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Pg.GetRecord(Other);
        Error('OBS done');
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Between_SetRecord()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        Pg.SetTableView(R);
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        R.Name := 'later';
        Pg.SetRecord(R);
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Between_SetView()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        Pg.SetTableView(R);
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Pg.SetTableView(R);
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Between_SetRecordAndView()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        Pg.SetTableView(R);
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        R.Name := 'later';
        Pg.SetRecord(R);
        Pg.SetTableView(R);
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Between_SetRecordTwice()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        Pg.SetTableView(R);
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        R.Name := 'later';
        Pg.SetRecord(R);
        R.Name := 'last';
        Pg.SetRecord(R);
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Between_SetRecordAfterRowStayed()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        Pg.SetTableView(R);
        Step := 'cancel';
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Step := '';
        R.Name := 'later';
        Pg.SetRecord(R);
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Second_AfterOk_View()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        Pg.SetTableView(R);
        Step := 'ok';
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Step := '';
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Second_AfterOk_ViewSetAgain()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        Pg.SetTableView(R);
        Step := 'ok';
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Step := '';
        Pg.SetTableView(R);
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Second_AfterOk_RecordSetAgain()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        Pg.SetTableView(R);
        Step := 'ok';
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Step := '';
        Pg.SetRecord(R);
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Second_AfterOk_NoView()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        Step := 'ok';
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Step := '';
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Second_AfterOk_ViewNotRunAgain()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        Pg.SetTableView(R);
        Step := 'ok';
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Step := '';
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Second_AfterOk_ViewWithoutFilter()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        R.Reset();
        Pg.SetTableView(R);
        Step := 'ok';
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Step := '';
        Step := 'cancel';
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Step := '';
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Second_AfterOk_TwoRowsOneInView()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'AB');
        Which := 'A';
        Data.LeaveView('B');
        Pg.SetTableView(R);
        Step := 'ok';
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Step := '';
        Step := 'walk';
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Second_AfterCancel_View()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        Pg.SetTableView(R);
        Step := 'cancel';
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Step := '';
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Second_AfterCancel_NoView()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        Step := 'cancel';
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Step := '';
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Second_AfterLeft_View()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        Pg.SetTableView(R);
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Data.Rows(R, 'A');
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Second_AfterLeft_RowStays()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        Pg.SetTableView(R);
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Data.Rows(R, 'A');
        Step := 'cancel';
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Step := '';
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Neighbor_FirstOfTwoLeft()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'AB');
        Which := 'A';
        Pg.SetRecord(R);
        Pg.SetTableView(R);
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('HandleCard')]
    procedure Neighbor_SecondOfThreeLeft()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'ABC');
        Which := 'B';
        R.Get('B');
        Pg.SetRecord(R);
        Pg.SetTableView(R);
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [ModalPageHandler]
    procedure HandleCard(var P: TestPage "RAC Card")
    var
        Seen: Text;
    begin
        case Step of
            'ok':
                P.OK().Invoke();
            'cancel':
                P.Cancel().Invoke();
            'walk':
                begin
                    Seen := P."Code".Value();
                    while P.Next() do
                        Seen += P."Code".Value();
                    Error('OBS rows %1', Seen);
                end;
            else begin
                Data.LeaveView(Which);
                P.Cancel().Invoke();
            end;
        end;
    end;
}
