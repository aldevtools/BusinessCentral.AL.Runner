/// Review of runner PR 13023, H1: only a later login sets the SingleInstance global.
codeunit 88700 "RV Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", OnAfterLogin, '', false, false)]
    local procedure L()
    var
        Memo: Codeunit "RV Memo";
        T: Text;
        N: Integer;
    begin
        if IsolatedStorage.Get('Count', T) then
            Evaluate(N, T);
        N += 1;
        IsolatedStorage.Set('Count', Format(N));
        if N >= 50 then
            Memo.Put('reached');
    end;
}

codeunit 88701 "RV Memo"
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
