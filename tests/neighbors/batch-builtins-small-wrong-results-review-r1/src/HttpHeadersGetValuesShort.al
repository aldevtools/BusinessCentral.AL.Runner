// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/httpheaders/httpheaders-getvalues-string-array-of-text-method
// Scope: in-scope
// Fixtures used: Probe Observer (69160)
// BC versions: 27.5, 28.5, 29.0

// Area: the last error after HttpHeaders.GetValues answers false for a shorter array, and GetValues into Enum.Names().
enum 59968 "LT Headers Probe Color"
{
    Extensible = false;

    value(0; Red) { }
    value(1; Green) { }
}

codeunit 59970 "LT Headers GetValues Short"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Check(Actual: Text; Expected: Text)
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('result', Actual);
        Observer.Expect('result', Expected);
        Observer.Verify();
    end;

    // Content: content headers, else request headers. Filled: the array holds a value. Prior: an error is raised before the call.
    local procedure ShortArray(Content: Boolean; Filled: Boolean; Prior: Boolean; Expected: Text)
    var
        Request: HttpRequestMessage;
        Body: HttpContent;
        Headers: HttpHeaders;
        Small: array[1] of Text;
        Found: Boolean;
    begin
        if Content then begin
            Body.WriteFrom('x');
            Body.GetHeaders(Headers);
        end else
            Request.GetHeaders(Headers);
        Headers.Add('X-Two', 'a');
        Headers.Add('X-Two', 'b');
        if Filled then
            Small[1] := 'p1';
        ClearLastError();
        if Prior then
            asserterror Error('before');
        Found := Headers.GetValues('X-Two', Small);
        Check(StrSubstNo('%1|%2|text=%3|code=%4', Found, Small[1], GetLastErrorText(), GetLastErrorCode()), Expected);
    end;

    // Names is the read-only list of Enum.Names().
    local procedure EnumNames(Name: Text; Stmt: Boolean; Expected: Text)
    var
        Request: HttpRequestMessage;
        Headers: HttpHeaders;
        Names, Fresh : List of [Text];
        Out: Text;
    begin
        Request.GetHeaders(Headers);
        Headers.Add('X-One', 'a');
        Names := Enum::"LT Headers Probe Color".Names();
        ClearLastError();
        if TryGet(Headers, Name, Names, Stmt, Out) then
            Out := 'ran ' + Out
        else
            Out := 'raised ' + GetLastErrorText() + ' ' + GetLastErrorCode();
        Fresh := Enum::"LT Headers Probe Color".Names();
        Check(StrSubstNo('%1|names=%2|fresh=%3', Out, Join(Names), Join(Fresh)), Expected);
    end;

    [TryFunction]
    local procedure TryGet(var Headers: HttpHeaders; Name: Text; var Names: List of [Text]; Stmt: Boolean; var Out: Text)
    begin
        if Stmt then
            Headers.GetValues(Name, Names)
        else
            Out := Format(Headers.GetValues(Name, Names));
    end;

    local procedure Join(var L: List of [Text]) R: Text
    var
        v: Text;
    begin
        foreach v in L do
            R += v + ';';
    end;

    [Test]
    procedure EnumNames_MissingValue()
    begin
        EnumNames('X-None', false, 'ran No|names=Red;Green;|fresh=Red;Green;');
    end;

    [Test]
    procedure ShortArray_RequestHeaders_BlankArray_LastError()
    begin
        ShortArray(false, false, false, 'No||text=CopyArray: The length parameter 2 does not match the length of the destination array 1.|code=ArrayLengthMismatch');
    end;

    [Test]
    procedure ShortArray_RequestHeaders_FilledArray_LastError()
    begin
        ShortArray(false, true, false, 'No|p1|text=CopyArray: The length parameter 2 does not match the length of the destination array 1.|code=ArrayLengthMismatch');
    end;

    [Test]
    procedure ShortArray_RequestHeaders_PriorError_LastError()
    begin
        ShortArray(false, false, true, 'No||text=CopyArray: The length parameter 2 does not match the length of the destination array 1.|code=ArrayLengthMismatch');
    end;

    [Test]
    procedure ShortArray_ContentHeaders_BlankArray_LastError()
    begin
        ShortArray(true, false, false, 'No||text=CopyArray: The length parameter 2 does not match the length of the destination array 1.|code=ArrayLengthMismatch');
    end;

    [Test]
    procedure ShortArray_ContentHeaders_FilledArray_LastError()
    begin
        ShortArray(true, true, false, 'No|p1|text=CopyArray: The length parameter 2 does not match the length of the destination array 1.|code=ArrayLengthMismatch');
    end;

    [Test]
    procedure ShortArray_ContentHeaders_PriorError_LastError()
    begin
        ShortArray(true, false, true, 'No||text=CopyArray: The length parameter 2 does not match the length of the destination array 1.|code=ArrayLengthMismatch');
    end;

    [Test]
    procedure EnumNames_Value()
    begin
        EnumNames('X-One', false, 'ran No|names=Red;Green;|fresh=Red;Green;');
    end;

    [Test]
    procedure EnumNames_Statement()
    begin
        EnumNames('X-One', true, 'raised The requested operation is not supported. NotSupportedOperation|names=Red;Green;|fresh=Red;Green;');
    end;
}
