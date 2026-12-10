// A dependency app whose Company Triggers subscriber writes a row each time a session opens the company.
table 59999 "LR Login Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 59999 "LR Login Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure AtLogin()
    var
        Login: Record "LR Login Row";
    begin
        if Login.Get('LOGIN') then
            exit;
        Login.K := 'LOGIN';
        Login.Insert();
    end;
}
