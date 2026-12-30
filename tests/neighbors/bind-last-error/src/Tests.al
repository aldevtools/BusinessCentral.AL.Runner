codeunit 77270 "NB Tests"
{
    Subtype = Test;

    local procedure Expect(Code: Text)
    begin
        if GetLastErrorCode() <> Code then
            Error('last error [%1] [%2]', GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure UsedBindStatic()
    var
        Static: Codeunit "NB Static";
    begin
        ClearLastError();
        if BindSubscription(Static) then
            Error('true');
        Expect('EventBinding');
    end;

    [Test]
    procedure UsedUnbindStaticSingle()
    var
        Static: Codeunit "NB Static Single";
        Ok: Boolean;
    begin
        ClearLastError();
        Ok := UnbindSubscription(Static);
        if Ok then
            Error('true');
        Expect('EventBinding');
    end;

    [Test]
    procedure UsedAsArgument()
    var
        Static: Codeunit "NB Static";
    begin
        ClearLastError();
        Take(BindSubscription(Static));
        Expect('EventBinding');
    end;

    local procedure Take(Ok: Boolean)
    begin
        if Ok then
            Error('true');
    end;

    [Test]
    procedure UsedBindNeverRead()
    var
        Static: Codeunit "NB Static";
    begin
        if BindSubscription(Static) then
            Error('true');
        if UnbindSubscription(Static) then
            Error('true');
    end;

    [Test]
    procedure UsedSecondBindThroughVarParameter()
    var
        Manual: Codeunit "NB Manual";
    begin
        BindSubscription(Manual);
        ClearLastError();
        if Again(Manual) then
            Error('true');
        Expect('EventBinding');
    end;

    local procedure Again(var Manual: Codeunit "NB Manual"): Boolean
    begin
        exit(BindSubscription(Manual));
    end;

    [Test]
    procedure UsedSecondBindSingleInstanceVariable()
    var
        First: Codeunit "NB Manual Single";
        Second: Codeunit "NB Manual Single";
    begin
        BindSubscription(First);
        ClearLastError();
        if BindSubscription(Second) then
            Error('true');
        UnbindSubscription(First);
        Expect('EventBinding');
    end;

    [Test]
    procedure ManualUnbindNeverBoundKeeps()
    var
        Manual: Codeunit "NB Manual";
    begin
        ClearLastError();
        UnbindSubscription(Manual);
        if not UnbindSubscription(Manual) then
            Error('false');
        Expect('');
    end;

    [Test]
    procedure SuccessKeepsEarlier()
    var
        Manual: Codeunit "NB Manual";
    begin
        asserterror Error('earlier');
        BindSubscription(Manual);
        UnbindSubscription(Manual);
        Expect('Dialog');
    end;

    [Test]
    procedure ClearAllThenBind()
    var
        Manual: Codeunit "NB Manual";
    begin
        BindSubscription(Manual);
        ClearAll();
        if not BindSubscription(Manual) then
            Message(GetLastErrorText());
    end;

    [Test]
    procedure StatementBindStatic()
    var
        Static: Codeunit "NB Static";
    begin
        asserterror BindSubscription(Static);
        Expect('EventBinding');
    end;

    [Test]
    procedure StatementUnbindStaticRaises()
    var
        Static: Codeunit "NB Static";
    begin
        asserterror UnbindSubscription(Static);
        Expect('EventBinding');
    end;

    [Test]
    procedure StatementUnbindStaticUncaught()
    var
        Static: Codeunit "NB Static";
    begin
        UnbindSubscription(Static);
    end;

    [Test]
    procedure StatementUnbindInTryFunction()
    begin
        if TryUnbind() then
            Error('try true');
        Expect('EventBinding');
    end;

    [TryFunction]
    local procedure TryUnbind()
    var
        Static: Codeunit "NB Static";
    begin
        UnbindSubscription(Static);
    end;

    [Test]
    procedure UsedFalseInTryFunction()
    begin
        ClearLastError();
        if not TryBind() then
            Error('try false');
        Expect('EventBinding');
    end;

    [TryFunction]
    local procedure TryBind()
    var
        Static: Codeunit "NB Static";
    begin
        if BindSubscription(Static) then
            Error('true');
    end;

    [Test]
    procedure UsedFalseInCodeunitRunKeepsWrite()
    var
        Row: Record "NB Row";
    begin
        Commit();
        ClearLastError();
        if not Codeunit.Run(Codeunit::"NB Runner") then
            Error('run false');
        Expect('EventBinding');
        asserterror Error('roll back');
        if not Row.Get(1) then
            Error('row gone');
        Row.Delete();
        Commit();
    end;

    [Test]
    procedure UsedFalseInSubscriber()
    var
        Publisher: Codeunit "NB Publisher";
    begin
        ClearLastError();
        Publisher.Raise();
        Expect('EventBinding');
    end;

    [Test]
    procedure UsedFalseCallStack()
    var
        Static: Codeunit "NB Static";
    begin
        ClearLastError();
        if BindSubscription(Static) then
            Error('true');
        if GetLastErrorCallStack() = '' then
            Error('no call stack');
    end;

    [Test]
    procedure UsedFalseFlaggedText()
    var
        Static: Codeunit "NB Static";
    begin
        ClearLastError();
        if BindSubscription(Static) then
            Error('true');
        ExpectSameText();
    end;

    [Test]
    procedure UsedFalseFlaggedTextReplacesEarlier()
    var
        Static: Codeunit "NB Static";
    begin
        asserterror Error('earlier');
        if UnbindSubscription(Static) then
            Error('true');
        ExpectSameText();
    end;

    // Before the first read main refuses: main flags every test that runs after a refused one.
    [Test]
    procedure LaterErrorReplacesTheBindingError()
    var
        Static: Codeunit "NB Static";
    begin
        if BindSubscription(Static) then
            Error('true');
        asserterror Error('later');
        if GetLastErrorCode() <> 'Dialog' then
            Error('code %1', GetLastErrorCode());
        ExpectDialogObject();
    end;

    [Test]
    procedure StatementBindFlaggedText()
    var
        Static: Codeunit "NB Static";
    begin
        asserterror BindSubscription(Static);
        ExpectSameText();
    end;

    [Test]
    procedure UsedFalseObject()
    var
        Static: Codeunit "NB Static";
    begin
        ClearLastError();
        if BindSubscription(Static) then
            Error('true');
        ExpectBindingObject();
    end;

    [Test]
    procedure UsedFalseObjectReplacesEarlier()
    var
        Manual: Codeunit "NB Manual";
    begin
        BindSubscription(Manual);
        asserterror Error('earlier');
        if BindSubscription(Manual) then
            Error('true');
        ExpectBindingObject();
    end;

    [Test]
    procedure StatementUnbindObject()
    var
        Static: Codeunit "NB Static";
    begin
        ClearLastError();
        asserterror UnbindSubscription(Static);
        ExpectBindingObject();
    end;

    [Test]
    procedure UsedFalseObjectText()
    var
        Static: Codeunit "NB Static";
    begin
        ClearLastError();
        if BindSubscription(Static) then
            Error('true');
        ExpectBindingTrace(false, false);
    end;

    [Test]
    procedure UsedFalseUnbindObjectText()
    var
        Static: Codeunit "NB Static";
    begin
        ClearLastError();
        if UnbindSubscription(Static) then
            Error('true');
        ExpectBindingTrace(true, false);
    end;

    [Test]
    procedure UsedFalseInOnRunObjectText()
    begin
        ClearLastError();
        Codeunit.Run(Codeunit::"NB Runner");
        ExpectBindingTrace(false, false);
    end;

    [Test]
    procedure UsedFalseInTryFunctionObjectText()
    begin
        ClearLastError();
        if not TryBind() then
            Error('try false');
        ExpectBindingTrace(false, false);
    end;

    [Test]
    procedure StatementUnbindInTryFunctionObjectText()
    begin
        if TryUnbind() then
            Error('try true');
        ExpectBindingTrace(true, true);
    end;

    [Test]
    procedure StatementUnbindObjectText()
    var
        Static: Codeunit "NB Static";
    begin
        ClearLastError();
        asserterror UnbindSubscription(Static);
        ExpectBindingTrace(true, true);
    end;

    local procedure Same(Expected: Variant; Actual: Variant): Boolean
    begin
        exit(Format(Expected, 0, 2) = Format(Actual, 0, 2));
    end;

    local procedure ExpectBindingTrace(Unbind: Boolean; Raised: Boolean)
    var
        Exc: DotNet NbExc;
        Trace: Text;
        Expected: Text;
        LineFeed: Text[1];
    begin
        Exc := GetLastErrorObject();
        Trace := Exc.ToString();
        LineFeed[1] := 10;
        Expected := 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLEventBindingException: ' + GetLastErrorText() + LineFeed;
        if Unbind then
            Expected += '   at Microsoft.Dynamics.Nav.Runtime.NavCodeunit.UnBindSubscription()' + LineFeed +
                '   at Microsoft.Dynamics.Nav.Runtime.ALSession.ALUnbindSubscription(DataError errorLevel, Object codeunit)'
        else
            Expected += '   at Microsoft.Dynamics.Nav.Runtime.NavCodeunit.BindSubscription()' + LineFeed +
                '   at Microsoft.Dynamics.Nav.Runtime.ALSession.ALBindSubscription(DataError errorLevel, Object codeunit)';
        if Raised then begin
            // BC writes further frames: only the three lines are read.
            if StrPos(Trace, Expected + LineFeed + '   at ') <> 1 then
                Error('raised trace');
        end else begin
            if not Same(Exc.ToString(), Format(Exc)) then
                Error('Format differs');
            if Trace <> Expected then
                Error('trace [%1]', Trace);
        end;
    end;

    local procedure ExpectSameText()
    begin
        if GetLastErrorText(true) <> GetLastErrorText() then
            Error('flag text [%1]', GetLastErrorText(true));
    end;

    local procedure ExpectBindingObject()
    var
        Exc: DotNet NbExc;
        TypeOfExc: DotNet NbType;
    begin
        Exc := GetLastErrorObject();
        if IsNull(Exc) then
            Error('null');
        TypeOfExc := Exc.GetType();
        if TypeOfExc.FullName <> 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLEventBindingException' then
            Error('type %1', TypeOfExc.FullName);
        if Exc.Message <> GetLastErrorText() then
            Error('message %1', Exc.Message);
    end;

    local procedure ExpectDialogObject()
    var
        Exc: DotNet NbExc;
        TypeOfExc: DotNet NbType;
    begin
        Exc := GetLastErrorObject();
        TypeOfExc := Exc.GetType();
        if TypeOfExc.FullName <> 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException' then
            Error('type %1', TypeOfExc.FullName);
    end;
}
