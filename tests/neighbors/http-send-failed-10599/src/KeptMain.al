codeunit 69351 "Neighbors Prompt Kept Main"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Chosen: Integer;
        Prompts: Integer;

    local procedure Send(Url: Text): Text
    var
        Client: HttpClient;
        Response: HttpResponseMessage;
        Sent: Boolean;
    begin
        ClearLastError();
        Sent := Client.Get(Url, Response);
        exit(StrSubstNo('%1 %2 %3', Response.HttpStatusCode(), GetLastErrorCode(), Prompts));
    end;

    local procedure Expect(Want: Text; Got: Text)
    begin
        if Want <> Got then
            Error('expected "%1", got "%2"', Want, Got);
    end;

    local procedure Row(): Text
    var
        Setting: Record "NAV App Setting";
        Info: ModuleInfo;
    begin
        NavApp.GetCurrentModuleInfo(Info);
        if not Setting.Get(Info.Id()) then
            exit('none');
        exit(Format(Setting."Allow HttpClient Requests", 0, 9));
    end;

    local procedure PutRow(Allow: Boolean)
    var
        Setting: Record "NAV App Setting";
        Info: ModuleInfo;
    begin
        NavApp.GetCurrentModuleInfo(Info);
        Setting."App ID" := Info.Id();
        Setting."Allow HttpClient Requests" := Allow;
        Setting.Insert();
    end;

    [StrMenuHandler]
    procedure Menu(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Prompts += 1;
        if Chosen <> -999 then
            Choice := Chosen;
    end;

    local procedure SendStatement(Url: Text)
    var
        Client: HttpClient;
        Response: HttpResponseMessage;
    begin
        Client.Get(Url, Response);
    end;

    local procedure Own(): Integer
    begin
        exit(StrMenu('A,B,C', 2, 'own'));
    end;

    [TryFunction]
    local procedure TrySend(Url: Text)
    begin
        SendStatement(Url);
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure OwnMenuThenLocalhost_NotAsked()
    begin
        Prompts := 0;
        Chosen := 2;
        Expect('2', Format(Own()));
        Expect('0 HttpRequest:Security 1', Send('http://localhost'));
        Expect('none', Row());
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure AllowAlwaysLocalhostThenInvalid_AsksOnce()
    begin
        Prompts := 0;
        Chosen := 1;
        Expect('0 HttpRequest:Security 0', Send('https://localhost:1'));
        Expect('none', Row());
        Expect('0 HttpRequest:Socket 1', Send('https://lt-n.invalid'));
        Expect('true', Row());
        Expect('0 HttpRequest:Security 1', Send('https://localhost:1'));
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure LocalhostThenOwnMenu_NotAsked()
    begin
        Prompts := 0;
        Chosen := 2;
        Expect('0 HttpRequest:Security 0', Send('http://localhost'));
        Expect('2', Format(Own()));
        Expect('1', Format(Prompts));
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure LoopbackHttp_BlockOnce_NotAsked()
    begin
        Prompts := 0;
        Chosen := 4;
        Expect('0 HttpRequest:Security 0', Send('http://127.0.0.1:1'));
        Expect('0 HttpRequest:Security 0', Send('http://[::1]:1'));
        Expect('4', Format(Own()));
        Expect('1', Format(Prompts));
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure InTryFunction_AllowAlways_NotAsked()
    begin
        Prompts := 0;
        Chosen := 1;
        if TrySend('https://lt-n.invalid') then
            Error('try succeeded');
        Expect('HttpRequest:Socket none', GetLastErrorCode() + ' ' + Row());
        Expect('1', Format(Own()));
        Expect('1', Format(Prompts));
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure InTryFunction_AllowOnce_NotAsked()
    begin
        Prompts := 0;
        Chosen := 2;
        if TrySend('https://lt-n.invalid') then
            Error('try succeeded');
        Expect('HttpRequest:Socket none', GetLastErrorCode() + ' ' + Row());
        Expect('2', Format(Own()));
        Expect('1', Format(Prompts));
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure InTryFunction_BlockAlways_NotAsked()
    begin
        Prompts := 0;
        Chosen := 3;
        if TrySend('https://lt-n.invalid') then
            Error('try succeeded');
        Expect('HttpRequest:Socket none', GetLastErrorCode() + ' ' + Row());
        Expect('3', Format(Own()));
        Expect('1', Format(Prompts));
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure InTryFunction_BlockOnce_NotAsked()
    begin
        Prompts := 0;
        Chosen := 4;
        if TrySend('https://lt-n.invalid') then
            Error('try succeeded');
        Expect('HttpRequest:Socket none', GetLastErrorCode() + ' ' + Row());
        Expect('4', Format(Own()));
        Expect('1', Format(Prompts));
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure InTryFunction_RowFalse_Blocked()
    begin
        Prompts := 0;
        PutRow(false);
        if TrySend('https://lt-n.invalid') then
            Error('try succeeded');
        Expect('HttpRequest', GetLastErrorCode());
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure RowTrue_Localhost_MainsAnswer()
    begin
        Prompts := 0;
        PutRow(true);
        Expect('0 HttpRequest:Security 0', Send('http://localhost'));
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure NoHandler_AsksNothing()
    begin
        Prompts := 0;
        Expect('0 HttpRequest:Security 0', Send('https://127.0.0.1:1'));
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure MenuBound_RealHost_Refused()
    begin
        Prompts := 0;
        Chosen := 4;
        Expect('400  1', Send('https://example.com'));
    end;

}
