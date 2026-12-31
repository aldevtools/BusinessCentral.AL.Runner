// The other shapes of a manual binding that a login leaves. Each subscriber answers only its own shape.
codeunit 60908 "LMB Shape Publisher"
{
    procedure Raise(Shape: Text) Hits: Text
    begin
        OnShape(Shape, Hits);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnShape(Shape: Text; var Hits: Text)
    begin
    end;
}

codeunit 60909 "LMB Shape Sub"
{
    EventSubscriberInstance = Manual;

    var
        MyShape: Text;
        MyName: Text;
        Calls: Integer;

    procedure Init(NewShape: Text; NewName: Text)
    begin
        MyShape := NewShape;
        MyName := NewName;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"LMB Shape Publisher", 'OnShape', '', false, false)]
    local procedure OnShape(Shape: Text; var Hits: Text)
    begin
        if Shape <> MyShape then
            exit;
        Calls += 1;
        Hits += MyName + Format(Calls) + ';';
    end;
}

codeunit 60910 "LMB Single Sub"
{
    EventSubscriberInstance = Manual;
    SingleInstance = true;

    var
        Calls: Integer;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"LMB Shape Publisher", 'OnShape', '', false, false)]
    local procedure OnShape(Shape: Text; var Hits: Text)
    begin
        if Shape <> 'single' then
            exit;
        Calls += 1;
        Hits += 'single' + Format(Calls) + ';';
    end;
}

// Not SingleInstance: the SingleInstance codeunit below reaches the subscriber through it.
codeunit 60911 "LMB Middle"
{
    var
        Sub: Codeunit "LMB Shape Sub";

    procedure Bind()
    begin
        Sub.Init('deep', 'deep');
        BindSubscription(Sub);
    end;
}

codeunit 60912 "LMB Shape Holder"
{
    SingleInstance = true;

    var
        Changed: Codeunit "LMB Shape Sub";
        Twins: array[2] of Codeunit "LMB Shape Sub";
        Middle: Codeunit "LMB Middle";
        OtherSub: Codeunit "LMB Other Sub";

    // No raise here: a call during the login flags every test of the app (../partner-login-manual-binding-review-r2).
    procedure Bind()
    begin
        Changed.Init('changed', 'login');
        BindSubscription(Changed);
        Twins[2].Init('twins', 'second');
        Twins[1].Init('twins', 'first');
        BindSubscription(Twins[1]);
        BindSubscription(Twins[2]);
        Middle.Bind();
        BindSubscription(OtherSub);
    end;
}
