namespace Neighbor.Alpha;

/// A system event other than the insert event, no cell measures, keeps main's refusal. The test does not differ from main, so it
/// has no row.
codeunit 50159 "Twin Table Refused Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    EventSubscriberInstance = Manual;

    [Test]
    procedure ModifyEventOfTwin()
    var
        Row: Record Neighbor.Alpha."Shared Wide";
    begin
        BindSubscription(this);
        Row.K := 2;
        Row.Insert();
        Row.Modify(true);
        UnbindSubscription(this);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Shared Wide", OnAfterModifyEvent, '', false, false)]
    local procedure OnModify()
    begin
    end;
}
