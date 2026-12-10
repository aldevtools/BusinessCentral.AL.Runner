// Neighbors of the test session's company open (al-runner, gap b of the install-session pin): the dependency apps'
// OnCompanyOpen subscribers run too when the session raises the login. An own OnAfterLogin subscriber reads
// "System Initialization".IsInProgress(), which makes the test codeunits Raise (login.rs `reads_microsofts_login`).
codeunit 50301 "TS Log"
{
    SingleInstance = true;

    var
        Events: Text;

    procedure Add(Name: Text)
    begin
        if Events <> '' then
            Events += ';';
        Events += Name;
    end;

    procedure Seen(): Text
    begin
        exit(Events);
    end;
}

codeunit 50302 "TS Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnAfterInitialization()
    var
        Log: Codeunit "TS Log";
        SystemInitialization: Codeunit "System Initialization";
    begin
        // The value of IsInProgress here is not asserted: it is the dependency app's own code that answers.
        if SystemInitialization.IsInProgress() then;
        Log.Add('OnAfterInitialization');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnCompanyOpen()
    var
        Log: Codeunit "TS Log";
    begin
        Log.Add('OnCompanyOpen');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure OnAfterLogin()
    var
        Log: Codeunit "TS Log";
        SystemInitialization: Codeunit "System Initialization";
    begin
        if SystemInitialization.IsInProgress() then;
        Log.Add('OnAfterLogin');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure OnCompanyOpenCompleted()
    var
        Log: Codeunit "TS Log";
    begin
        Log.Add('OnCompanyOpenCompleted');
    end;
}
