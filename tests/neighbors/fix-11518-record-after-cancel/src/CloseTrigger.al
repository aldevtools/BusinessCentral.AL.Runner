codeunit 61004 "RAC Close Trigger"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "RAC Data";
        Step: Text;
        Which: Code[10];

    [Test]
    [HandlerFunctions('HandleClose')]
    procedure SetRecordInOnClosePage()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Sets On Close";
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
    [HandlerFunctions('CloseLeaves')]
    procedure InOnClosePage_NoTableView()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Sets On Close";
    begin
        Data.Rows(R, 'A');
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('ListLeaves')]
    procedure InOnClosePage_List()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC List Sets On Close";
    begin
        Data.Rows(R, 'A');
        Pg.SetTableView(R);
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('QueryLeaves')]
    procedure InOnQueryClosePage()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Sets On Query Close";
    begin
        Data.Rows(R, 'A');
        Pg.SetTableView(R);
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('CloseLeaves')]
    procedure InOnClosePage_StaticRun()
    var
        R: Record "RAC Row";
    begin
        Data.Rows(R, 'A');
        if Page.RunModal(Page::"RAC Sets On Close", R) = Action::LookupOK then;
        Error('OBS %1', Data.Show(R));
    end;

    [Test]
    [HandlerFunctions('CloseStays')]
    procedure InOnClosePage_RowStays()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        Pg: Page "RAC Sets On Close";
    begin
        Data.Rows(R, 'A');
        Pg.SetTableView(R);
        Pg.LookupMode(true);
        if Pg.RunModal() = Action::LookupOK then;
        Pg.GetRecord(Other);
        Error('OBS %1', Data.Show(Other));
    end;

    [ModalPageHandler]
    procedure HandleClose(var P: TestPage "RAC Sets On Close")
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

    [ModalPageHandler]
    procedure CloseLeaves(var P: TestPage "RAC Sets On Close")
    begin
        Data.LeaveView('A');
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure ListLeaves(var P: TestPage "RAC List Sets On Close")
    begin
        Data.LeaveView('A');
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure QueryLeaves(var P: TestPage "RAC Sets On Query Close")
    begin
        Data.LeaveView('A');
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure CloseStays(var P: TestPage "RAC Sets On Close")
    begin
        P.Cancel().Invoke();
    end;
}
