// The shapes next to HttpHeaders.Contains('') and HttpContent.WriteFrom(InStream) in the states the corpus measures
// (http/headers/ContainsEmptyShapes.al, http/content/WriteStreamShapes.al, HttpHandlerResponseShapes.al): chains of measured
// steps, the stream after the write, and the steps no test measures, which refuse.

table 78620 "Neighbors Http Blob"
{
    TableType = Temporary;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys
    {
        key(PK; Id) { }
    }
}

codeunit 78620 "Neighbors Http States Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    TestHttpRequestPolicy = AllowOutboundFromHandler;

    var
        Mode: Integer;

    [TryFunction]
    local procedure TryContainsEmpty(var H: HttpHeaders)
    var
        Found: Boolean;
    begin
        Found := H.Contains('');
    end;

    local procedure ExpectEmptyNameError(var H: HttpHeaders)
    begin
        ClearLastError();
        if TryContainsEmpty(H) then
            Error('Contains answered');
        Expect(GetLastErrorCode(), 'InvalidHeader:Argument');
    end;

    local procedure Expect(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;

    local procedure TypeOf(var C: HttpContent): Text
    var
        H: HttpHeaders;
        Values: List of [Text];
    begin
        C.GetHeaders(H);
        if H.GetValues('Content-Type', Values) then
            exit(Values.Get(1));
        exit('none');
    end;

    local procedure Fill(var Data: Record "Neighbors Http Blob" temporary; var InS: InStream)
    var
        OutS: OutStream;
    begin
        Data.Data.CreateOutStream(OutS);
        OutS.WriteText('stream body');
        Data.Data.CreateInStream(InS);
    end;

    local procedure ExpectBody(var C: HttpContent; Expected: Text)
    var
        Body: Text;
    begin
        C.ReadAs(Body);
        Expect(Body, Expected);
    end;

    // ---- the Content-Type a test handler leaves (first, so that no refused test ran before them on main) ----

    [Test]
    [HandlerFunctions('ModeHandler')]
    procedure Handler_WroteNothing_Type()
    var
        C: HttpContent;
    begin
        Get(0, C);
        Expect(TypeOf(C), 'none');
        ExpectBody(C, '');
    end;

    [Test]
    [HandlerFunctions('ModeHandler')]
    procedure Handler_WroteText_Type()
    var
        C: HttpContent;
    begin
        Get(1, C);
        Expect(TypeOf(C), 'text/plain; charset=utf-8');
        ExpectBody(C, 'x');
    end;

    [Test]
    [HandlerFunctions('ModeHandler')]
    procedure Handler_WroteStream_Type()
    var
        C: HttpContent;
    begin
        Get(2, C);
        Expect(TypeOf(C), 'none');
        ExpectBody(C, 'stream body');
    end;

    // ---- Contains('') after measured steps ----

    [Test]
    procedure EmptyName_NewRequest()
    var
        R: HttpRequestMessage;
        H: HttpHeaders;
    begin
        R.GetHeaders(H);
        ExpectEmptyNameError(H);
    end;

    [Test]
    procedure EmptyName_AddRemoveAdd()
    var
        R: HttpRequestMessage;
        H: HttpHeaders;
    begin
        R.GetHeaders(H);
        H.Add('X-A', 'v');
        H.Remove('X-A');
        H.Add('Accept', 'text/xml');
        ExpectEmptyNameError(H);
    end;

    [Test]
    procedure EmptyName_ContentLanguageOnAWrittenContent()
    var
        C: HttpContent;
        H: HttpHeaders;
    begin
        C.WriteFrom('x');
        C.GetHeaders(H);
        H.Add('Content-Language', 'en');
        C.WriteFrom('y');
        ExpectEmptyNameError(H);
    end;

    [Test]
    procedure EmptyName_ResponseContentAfterAStreamWrite()
    var
        R: HttpResponseMessage;
        Data: Record "Neighbors Http Blob" temporary;
        H: HttpHeaders;
        InS: InStream;
    begin
        Fill(Data, InS);
        R.Content.WriteFrom(InS);
        R.Content.GetHeaders(H);
        ExpectEmptyNameError(H);
    end;

    [Test]
    procedure EmptyName_AfterARefusedAdd()
    var
        R: HttpRequestMessage;
        H: HttpHeaders;
    begin
        R.GetHeaders(H);
        if H.Add('X A', 'v') then
            Error('Add took the name');
        ExpectEmptyNameError(H);
    end;

    [Test]
    procedure EmptyName_ClientCleared()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        Client.DefaultRequestHeaders.Add('X-A', 'v');
        Client.Clear();
        H := Client.DefaultRequestHeaders();
        ExpectEmptyNameError(H);
    end;

    [Test]
    procedure EmptyName_CookiesAfterARebuild()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        Client.UseServerCertificateValidation(false);
        Client.UseResponseCookies(true);
        H := Client.DefaultRequestHeaders();
        ExpectEmptyNameError(H);
    end;

    // ---- the Content-Type a stream write leaves ----

    [Test]
    procedure StreamWrite_DefaultType()
    var
        C: HttpContent;
        Data: Record "Neighbors Http Blob" temporary;
        InS: InStream;
    begin
        Fill(Data, InS);
        C.WriteFrom(InS);
        Expect(TypeOf(C), 'text/plain; charset=utf-8');
        ExpectBody(C, 'stream body');
    end;

    [Test]
    procedure StreamWrite_AnotherMediaType()
    var
        C: HttpContent;
        H: HttpHeaders;
        Data: Record "Neighbors Http Blob" temporary;
        InS: InStream;
    begin
        C.GetHeaders(H);
        H.Remove('Content-Type');
        H.Add('Content-Type', 'image/png');
        Fill(Data, InS);
        C.WriteFrom(InS);
        Expect(TypeOf(C), 'image/png');
        ExpectBody(C, 'stream body');
    end;

    [Test]
    procedure StreamWrite_RemovedTypeThenTextWrite()
    var
        C: HttpContent;
        H: HttpHeaders;
        Data: Record "Neighbors Http Blob" temporary;
        InS: InStream;
    begin
        C.GetHeaders(H);
        H.Remove('Content-Type');
        Fill(Data, InS);
        C.WriteFrom(InS);
        C.WriteFrom('text');
        Expect(TypeOf(C), 'text/plain; charset=utf-8');
        ExpectBody(C, 'text');
    end;

    [Test]
    procedure StreamWrite_RequestWithoutContent()
    var
        R: HttpRequestMessage;
        C: HttpContent;
        Data: Record "Neighbors Http Blob" temporary;
        InS: InStream;
    begin
        Fill(Data, InS);
        R.Content.WriteFrom(InS);
        C := R.Content;
        Expect(TypeOf(C), 'none');
        ExpectBody(C, 'stream body');
    end;

    [Test]
    procedure StreamWrite_CopyOfTheMissingContent()
    var
        R: HttpRequestMessage;
        C: HttpContent;
        Data: Record "Neighbors Http Blob" temporary;
        InS: InStream;
    begin
        C := R.Content;
        Fill(Data, InS);
        C.WriteFrom(InS);
        Expect(TypeOf(C), 'none');
        ExpectBody(C, 'stream body');
    end;

    [Test]
    procedure TextWrite_RequestWithoutContent()
    var
        R: HttpRequestMessage;
        C: HttpContent;
    begin
        R.Content.WriteFrom('x');
        C := R.Content;
        Expect(TypeOf(C), 'text/plain; charset=utf-8');
        ExpectBody(C, 'x');
    end;

    // ---- the Blob stream after the write ----

    [Test]
    procedure StreamAfterWrite_ReadTextWithALength()
    var
        C: HttpContent;
        Data: Record "Neighbors Http Blob" temporary;
        InS: InStream;
        T: Text;
    begin
        Fill(Data, InS);
        C.WriteFrom(InS);
        InS.ReadText(T, 6);
        Expect(T, 'stream');
    end;

    [Test]
    procedure StreamAfterWrite_CopyStream()
    var
        C: HttpContent;
        Data: Record "Neighbors Http Blob" temporary;
        Target: Record "Neighbors Http Blob" temporary;
        InS: InStream;
        OutS: OutStream;
        T: Text;
    begin
        Fill(Data, InS);
        C.WriteFrom(InS);
        Target.Data.CreateOutStream(OutS);
        CopyStream(OutS, InS);
        Target.Data.CreateInStream(InS);
        InS.ReadText(T);
        Expect(T, 'stream body');
    end;

    // ---- the content after the stream was used again ----

    [Test]
    procedure ContentAfterStreamUse_ReadText()
    var
        C: HttpContent;
        Data: Record "Neighbors Http Blob" temporary;
        T: Text;
        InS: InStream;
    begin
        Fill(Data, InS);
        C.WriteFrom(InS);
        InS.ReadText(T);
        ExpectBody(C, 'stream body');
    end;

    [Test]
    procedure ContentAfterStreamUse_ReadTextWithALength()
    var
        C: HttpContent;
        Data: Record "Neighbors Http Blob" temporary;
        T: Text;
        InS: InStream;
    begin
        Fill(Data, InS);
        C.WriteFrom(InS);
        InS.ReadText(T, 6);
        ExpectBody(C, 'stream body');
    end;

    [Test]
    procedure ContentAfterStreamUse_ResetPosition()
    var
        C: HttpContent;
        Data: Record "Neighbors Http Blob" temporary;
        T: Text;
        InS: InStream;
    begin
        Fill(Data, InS);
        InS.ReadText(T, 3);
        C.WriteFrom(InS);
        InS.ResetPosition();
        ExpectBody(C, 'eam body');
    end;

    [Test]
    procedure ContentAfterStreamUse_Position()
    var
        C: HttpContent;
        Data: Record "Neighbors Http Blob" temporary;
        T: Text;
        InS: InStream;
    begin
        Fill(Data, InS);
        InS.ReadText(T, 3);
        C.WriteFrom(InS);
        InS.Position := 1;
        ExpectBody(C, 'eam body');
    end;

    [Test]
    procedure ContentAfterStreamUse_CopyStream()
    var
        C: HttpContent;
        Data: Record "Neighbors Http Blob" temporary;
        Target: Record "Neighbors Http Blob" temporary;
        OutS: OutStream;
        InS: InStream;
    begin
        Fill(Data, InS);
        C.WriteFrom(InS);
        Target.Data.CreateOutStream(OutS);
        CopyStream(OutS, InS);
        ExpectBody(C, 'stream body');
    end;

    // ---- what a test handler leaves ----

    [HttpClientHandler]
    procedure ModeHandler(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    var
        Data: Record "Neighbors Http Blob" temporary;
        InS: InStream;
    begin
        case Mode of
            1:
                Response.Content.WriteFrom('x');
            2:
                begin
                    Fill(Data, InS);
                    Response.Content.WriteFrom(InS);
                end;
        end;
        exit(false);
    end;

    local procedure Get(NewMode: Integer; var C: HttpContent)
    var
        Client: HttpClient;
        R: HttpResponseMessage;
    begin
        Mode := NewMode;
        Client.Get('https://neighbor.invalid/', R);
        C := R.Content;
    end;

    [Test]
    [HandlerFunctions('ModeHandler')]
    procedure Handler_WroteText_EmptyName()
    var
        C: HttpContent;
        H: HttpHeaders;
    begin
        Get(1, C);
        C.GetHeaders(H);
        ExpectEmptyNameError(H);
    end;

    local procedure ExpectTypeAfterAStreamWrite(var C: HttpContent; Expected: Text)
    var
        Data: Record "Neighbors Http Blob" temporary;
        InS: InStream;
    begin
        Fill(Data, InS);
        C.WriteFrom(InS);
        Expect(TypeOf(C), Expected);
        ExpectBody(C, 'stream body');
    end;

    [Test]
    [HandlerFunctions('ModeHandler')]
    procedure Handler_WroteNothing_ThenStreamWrite()
    var
        C: HttpContent;
    begin
        Get(0, C);
        ExpectTypeAfterAStreamWrite(C, 'none');
    end;

    [Test]
    [HandlerFunctions('ModeHandler')]
    procedure Handler_WroteText_ThenStreamWrite()
    var
        C: HttpContent;
    begin
        Get(1, C);
        ExpectTypeAfterAStreamWrite(C, 'text/plain; charset=utf-8');
    end;

    [Test]
    [HandlerFunctions('ModeHandler')]
    procedure Handler_WroteText_ClearThenStreamWrite()
    var
        C: HttpContent;
    begin
        Get(1, C);
        C.Clear();
        ExpectTypeAfterAStreamWrite(C, 'text/plain; charset=utf-8');
    end;

    // ---- steps no test measures: refused on main and here ----

    [Test]
    procedure Refused_EmptyName_ResponseRemove()
    var
        R: HttpResponseMessage;
        H: HttpHeaders;
    begin
        H := R.Headers();
        H.Remove('X-A');
        ExpectEmptyNameError(H);
    end;

    [Test]
    procedure Refused_EmptyName_ContentTryAdd()
    var
        C: HttpContent;
        H: HttpHeaders;
    begin
        C.GetHeaders(H);
        H.TryAddWithoutValidation('X-A', 'v');
        ExpectEmptyNameError(H);
    end;

    [Test]
    procedure Refused_StreamWrite_TwoTypes()
    var
        C: HttpContent;
        H: HttpHeaders;
        Data: Record "Neighbors Http Blob" temporary;
        InS: InStream;
    begin
        C.GetHeaders(H);
        H.TryAddWithoutValidation('Content-Type', 'text/xml');
        Fill(Data, InS);
        C.WriteFrom(InS);
    end;
}
