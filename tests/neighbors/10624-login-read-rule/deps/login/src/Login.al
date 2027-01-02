/// Runner issue 10624: a login subscriber that writes isolated storage behind calls the runner cannot compare over several
/// logins (the execution context, the DotNet members below Feature Telemetry).
codeunit 88700 "LRR Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", OnAfterLogin, '', false, false)]
    local procedure WriteAtLogin()
    var
        LogRow: Record "LRR Log";
        ClientTypes: Codeunit "Client Type Management";
        Telemetry: Codeunit "Feature Telemetry";
        Day: Text;
        Stored: Text;
    begin
        IsolatedStorage.Set('LrrSeen', 'login ' + Format(SessionId()), DataScope::Module);
        if not GuiAllowed() then begin
            LogRow."Entry" := 'NO CLIENT';
            if LogRow.Insert() then;
            exit;
        end;
        if Session.GetExecutionContext() <> ExecutionContext::Normal then
            exit;
        if ClientTypes.GetCurrentClientType() = ClientType::Background then
            exit;
        IsolatedStorage.Set('LrrModule', 'login ' + Format(SessionId()), DataScope::Module);
        IsolatedStorage.Set('LrrCompany', 'login ' + Format(SessionId()), DataScope::Company);
        IsolatedStorage.Set('LrrCompanyUser', 'login ' + Format(SessionId()), DataScope::CompanyAndUser);
        IsolatedStorage.Set('LrrUser', 'login ' + Format(SessionId()), DataScope::User);
        Day := Format(Today(), 0, 9);
        if IsolatedStorage.Get('LrrDay', DataScope::User, Stored) then;
        if Stored <> Day then
            IsolatedStorage.Set('LrrDay', Day, DataScope::User);
        Commit();
        Telemetry.LogUsage('LRR01', 'LRR feature', 'LRR sign-in');
    end;
}

table 88700 "LRR Log"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry"; Code[20]) { }
    }
    keys
    {
        key(PK; "Entry") { }
    }
}

table 88701 "LRR Other"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry"; Code[20]) { }
    }
    keys
    {
        key(PK; "Entry") { }
    }
}

codeunit 88701 "LRR Api"
{
    procedure Read(KeyName: Text; Scope: DataScope) Value: Text
    begin
        if not IsolatedStorage.Get(KeyName, Scope, Value) then
            Value := '<none>';
    end;

    procedure Has(KeyName: Text; Scope: DataScope): Boolean
    begin
        exit(IsolatedStorage.Contains(KeyName, Scope));
    end;

    procedure Remove(KeyName: Text; Scope: DataScope): Boolean
    begin
        exit(IsolatedStorage.Delete(KeyName, Scope));
    end;

    procedure Write(KeyName: Text; Value: Text; Scope: DataScope)
    begin
        IsolatedStorage.Set(KeyName, Value, Scope);
    end;
}
