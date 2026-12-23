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

    [TryFunction]
    local procedure TrySend(Url: Text)
    begin
        SendStatement(Url);
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure AllowOnce_LoopbackHttp_HandlerStaysUnrun()
    begin
        Prompts := 0;
        Chosen := 2;
        Expect('0 HttpRequest:Security 1', Send('http://127.0.0.1:1'));
        Expect('none', Row());
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure AllowAlways_Localhost_HandlerStaysUnrun()
    begin
        Prompts := 0;
        Chosen := 1;
        Expect('0 HttpRequest:Security 1', Send('https://localhost:1'));
        Expect('none', Row());
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure AllowAlways_InTryFunction_HandlerStaysUnrun()
    begin
        Prompts := 0;
        Chosen := 1;
        if TrySend('https://lt-n.invalid') then
            Error('try succeeded');
        Expect('HttpRequest:Socket none', GetLastErrorCode() + ' ' + Row());
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure BlockAlways_InTryFunction_HandlerStaysUnrun()
    begin
        Prompts := 0;
        Chosen := 3;
        if TrySend('https://lt-n.invalid') then
            Error('try succeeded');
        Expect('HttpRequest:Socket none', GetLastErrorCode() + ' ' + Row());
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
