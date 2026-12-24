// al-runner issue 10271. The shapes of corpus PR 1945 (ModuleInfoEmpty.al) and their neighbors.
// Tests named Read_* end on BC with an error no AL code can catch.
codeunit 78620 "MI Helper"
{
    trigger OnRun()
    var
        Info: ModuleInfo;
    begin
        if NavApp.GetModuleInfo('{0D6F1E2A-0000-4000-8000-0000000000AB}', Info) then;
        if Info.Name() = '' then;
    end;
}

codeunit 78621 "MI Tests"
{
    Subtype = Test;

    var
        UnknownIdTok: Label '{0D6F1E2A-0000-4000-8000-0000000000AB}', Locked = true;

    [Test]
    procedure Read_Name()
    var
        Info: ModuleInfo;
    begin
        if NavApp.GetModuleInfo(UnknownIdTok, Info) then;
        if Info.Name() = '' then;
    end;

    [Test]
    procedure Read_Id()
    var
        Info: ModuleInfo;
    begin
        if NavApp.GetModuleInfo(UnknownIdTok, Info) then;
        if IsNullGuid(Info.Id()) then;
    end;

    [Test]
    procedure Read_Publisher()
    var
        Info: ModuleInfo;
    begin
        if NavApp.GetModuleInfo(UnknownIdTok, Info) then;
        if Info.Publisher() = '' then;
    end;

    [Test]
    procedure Read_AppVersion()
    var
        Info: ModuleInfo;
    begin
        if NavApp.GetModuleInfo(UnknownIdTok, Info) then;
        if Format(Info.AppVersion()) = '' then;
    end;

    [Test]
    procedure Read_DataVersion()
    var
        Info: ModuleInfo;
    begin
        if NavApp.GetModuleInfo(UnknownIdTok, Info) then;
        if Format(Info.DataVersion()) = '' then;
    end;

    [Test]
    procedure Read_PackageId()
    var
        Info: ModuleInfo;
    begin
        if NavApp.GetModuleInfo(UnknownIdTok, Info) then;
        if IsNullGuid(Info.PackageId()) then;
    end;

    [Test]
    procedure Read_Dependencies()
    var
        Info: ModuleInfo;
    begin
        if NavApp.GetModuleInfo(UnknownIdTok, Info) then;
        if Info.Dependencies().Count() = 0 then;
    end;

    [Test]
    procedure Read_FoundThenFailed()
    var
        Info: ModuleInfo;
    begin
        LookupFound(Info);
        if NavApp.GetModuleInfo(UnknownIdTok, Info) then;
        if Info.Name() = '' then;
    end;

    [Test]
    procedure Read_StatementFormInTryFunction()
    var
        Info: ModuleInfo;
    begin
        if TryStatementForm(Info) then;
        if Info.Name() = '' then;
    end;

    [Test]
    procedure Read_StatementFormUnderAssertError()
    var
        Info: ModuleInfo;
    begin
        asserterror NavApp.GetModuleInfo(UnknownIdTok, Info);
        if Info.Name() = '' then;
    end;

    [Test]
    procedure Read_Assigned()
    var
        Info: ModuleInfo;
        Other: ModuleInfo;
    begin
        if NavApp.GetModuleInfo(UnknownIdTok, Other) then;
        Info := Other;
        if Info.Name() = '' then;
    end;

    [Test]
    procedure Read_ByValue()
    var
        Info: ModuleInfo;
    begin
        if NavApp.GetModuleInfo(UnknownIdTok, Info) then;
        ReadByValue(Info);
    end;

    [Test]
    procedure Read_ByVar()
    var
        Info: ModuleInfo;
    begin
        if NavApp.GetModuleInfo(UnknownIdTok, Info) then;
        ReadByVar(Info);
    end;

    [Test]
    procedure Read_UnderAssertError()
    begin
        asserterror ReadAfterFailed();
    end;

    [Test]
    procedure Read_UnderCodeunitRun()
    begin
        if Codeunit.Run(Codeunit::"MI Helper") then;
    end;

    [Test]
    procedure Read_UnderTryFunction()
    begin
        if TryRead() then;
    end;

    [Test]
    procedure NoRead_AssignAndPass()
    var
        Info: ModuleInfo;
        Other: ModuleInfo;
    begin
        if NavApp.GetModuleInfo(UnknownIdTok, Info) then;
        Other := Info;
        NoReadByValue(Info);
        NoReadByVar(Other);
    end;

    [Test]
    procedure NoRead_ClearThenRead()
    var
        Info: ModuleInfo;
    begin
        if NavApp.GetModuleInfo(UnknownIdTok, Info) then;
        Clear(Info);
        ExpectEmpty(Info);
    end;

    [Test]
    procedure NoRead_AssignedNeverFilled()
    var
        Info: ModuleInfo;
        Other: ModuleInfo;
    begin
        if NavApp.GetModuleInfo(UnknownIdTok, Info) then;
        Info := Other;
        ExpectEmpty(Info);
    end;

    [Test]
    procedure NoRead_NeverAssigned()
    var
        Info: ModuleInfo;
    begin
        ExpectEmpty(Info);
    end;

    [Test]
    procedure NoRead_LookupFoundAfterFailed()
    var
        Info: ModuleInfo;
    begin
        if NavApp.GetModuleInfo(UnknownIdTok, Info) then;
        LookupFound(Info);
        if Info.Name() = '' then
            Error('the found module has no name');
    end;

    [Test]
    procedure NoRead_AssignFoundAfterFailed()
    var
        Info: ModuleInfo;
        Found: ModuleInfo;
    begin
        if NavApp.GetModuleInfo(UnknownIdTok, Info) then;
        LookupFound(Found);
        Info := Found;
        if Info.Name() = '' then
            Error('the found module has no name');
    end;

    [Test]
    procedure NoRead_FailedReturnsFalse()
    var
        Info: ModuleInfo;
    begin
        LookupFound(Info);
        if NavApp.GetModuleInfo(UnknownIdTok, Info) then
            Error('true');
    end;

    local procedure LookupFound(var Info: ModuleInfo)
    var
        Current: ModuleInfo;
    begin
        NavApp.GetCurrentModuleInfo(Current);
        if not NavApp.GetModuleInfo(Current.Id(), Info) then
            Error('lookup of the current app failed');
    end;

    local procedure ExpectEmpty(Info: ModuleInfo)
    begin
        if (Info.Name() <> '') or not IsNullGuid(Info.Id()) then
            Error('not empty');
    end;

    [TryFunction]
    local procedure TryStatementForm(var Info: ModuleInfo)
    begin
        NavApp.GetModuleInfo(UnknownIdTok, Info);
    end;

    [TryFunction]
    local procedure TryRead()
    begin
        ReadAfterFailed();
    end;

    local procedure ReadAfterFailed()
    var
        Info: ModuleInfo;
    begin
        if NavApp.GetModuleInfo(UnknownIdTok, Info) then;
        if Info.Name() = '' then;
    end;

    local procedure NoReadByValue(Info: ModuleInfo)
    begin
    end;

    local procedure NoReadByVar(var Info: ModuleInfo)
    begin
    end;

    local procedure ReadByValue(Info: ModuleInfo)
    begin
        if Info.Name() = '' then;
    end;

    local procedure ReadByVar(var Info: ModuleInfo)
    begin
        if Info.Name() = '' then;
    end;
}
