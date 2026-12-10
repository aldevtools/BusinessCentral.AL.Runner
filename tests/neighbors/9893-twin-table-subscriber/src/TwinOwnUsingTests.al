namespace Neighbor.Alpha;

using Neighbor.Beta;

/// A file of one twin's namespace with a `using` of the other twin's namespace: not measured for tables, the insert stays refused as on main.
codeunit 50153 "Twin Own Using Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    EventSubscriberInstance = Manual;

    var
        Log: Text;

    [Test]
    procedure InsertOwnNamespaceTwinWithUsingOfTheOther()
    var
        Row: Record Neighbor.Alpha."Shared Row";
    begin
        Row.DeleteAll();
        Log := '';
        BindSubscription(this);
        Row.K := 1;
        Row.Insert();
        UnbindSubscription(this);
        if Log <> 'hit;' then
            Error('log: %1', Log);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Shared Row", OnAfterInsertEvent, '', false, false)]
    local procedure OnInsert()
    begin
        Log += 'hit;';
    end;
}
