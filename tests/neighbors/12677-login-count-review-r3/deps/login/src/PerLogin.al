/// Values a login makes from what tells its session apart from the others: the session id, the time, a Guid, a row, the
/// client.
table 88646 "LCR Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Logins; Integer) { }
    }
}

codeunit 88647 "LCR Per Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure StoresPerLogin()
    var
        CountRow: Record "LCR Row";
        Api: Codeunit "LCR Api";
        Now: Text;
    begin
        if Api.Value('LastSession') <> Format(SessionId()) then
            Api.Put('Sessions', Format(Api.Number('Sessions') + 1));
        Api.Put('LastSession', Format(SessionId()));
        if not Api.Has('FirstSession') then
            Api.Put('FirstSession', Format(SessionId()));
        Append('S' + Format(SessionId()));

        Now := Format(CurrentDateTime(), 0, 9);
        if not Api.Has('FirstTime') then
            Api.Put('FirstTime', Now);
        if CopyStr(Api.Value('LastTime'), 1, 10) <> CopyStr(Now, 1, 10) then
            Api.Put('Days', Format(Api.Number('Days') + 1));
        Api.Put('LastTime', Now);

        if not Api.Has('FirstGuid') then
            Api.Put('FirstGuid', Format(CreateGuid()));

        if not CountRow.Get(1) then begin
            CountRow."Entry No." := 1;
            CountRow.Insert();
        end;
        CountRow.Logins += 1;
        CountRow.Modify();
        Api.Put('Rows', Format(CountRow.Logins));
        if not Api.Has('FirstStamp') then
            Api.Put('FirstStamp', Format(CountRow.SystemCreatedAt, 0, 9));

        if GuiAllowed() then
            Api.Put('Gui', 'yes')
        else
            Api.Put('NoGui', 'yes');
    end;

    local procedure Append(KeyName: Text)
    var
        Api: Codeunit "LCR Api";
    begin
        if Api.Has(KeyName) then
            Api.Put(KeyName, Api.Value(KeyName) + 'x')
        else
            Api.Put(KeyName, 'x');
    end;
}
