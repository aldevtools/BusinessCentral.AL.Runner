/// Review of runner PR 13023: a login that counts a row and keeps what the count says in a SingleInstance global.
codeunit 88700 "RV Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", OnAfterLogin, '', false, false)]
    local procedure L()
    var
        RowMemo: Codeunit "RV Row Memo";
        Cnt: Record "RV Count";
    begin
        IsolatedStorage.Set('Stage', 'login');
        if not Cnt.Get('C') then begin
            Cnt.K := 'C';
            Cnt.Insert();
        end;
        Cnt.V += 1;
        Cnt.Modify();
        if Cnt.V >= 50 then
            RowMemo.Put('many')
        else
            RowMemo.Put('few');
    end;
}

table 88700 "RV Count"
{
    fields
    {
        field(1; K; Code[10]) { }
        field(2; V; Integer) { }
    }
}

codeunit 88702 "RV Row Memo"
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
