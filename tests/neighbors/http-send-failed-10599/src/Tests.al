codeunit 69350 "Neighbors Send Prompt"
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
    procedure Unset_IsAllowAlways()
    begin
        Prompts := 0;
        Chosen := -999;
        Expect('0 HttpRequest:Socket 1', Send('https://lt-n.invalid'));
        Expect('true', Row());
        Expect('0 HttpRequest:Socket 1', Send('https://lt-n.invalid'));
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Zero_IsBlockOnce()
    begin
        Prompts := 0;
        Chosen := 0;
        Expect('400  1', Send('https://lt-n.invalid'));
        Expect('none', Row());
        Expect('400  2', Send('https://127.0.0.1:1'));
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Negative_IsBlockOnce()
    begin
        Prompts := 0;
        Chosen := -1;
        Expect('400  1', Send('https://lt-n.invalid'));
        Expect('none', Row());
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Seven_IsBlockOnce()
    begin
        Prompts := 0;
        Chosen := 7;
        Expect('400  1', Send('https://lt-n.invalid'));
        Expect('none', Row());
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure BlockOnce_PrivateTargets()
    begin
        Prompts := 0;
        Chosen := 4;
        Expect('400  1', Send('http://172.16.0.1:1'));
        Expect('400  2', Send('http://192.168.1.1:1'));
        Expect('400  3', Send('http://169.254.169.254'));
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure BlockAlways_CoversEveryTarget()
    begin
        Prompts := 0;
        Chosen := 3;
        Expect('400  1', Send('https://lt-n.invalid'));
        Expect('false', Row());
        Expect('400  1', Send('https://10.0.0.1:1'));
        Expect('400  1', Send('https://127.0.0.1:1'));
        Expect('400  1', Send('http://localhost'));
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure BlockAlways_NextTestPromptsAgain()
    begin
        Prompts := 0;
        Chosen := 4;
        Expect('none', Row());
        Expect('400  1', Send('https://lt-n.invalid'));
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure AllowAlways_Invalid_ServesLaterPrivate()
    begin
        Prompts := 0;
        Chosen := 1;
        Expect('0 HttpRequest:Socket 1', Send('https://lt-n.invalid'));
        Expect('0 HttpRequest:Security 1', Send('https://10.0.0.1:1'));
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure AllowOnce_Private()
    begin
        Prompts := 0;
        Chosen := 2;
        Expect('0 HttpRequest:Security 1', Send('https://10.0.0.1:1'));
        Expect('none', Row());
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure AllowOnce_LoopbackHttps_ConnectionError29()
    begin
        Prompts := 0;
        Chosen := 2;
        Expect('0 HttpRequest:HttpRequest 1', Send('https://127.0.0.1:1'));
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Statement_BlockAlways_IsRolledBack()
    begin
        Prompts := 0;
        Chosen := 3;
        asserterror SendStatement('https://lt-n.invalid');
        Expect('HttpRequest', GetLastErrorCode());
        Expect('none', Row());
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure BlockAlways_AssertErrorRemovesRow()
    begin
        Prompts := 0;
        Chosen := 3;
        Expect('400  1', Send('https://lt-n.invalid'));
        asserterror Error('x');
        Expect('none', Row());
        Expect('400  2', Send('https://lt-n.invalid'));
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure RowBlock_NoHandler()
    begin
        Prompts := 0;
        PutRow(false);
        Expect('400  0', Send('https://127.0.0.1:1'));
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure RowAllow_NoHandler_LoopbackHttps_ConnectionError29()
    begin
        Prompts := 0;
        PutRow(true);
        Expect('0 HttpRequest:HttpRequest 0', Send('https://127.0.0.1:1'));
        Expect('0 HttpRequest:Socket 0', Send('https://lt-n.invalid'));
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure AllowAlways_LoopbackHttps_ConnectionError29()
    begin
        Prompts := 0;
        Chosen := 1;
        Expect('0 HttpRequest:HttpRequest 1', Send('https://127.0.0.1:1'));
        Expect('true', Row());
        Expect('0 HttpRequest:HttpRequest 1', Send('https://127.0.0.1:1'));
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure BlockOnce_LoopbackHttps_Asked29()
    begin
        Prompts := 0;
        Chosen := 4;
        Expect('400  1', Send('https://127.0.0.1:1'));
        Expect('none', Row());
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure RowAllow_FullErrorText()
    begin
        Prompts := 0;
        PutRow(true);
        Expect('0 HttpRequest:Socket 0', Send('https://lt-n.invalid'));
        Expect(GetLastErrorText(), GetLastErrorText(true));
        Expect('0 HttpRequest:Security 0', Send('https://10.0.0.1:1'));
        Expect(GetLastErrorText(), GetLastErrorText(true));
    end;

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure AllowAlways_FullErrorTextOfStoredRow()
    begin
        Prompts := 0;
        Chosen := 1;
        Expect('0 HttpRequest:Socket 1', Send('https://lt-n.invalid'));
        Expect('true', Row());
        Expect('0 HttpRequest:Socket 1', Send('https://lt-n.invalid'));
        Expect(GetLastErrorText(), GetLastErrorText(true));
    end;
}

