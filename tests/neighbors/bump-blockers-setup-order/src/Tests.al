// Apps A, B (depends on A), D (depends on A) and M (depends on B), each with a higher codeunit id than the apps that depend on it.
codeunit 50150 "NBO Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Order(EventName: Text): Text
    var
        Log: Record "NBO Log";
        Result: Text;
    begin
        if Log.FindSet() then
            repeat
                if Log.E.StartsWith(EventName) then
                    Result += CopyStr(Log.E, StrLen(EventName) + 2) + ';';
            until Log.Next() = 0;
        exit(Result);
    end;

    [Test]
    procedure Reads_The_Order_Of_OnCompanyOpen()
    begin
        if Order('open') <> 'a;d;b;m;' then
            Error(Order('open'));
    end;

    [Test]
    procedure Reads_The_Order_Of_OnCompanyOpenCompleted()
    begin
        if Order('completed') <> 'a;m;' then
            Error(Order('completed'));
    end;

    [Test]
    procedure Reads_Nothing_The_Open_Wrote()
    begin
    end;
}
