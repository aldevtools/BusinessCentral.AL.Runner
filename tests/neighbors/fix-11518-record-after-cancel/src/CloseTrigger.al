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
}
