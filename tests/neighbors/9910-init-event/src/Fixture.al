// al-runner issue 9910: subscribers of "System Initialization".OnAfterInitialization in the test session.
// "IE Log" notes each login-time event an automatic subscriber sees. "IE Counter" is the issue's shape.
codeunit 50150 "IE Log"
{
    SingleInstance = true;

    var
        Calls: Text;
        SkipCount: Integer;

    procedure Add(Name: Text)
    begin
        Calls += Name + ';';
    end;

    procedure AddSkip()
    begin
        SkipCount += 1;
    end;

    procedure Skips(): Integer
    begin
        exit(SkipCount);
    end;

    procedure AsText(): Text
    begin
        exit(Calls);
    end;

    procedure CountOf(Name: Text): Integer
    var
        Part: Text;
        N: Integer;
    begin
        foreach Part in Calls.Split(';') do
            if Part = Name then
                N += 1;
        exit(N);
    end;
}

codeunit 50151 "IE Subs"
{
    var
        Log: Codeunit "IE Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure AfterInitialization()
    begin
        Log.Add('Init');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure AfterLogin()
    begin
        Log.Add('Login');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    begin
        Log.Add('CompanyOpen');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure CompanyOpenCompleted()
    begin
        Log.Add('CompanyOpenCompleted');
    end;
}

codeunit 50152 "IE Skip Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', true, true)]
    local procedure AfterInitializationSkip()
    var
        Log: Codeunit "IE Log";
    begin
        Log.AddSkip();
    end;
}

codeunit 50153 "IE Counter"
{
    SingleInstance = true;

    var
        Raised: Integer;

    procedure Count(): Integer
    begin
        exit(Raised);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnAfterInitialization()
    begin
        Raised += 1;
    end;
}

codeunit 50154 "IE Manual Subs"
{
    EventSubscriberInstance = Manual;

    var
        Raised: Integer;

    procedure Count(): Integer
    begin
        exit(Raised);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure ManualInit()
    begin
        Raised += 1;
    end;
}
