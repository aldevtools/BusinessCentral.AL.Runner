// Review round 1 of the xRec chains (al-runner issue 6924): B_SubscriberInDependencyApp keeps main's answer.
codeunit 54960 "NWS Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NWS Log";

    [Test]
    procedure B_SubscriberInDependencyApp()
    var
        C: Record Customer;
    begin
        Log.Reset();
        C.SetFilter("No.", 'XWS*');
        C.DeleteAll(false);
        C.Init();
        C."No." := 'XWS1';
        C.Name := 'OLDN';
        C."VAT Registration No." := 'OLDVAT';
        C.Insert(false);
        Clear(C);
        C.Get('XWS1');
        Log.SetMode('b');
        C.Validate("VAT Registration No.", 'NEWVAT');
        Log.SetMode('');
        if Log.Count() = 0 then
            Error('the chain did not run');
    end;

    // A control that passes on both binaries, so the app is compared: the subscriber does nothing while the mode is empty.
    [Test]
    procedure Control_ValidateWithoutChain()
    var
        C: Record Customer;
    begin
        Log.Reset();
        C.Init();
        C."No." := 'XWS2';
        C.Validate("VAT Registration No.", 'NEWVAT');
        if C."VAT Registration No." <> 'NEWVAT' then
            Error('Validate did not assign');
    end;
}
