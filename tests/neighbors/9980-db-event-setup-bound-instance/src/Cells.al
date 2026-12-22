// Cell 5: the setup subscriber is a manual subscriber that a SingleInstance codeunit binds when the session opens the
// company. The writer's OnRun gets that bound instance and sets its global, so BC asks the setup with the changed
// value (insert enabled). A scratch session asks with the start value: its answer is not the writer's.

codeunit 60023 "BI Bound Setup"
{
    EventSubscriberInstance = Manual;

    var
        Enabled: Boolean;

    procedure Enable()
    begin
        Enabled := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"BI Asked Row" then
            OnDatabaseInsert := Enabled;
    end;
}

codeunit 60024 "BI Holder"
{
    SingleInstance = true;

    var
        Bound: Codeunit "BI Bound Setup";
        IsBound: Boolean;

    procedure BindIt()
    begin
        if not IsBound then
            IsBound := BindSubscription(Bound);
    end;

    procedure GetBound(var X: Codeunit "BI Bound Setup")
    begin
        X := Bound;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure AtLogin()
    begin
        BindIt();
    end;
}
