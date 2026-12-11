// One test per row of the session fact's neighbor table. The tests run in this order and share the login's binding: the
// first two leave it as the login left it, the third unbinds it, the fourth binds a new instance after that.
codeunit 52910 "NLB Login Binding Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NLB Own Log";

    local procedure Expect(Events: Text; Want: Text; What: Text)
    begin
        if Events <> Want then
            Error('%1: %2', What, Events);
    end;

    // The binding the login left is live, nothing else (the pin's session, CaptionClassOwnArea.al:587-633).
    [Test]
    procedure A_LoginBindingLive()
    var
        Row: Record "NLB Literal Row A";
        Card: TestPage "NLB Literal Card A";
    begin
        Row.Id := 1;
        Row.Insert();
        Log.Take();
        Card.OpenEdit();
        Expect(Log.Take(), '(CCAOCLA|2,1|s)(CCAOCMA|2,1|s)', 'open');
        Expect(Card."Dimension 1".Caption(), 'R[2,1]', 'first read');
        Expect(Card."Dimension 1".Caption(), 'R[2,1]', 'second read');
        Expect(Log.Take(), 'none', 'reads');
        Card.Close();
    end;


    // The test binds a manual subscriber of its own besides the login's: not the pin's session.
    [Test]
    procedure B_OwnBindingBesideLogin()
    var
        Own: Codeunit "NLB Own Subscriber";
        Row: Record "NLB Literal Row B";
        Card: TestPage "NLB Literal Card B";
    begin
        BindSubscription(Own);
        Row.Id := 1;
        Row.Insert();
        Log.Take();
        Card.OpenEdit();
        Expect(Log.Take(), '(CCAOCLB|2,1|s)(CCAOCMB|2,1|s)', 'open');
        Expect(Card."Dimension 1".Caption(), 'R[2,1]', 'first read');
        Expect(Card."Dimension 1".Caption(), 'R[2,1]', 'second read');
        Expect(Log.Take(), 'none', 'reads');
        Card.Close();
    end;


    // The test unbinds the login's binding: no live binding (main's session fact).
    [Test]
    procedure C_LoginBindingUnbound()
    var
        Binder: Codeunit "NLB Login Binder";
        Row: Record "NLB Literal Row C";
        Card: TestPage "NLB Literal Card C";
    begin
        Binder.UnbindHeld();
        Row.Id := 1;
        Row.Insert();
        Log.Take();
        Card.OpenEdit();
        Expect(Log.Take(), '(CCAOCLC|2,1|s)(CCAOCMC|2,1|s)', 'open');
        Expect(Card."Dimension 1".Caption(), 'R[2,1]', 'first read');
        Expect(Card."Dimension 1".Caption(), 'R[2,1]', 'second read');
        Expect(Log.Take(), 'none', 'reads');
        Card.Close();
    end;


    // The login's binding is gone and the test binds another instance of the same codeunit: not the pin's session.
    [Test]
    procedure D_OtherInstanceOfLoginSubscriber()
    var
        Other: Codeunit "NLB Held Subscriber";
        Row: Record "NLB Literal Row D";
        Card: TestPage "NLB Literal Card D";
    begin
        BindSubscription(Other);
        Row.Id := 1;
        Row.Insert();
        Log.Take();
        Card.OpenEdit();
        Expect(Log.Take(), '(CCAOCLD|2,1|s)(CCAOCMD|2,1|s)', 'open');
        Expect(Card."Dimension 1".Caption(), 'R[2,1]', 'first read');
        Expect(Card."Dimension 1".Caption(), 'R[2,1]', 'second read');
        Expect(Log.Take(), 'none', 'reads');
        Card.Close();
    end;

    // The test unbinds the login's binding and frees its instance, then binds a new instance of the same codeunit, which may
    // take the freed instance's address: the test's own binding, not the pin's session.
    [Test]
    procedure E_RebindAfterUnbindAndClear()
    var
        Binder: Codeunit "NLB Login Binder";
        Other: Codeunit "NLB Held Subscriber";
        Row: Record "NLB Literal Row E";
        Card: TestPage "NLB Literal Card E";
    begin
        Binder.UnbindAndClearHeld();
        BindSubscription(Other);
        Row.Id := 1;
        Row.Insert();
        Log.Take();
        Card.OpenEdit();
        Expect(Log.Take(), '(CCAOCLE|2,1|s)(CCAOCME|2,1|s)', 'open');
        Expect(Card."Dimension 1".Caption(), 'R[2,1]', 'first read');
        Expect(Card."Dimension 1".Caption(), 'R[2,1]', 'second read');
        Expect(Log.Take(), 'none', 'reads');
        Card.Close();
    end;
}
