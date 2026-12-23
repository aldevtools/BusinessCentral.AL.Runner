codeunit 69350 "Neighbors Send Prompt"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Chosen: Text;
        Prompts: Integer;
        Seen: Text;
        UseGet: Boolean;

    local procedure Run(Url: Text; Statement: Boolean; TextTrue: Boolean)
    var
        Client: HttpClient;
        Request: HttpRequestMessage;
        Response: HttpResponseMessage;
        Sent: Boolean;
        Last: Text;
    begin
        Request.Method := 'GET';
        Request.SetRequestUri(Url);
        ClearLastError();
        if Statement then
            asserterror Client.Send(Request, Response)
        else
            if UseGet then
                Sent := Client.Get(Url, Response)
            else
                Sent := Client.Send(Request, Response);
        Last := GetLastErrorText();
        Seen := 'prompts=' + Format(Prompts) + ' status=' + Format(Response.HttpStatusCode) + ' reason=[' + Response.ReasonPhrase + '] success=' + Format(Response.IsSuccessStatusCode) + ' blocked=' + Format(Response.IsBlockedByEnvironment) + ' code=' + GetLastErrorCode() + ' text=' + Last;
        if TextTrue then
            if GetLastErrorText(true) <> Last then
                Error('text(true) %1', GetLastErrorText(true));
    end;

    local procedure Check(Expected: Text)
    begin
        if Seen <> Expected then
            Error('got %1', Seen);
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    procedure Loopback_AllowOnce()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Allow Once';
        Run('https://127.0.0.1:1', false, true);
        Check('prompts=1 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:HttpRequest text=There was an error while executing the HTTP request, error request: ConnectionError. Make sure you are connecting to a valid endpoint.');
        Run('https://127.0.0.1:1', false, true);
        Check('prompts=2 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:HttpRequest text=There was an error while executing the HTTP request, error request: ConnectionError. Make sure you are connecting to a valid endpoint.');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    procedure Loopback_AllowOnce_Statement()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Allow Once';
        Run('https://127.0.0.1:1', true, true);
        Check('prompts=1 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:HttpRequest text=There was an error while executing the HTTP request, error request: ConnectionError. Make sure you are connecting to a valid endpoint.');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    procedure Loopback_BlockOnce()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Block Once';
        Run('https://127.0.0.1:1', false, true);
        Check('prompts=1 status=400 reason=[The request was blocked by the runtime to prevent accidental use of production services.] success=No blocked=Yes code= text=');
        Run('https://127.0.0.1:1', false, true);
        Check('prompts=2 status=400 reason=[The request was blocked by the runtime to prevent accidental use of production services.] success=No blocked=Yes code= text=');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    procedure Loopback_BlockOnce_Statement()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Block Once';
        Run('https://127.0.0.1:1', true, true);
        Check('prompts=1 status=400 reason=[The request was blocked by the runtime to prevent accidental use of production services.] success=No blocked=Yes code=HttpRequest text=The request was blocked by the runtime to prevent accidental use of production services.');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Loopback_AllowAlways()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Allow Always';
        Run('https://127.0.0.1:1', false, true);
        Check('prompts=1 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:HttpRequest text=There was an error while executing the HTTP request, error request: ConnectionError. Make sure you are connecting to a valid endpoint.');
        Run('https://127.0.0.1:1', false, true);
        Check('prompts=1 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:HttpRequest text=There was an error while executing the HTTP request, error request: ConnectionError. Make sure you are connecting to a valid endpoint.');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Loopback_BlockAlways()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Block Always';
        Run('https://127.0.0.1:1', false, true);
        Check('prompts=1 status=400 reason=[The request was blocked by the runtime to prevent accidental use of production services.] success=No blocked=Yes code= text=');
        Run('https://127.0.0.1:1', false, true);
        Check('prompts=1 status=400 reason=[The request was blocked by the runtime to prevent accidental use of production services.] success=No blocked=Yes code= text=');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    procedure LocalHost_AllowOnce()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Allow Once';
        Run('http://localhost:1/x', false, true);
        Check('prompts=1 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:Security text=There was an error while executing the HTTP request, the connecting endpoint violates security requirements. Make sure you are connecting to a valid endpoint.');
        Run('http://localhost:1/x', false, true);
        Check('prompts=2 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:Security text=There was an error while executing the HTTP request, the connecting endpoint violates security requirements. Make sure you are connecting to a valid endpoint.');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    procedure LocalHost_AllowOnce_Statement()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Allow Once';
        Run('http://localhost:1/x', true, true);
        Check('prompts=1 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:Security text=There was an error while executing the HTTP request, the connecting endpoint violates security requirements. Make sure you are connecting to a valid endpoint.');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    procedure LocalHost_BlockOnce()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Block Once';
        Run('http://localhost:1/x', false, true);
        Check('prompts=1 status=400 reason=[The request was blocked by the runtime to prevent accidental use of production services.] success=No blocked=Yes code= text=');
        Run('http://localhost:1/x', false, true);
        Check('prompts=2 status=400 reason=[The request was blocked by the runtime to prevent accidental use of production services.] success=No blocked=Yes code= text=');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    procedure LocalHost_BlockOnce_Statement()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Block Once';
        Run('http://localhost:1/x', true, true);
        Check('prompts=1 status=400 reason=[The request was blocked by the runtime to prevent accidental use of production services.] success=No blocked=Yes code=HttpRequest text=The request was blocked by the runtime to prevent accidental use of production services.');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure LocalHost_AllowAlways()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Allow Always';
        Run('http://localhost:1/x', false, true);
        Check('prompts=1 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:Security text=There was an error while executing the HTTP request, the connecting endpoint violates security requirements. Make sure you are connecting to a valid endpoint.');
        Run('http://localhost:1/x', false, true);
        Check('prompts=1 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:Security text=There was an error while executing the HTTP request, the connecting endpoint violates security requirements. Make sure you are connecting to a valid endpoint.');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure LocalHost_BlockAlways()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Block Always';
        Run('http://localhost:1/x', false, true);
        Check('prompts=1 status=400 reason=[The request was blocked by the runtime to prevent accidental use of production services.] success=No blocked=Yes code= text=');
        Run('http://localhost:1/x', false, true);
        Check('prompts=1 status=400 reason=[The request was blocked by the runtime to prevent accidental use of production services.] success=No blocked=Yes code= text=');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    procedure Unresolvable_AllowOnce()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Allow Once';
        Run('https://lt-sp.invalid/x', false, true);
        Check('prompts=1 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:Socket text=There was an error while executing the HTTP request. Make sure you are connecting to a valid endpoint.');
        Run('https://lt-sp.invalid/x', false, true);
        Check('prompts=2 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:Socket text=There was an error while executing the HTTP request. Make sure you are connecting to a valid endpoint.');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    procedure Unresolvable_AllowOnce_Statement()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Allow Once';
        Run('https://lt-sp.invalid/x', true, true);
        Check('prompts=1 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:Socket text=There was an error while executing the HTTP request. Make sure you are connecting to a valid endpoint.');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    procedure Unresolvable_BlockOnce()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Block Once';
        Run('https://lt-sp.invalid/x', false, true);
        Check('prompts=1 status=400 reason=[The request was blocked by the runtime to prevent accidental use of production services.] success=No blocked=Yes code= text=');
        Run('https://lt-sp.invalid/x', false, true);
        Check('prompts=2 status=400 reason=[The request was blocked by the runtime to prevent accidental use of production services.] success=No blocked=Yes code= text=');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    procedure Unresolvable_BlockOnce_Statement()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Block Once';
        Run('https://lt-sp.invalid/x', true, true);
        Check('prompts=1 status=400 reason=[The request was blocked by the runtime to prevent accidental use of production services.] success=No blocked=Yes code=HttpRequest text=The request was blocked by the runtime to prevent accidental use of production services.');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Unresolvable_AllowAlways()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Allow Always';
        Run('https://lt-sp.invalid/x', false, true);
        Check('prompts=1 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:Socket text=There was an error while executing the HTTP request. Make sure you are connecting to a valid endpoint.');
        Run('https://lt-sp.invalid/x', false, true);
        Check('prompts=1 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:Socket text=There was an error while executing the HTTP request. Make sure you are connecting to a valid endpoint.');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure Unresolvable_BlockAlways()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Block Always';
        Run('https://lt-sp.invalid/x', false, true);
        Check('prompts=1 status=400 reason=[The request was blocked by the runtime to prevent accidental use of production services.] success=No blocked=Yes code= text=');
        Run('https://lt-sp.invalid/x', false, true);
        Check('prompts=1 status=400 reason=[The request was blocked by the runtime to prevent accidental use of production services.] success=No blocked=Yes code= text=');
    end;

    [Test]
    procedure NoPromptHandler_Unresolvable()
    begin
        Prompts := 0;
        UseGet := false;
        Run('https://lt-sp.invalid/x', false, false);
        Check('prompts=0 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:Socket text=There was an error while executing the HTTP request. Make sure you are connecting to a valid endpoint.');
    end;

    [Test]
    procedure NoPromptHandler_Unresolvable_TextTrue()
    begin
        Prompts := 0;
        UseGet := false;
        Run('https://lt-sp.invalid/x', false, true);
        Check('prompts=0 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:Socket text=There was an error while executing the HTTP request. Make sure you are connecting to a valid endpoint.');
    end;

    [Test]
    procedure NoPromptHandler_Unresolvable_Statement_TextTrue()
    begin
        Prompts := 0;
        UseGet := false;
        Run('https://lt-sp.invalid/x', true, true);
        Check('prompts=0 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:Socket text=There was an error while executing the HTTP request. Make sure you are connecting to a valid endpoint.');
    end;

    [Test]
    procedure NoPromptHandler_Loopback_TextTrue()
    begin
        Prompts := 0;
        UseGet := false;
        Run('https://127.0.0.1:1', false, true);
        Check('prompts=0 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:Security text=There was an error while executing the HTTP request, the connecting endpoint violates security requirements. Make sure you are connecting to a valid endpoint.');
    end;

    [Test]
    procedure NoPromptHandler_PrivateAddress_TextTrue()
    begin
        Prompts := 0;
        UseGet := false;
        Run('https://10.0.0.1:1', false, true);
        Check('prompts=0 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:Security text=There was an error while executing the HTTP request, the connecting endpoint violates security requirements. Make sure you are connecting to a valid endpoint.');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    procedure OtherPort_PromptHandlerBound()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Block Once';
        Run('https://127.0.0.1:2', false, false);
        Check('prompts=0 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:Security text=There was an error while executing the HTTP request, the connecting endpoint violates security requirements. Make sure you are connecting to a valid endpoint.');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    procedure PrivateAddress_PromptHandlerBound()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Block Once';
        Run('https://10.0.0.1:1', false, false);
        Check('prompts=0 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:Security text=There was an error while executing the HTTP request, the connecting endpoint violates security requirements. Make sure you are connecting to a valid endpoint.');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    procedure OtherHost_PromptHandlerBound()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Block Once';
        Run('https://example.com/x', false, true);
        Check('prompts=1 status=400 reason=[The request was blocked by the runtime to prevent accidental use of production services.] success=No blocked=Yes code= text=');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    procedure NoChoice()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'none';
        Run('https://127.0.0.1:1', false, true);
        Check('prompts=1 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:HttpRequest text=There was an error while executing the HTTP request, error request: ConnectionError. Make sure you are connecting to a valid endpoint.');
    end;

    [Test]
    [HandlerFunctions('Prompt,Answer')]
    procedure HttpClientHandlerBound()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Block Once';
        Run('https://127.0.0.1:1', false, true);
        Check('prompts=0 status=200 reason=[OK] success=Yes blocked=No code= text=');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    procedure GetVerb_BlockOnce()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Block Once';
        UseGet := true;
        Run('https://127.0.0.1:1', false, true);
        Check('prompts=1 status=400 reason=[The request was blocked by the runtime to prevent accidental use of production services.] success=No blocked=Yes code= text=');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure AlwaysThenOtherUrl()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Block Always';
        Run('https://127.0.0.1:1', false, true);
        Check('prompts=1 status=400 reason=[The request was blocked by the runtime to prevent accidental use of production services.] success=No blocked=Yes code= text=');
        Run('https://lt-sp.invalid/x', false, true);
        Check('prompts=1 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:Socket text=There was an error while executing the HTTP request. Make sure you are connecting to a valid endpoint.');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    procedure Stored_A_LeavesAnswer()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Block Always';
        Run('https://127.0.0.1:1', false, true);
        Check('prompts=1 status=400 reason=[The request was blocked by the runtime to prevent accidental use of production services.] success=No blocked=Yes code= text=');
    end;

    [Test]
    [HandlerFunctions('Prompt')]
    procedure Stored_B_LaterTest()
    begin
        Prompts := 0;
        UseGet := false;
        Chosen := 'Block Once';
        Run('https://127.0.0.1:1', false, false);
        Check('prompts=0 status=0 reason=[NavHttpClient Request Failed] success=No blocked=No code=HttpRequest:Security text=There was an error while executing the HTTP request, the connecting endpoint violates security requirements. Make sure you are connecting to a valid endpoint.');
    end;

    [StrMenuHandler]
    procedure Prompt(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    var
        List: List of [Text];
    begin
        Prompts += 1;
        if Options <> 'Allow Always,Allow Once,Block Always,Block Once' then
            Error('options %1', Options);
        if Instruction <> 'The extension ''Neighbors 10599 send prompt by al-runner neighbors'' is making a request to an external service. Do you want to allow this request?' then
            Error('instruction %1', Instruction);
        List := Options.Split(',');
        Choice := List.IndexOf(Chosen);
    end;

    [HttpClientHandler]
    procedure Answer(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    begin
    end;
}
