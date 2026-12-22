// GetLastErrorObject after an Internal ErrorInfo raise (al-runner issue 9409). The measured shapes are the probe copy
// GetLastErrorObjectInternal.al (corpus PR 1674) in this app: the Message is the collected form with the bare id. The tests
// below are shapes the probes did not measure: the object Message is the raised text with main's braced id.
// GetLastErrorObject has scope OnPrem, so this is an app of its own.
dotnet
{
    assembly("mscorlib")
    {
        type("System.Exception"; NbEitExc) { }
        type("System.Type"; NbEitType) { }
    }
}

codeunit 77420 "NB EIT Last Error Object"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Internal(): ErrorInfo
    var
        EI: ErrorInfo;
    begin
        EI.Message('object internal');
        EI.ErrorType(ErrorType::Internal);
        exit(EI);
    end;

    local procedure IdForm(T: Text): Text
    var
        P: Integer;
        Id: Text;
    begin
        P := StrPos(T, 'Correlation ID: ');
        if P = 0 then
            exit('no id: ' + T);
        Id := CopyStr(T, P + 16);
        if CopyStr(Id, 1, 1) = '{' then
            exit('braced');
        if (StrLen(Id) = 36) and (StrPos(Id, '{') = 0) and (LowerCase(Id) = Id) then
            exit('bare');
        exit('other');
    end;

    local procedure CheckObject(Expected: Text)
    var
        Exc: DotNet NbEitExc;
        TypeOfExc: DotNet NbEitType;
    begin
        Exc := GetLastErrorObject();
        TypeOfExc := Exc.GetType();
        if TypeOfExc.FullName <> 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException' then
            Error('type %1', TypeOfExc.FullName);
        if IdForm(Exc.Message) <> Expected then
            Error('Message id form %1, expected %2', IdForm(Exc.Message), Expected);
        if IdForm(Exc.GetBaseException().Message) <> Expected then
            Error('base Message id form %1, expected %2', IdForm(Exc.GetBaseException().Message), Expected);
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure RaiseInEmptyScope(EI: ErrorInfo)
    begin
        Error(EI);
    end;

    // A non-collectible raise in a collecting scope that holds no error: not measured, as on main.
    [Test]
    procedure EmptyScope_ObjectMessage_Braced()
    begin
        asserterror RaiseInEmptyScope(Internal());
        CheckObject('braced');
    end;

    // An unmeasured shape (a Title): braced everywhere, as on main.
    [Test]
    procedure Title_ObjectMessage_Braced()
    var
        EI: ErrorInfo;
    begin
        EI := Internal();
        EI.Title('a title');
        asserterror Error(EI);
        CheckObject('braced');
    end;
}