codeunit 69352 "Neighbors Prompt Allow All"
{
    Subtype = Test;
    TestPermissions = Disabled;
    TestHttpRequestPolicy = AllowAllOutboundRequests;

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

    [Test]
    [HandlerFunctions('Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure AllowAll_BlockOnce()
    begin
        Prompts := 0;
        Chosen := 4;
        Expect('400  1', Send('https://lt-n.invalid'));
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure AllowAll_NoMenu()
    begin
        Prompts := 0;
        Expect('0 HttpRequest:Socket 0', Send('https://lt-n.invalid'));
    end;

}

codeunit 69353 "Neighbors Prompt Fall Through"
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

    [HttpClientHandler]
    procedure Fall(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    begin
        exit(true);
    end;

    [Test]
    [HandlerFunctions('Fall,Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure FallThrough_BlockOnce()
    begin
        Prompts := 0;
        Chosen := 4;
        Expect('400  1', Send('https://lt-n.invalid'));
    end;

    [Test]
    [HandlerFunctions('Fall')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure FallThrough_NoMenu()
    begin
        Prompts := 0;
        Expect('0 HttpRequest:Socket 0', Send('https://lt-n.invalid'));
    end;

}

codeunit 69354 "Neighbors Prompt From Handler"
{
    Subtype = Test;
    TestHttpRequestPolicy = AllowOutboundFromHandler;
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

    [HttpClientHandler]
    procedure Fall(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    begin
        exit(true);
    end;

    [Test]
    [HandlerFunctions('Fall,Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure FromHandler_AllowAlways()
    begin
        Prompts := 0;
        Chosen := 1;
        Expect('0 HttpRequest:Socket 1', Send('https://lt-n.invalid'));
        Expect('true', Row());
    end;

    [Test]
    [HandlerFunctions('Fall,Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure FromHandler_AllowOnce()
    begin
        Prompts := 0;
        Chosen := 2;
        Expect('0 HttpRequest:Socket 1', Send('https://lt-n.invalid'));
        Expect('none', Row());
    end;

    [Test]
    [HandlerFunctions('Fall,Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure FromHandler_BlockAlways()
    begin
        Prompts := 0;
        Chosen := 3;
        Expect('400  1', Send('https://lt-n.invalid'));
        Expect('false', Row());
    end;

    [Test]
    [HandlerFunctions('Fall,Menu')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure FromHandler_BlockOnce()
    begin
        Prompts := 0;
        Chosen := 4;
        Expect('400  1', Send('https://lt-n.invalid'));
        Expect('none', Row());
    end;

    [Test]
    [HandlerFunctions('Fall')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure FromHandler_RowFalse()
    begin
        Prompts := 0;
        PutRow(false);
        Expect('400  0', Send('https://lt-n.invalid'));
        Expect('400  0', Send('http://localhost'));
    end;

    [Test]
    [HandlerFunctions('Fall')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure FromHandler_RowTrue()
    begin
        Prompts := 0;
        PutRow(true);
        Expect('0 HttpRequest:Socket 0', Send('https://lt-n.invalid'));
        Expect('0 HttpRequest:Security 0', Send('http://localhost'));
    end;

    [Test]
    [HandlerFunctions('Fall')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure FromHandler_NoMenu()
    begin
        Prompts := 0;
        Expect('0 HttpRequest:Socket 0', Send('https://lt-n.invalid'));
    end;

}
