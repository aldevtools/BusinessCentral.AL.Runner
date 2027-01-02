/// Review of runner PR 13023, round 2, H2: a later login validates a field, and a subscriber of the validate event sets a
/// SingleInstance global. Each event and table alone: partner_login_read_rule.rs, a_login_whose_statements_set_off_other_code.
codeunit 88700 "RV Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", OnAfterLogin, '', false, false)]
    local procedure L()
    var
        Row: Record "RV Row";
        TempRow: Record "RV Row" temporary;
        UserSetup: Record "User Setup";
        T: Text;
        N: Integer;
    begin
        if IsolatedStorage.Get('Count', T) then
            Evaluate(N, T);
        N += 1;
        IsolatedStorage.Set('Count', Format(N));
        if N < 50 then
            exit;
        Row.Validate(V, 1);
        TempRow.Validate(V, 1);
        UserSetup.Validate("Allow Posting From", Today());
    end;
}

table 88701 "RV Row"
{
    fields
    {
        field(1; K; Code[10]) { }
        field(2; V; Integer) { }
    }
}

codeunit 88702 "RV Hears"
{
    [EventSubscriber(ObjectType::Table, Database::"RV Row", OnBeforeValidateEvent, V, false, false)]
    local procedure Before()
    var
        Memo: Codeunit "RV Memo";
    begin
        Memo.Put('before');
    end;

    [EventSubscriber(ObjectType::Table, Database::"RV Row", OnAfterValidateEvent, V, false, false)]
    local procedure After()
    var
        Memo: Codeunit "RV Memo";
    begin
        Memo.Put('after');
    end;

    [EventSubscriber(ObjectType::Table, Database::"User Setup", OnAfterValidateEvent, "Allow Posting From", false, false)]
    local procedure AfterMicrosoft()
    var
        Memo: Codeunit "RV Memo";
    begin
        Memo.Put('microsoft');
    end;
}

codeunit 88703 "RV Memo"
{
    SingleInstance = true;

    var
        V: Text;

    procedure Put(X: Text)
    begin
        V := X;
    end;

    procedure Take(): Text
    begin
        exit(V);
    end;
}
