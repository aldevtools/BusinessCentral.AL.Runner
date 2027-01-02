/// Review of runner PR 13023, H2: a login that changes only storage, and install code of a later app that reads it.
codeunit 88700 "RV Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", OnAfterLogin, '', false, false)]
    local procedure L()
    var
        T: Text;
        N: Integer;
    begin
        if IsolatedStorage.Get('Count', T) then
            Evaluate(N, T);
        N += 1;
        IsolatedStorage.Set('Count', Format(N));
    end;
}

codeunit 88703 "RV Api"
{
    procedure Parity(): Text
    var
        T: Text;
        N: Integer;
    begin
        if IsolatedStorage.Get('Count', T) then
            Evaluate(N, T);
        if N mod 2 = 0 then
            exit('even');
        exit('odd');
    end;
}
