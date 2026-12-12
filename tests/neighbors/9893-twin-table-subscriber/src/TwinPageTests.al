namespace Neighbor.Alpha;

/// Page twins are not picked: the open of either twin page refuses.
codeunit 50153 "Twin Page Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    EventSubscriberInstance = Manual;

    var
        Log: Text;

    [Test]
    procedure OpenOwnNamespaceTwinPage()
    var
        View: TestPage Neighbor.Alpha."Shared View";
    begin
        BindSubscription(this);
        View.OpenView();
        View.Close();
        UnbindSubscription(this);
    end;

    [EventSubscriber(ObjectType::Page, Page::"Shared View", OnOpenPageEvent, '', false, false)]
    local procedure OnOpen()
    begin
        Log += 'open;';
    end;
}
