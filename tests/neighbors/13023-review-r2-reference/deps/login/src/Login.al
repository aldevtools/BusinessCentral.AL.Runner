/// Review of runner PR 13023, round 2, H1: only a later login changes what a SingleInstance codeunit holds by a reference.
/// Each route alone: partner_login_read_rule.rs, a_login_that_reaches_a_single_instance_codeunit_with_state.
codeunit 88700 "RV Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", OnAfterLogin, '', false, false)]
    local procedure L()
    var
        Memo: Codeunit "RV Memo";
        Counter: Codeunit "RV Counter";
        Items: List of [Text];
        T: Text;
        N: Integer;
    begin
        if IsolatedStorage.Get('Count', T) then
            Evaluate(N, T);
        N += 1;
        IsolatedStorage.Set('Count', Format(N));
        if N < 50 then
            exit;
        Memo.Nested();
        Counter := Memo.GetCounter();
        Counter.Inc();
        Items := Memo.GetItems();
        Items.Add('x');
    end;
}

codeunit 88701 "RV Memo"
{
    SingleInstance = true;

    var
        Counter: Codeunit "RV Counter";
        Items: List of [Text];

    procedure Nested()
    begin
        Counter.Inc();
    end;

    procedure GetCounter(): Codeunit "RV Counter"
    begin
        exit(Counter);
    end;

    procedure GetItems(): List of [Text]
    begin
        exit(Items);
    end;
}

codeunit 88702 "RV Counter"
{
    var
        N: Integer;

    procedure Inc()
    begin
        N += 1;
    end;

    procedure Value(): Integer
    begin
        exit(N);
    end;
}
