codeunit 84860 "CNP Call Alone Test"
{
    Subtype = Test;
    TestHttpRequestPolicy = AllowOutboundFromHandler;

    [Test]
    procedure InstallCodeunit()
    // CLAIM: a procedure of a codeunit with Subtype Install calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: Codeunit "CNP Call Install";
    begin
        Check.Start(1, '');
        Target.PostPick();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Target.PostPick();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure UpgradeCodeunit()
    // CLAIM: a procedure of a codeunit with Subtype Upgrade calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: Codeunit "CNP Call Upgrade";
    begin
        Check.Start(1, '');
        Target.PostPick();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Target.PostPick();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PostingHttp')]
    procedure HttpClientHandler()
    // CLAIM: a [HttpClientHandler] calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Client: HttpClient;
        Response: HttpResponseMessage;
    begin
        Check.Start(1, '');
        Client.Get('https://example.com/', Response);
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Client.Get('https://example.com/', Response);
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [HttpClientHandler]
    procedure PostingHttp(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
    end;
}
