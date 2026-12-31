// A partner login subscriber binds a manual subscriber twice in one step. Nothing raises to it during the login, so only
// the second BindSubscription sees the binding before it is kept.
codeunit 60902 "LMD Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"LMD Holder", 'OnProbe', '', false, false)]
    local procedure OnProbe()
    begin
    end;
}

codeunit 60903 "LMD Holder"
{
    SingleInstance = true;

    var
        Subs: array[1] of Codeunit "LMD Sub";
        Second: Boolean;

    procedure BindTwice()
    begin
        BindSubscription(Subs[1]);
        Second := BindSubscription(Subs[1]);
    end;

    procedure SecondBound(): Boolean
    begin
        exit(Second);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnProbe()
    begin
    end;
}

codeunit 60904 "LMD Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure OnAfterLogin()
    var
        Holder: Codeunit "LMD Holder";
    begin
        Holder.BindTwice();
    end;
}
