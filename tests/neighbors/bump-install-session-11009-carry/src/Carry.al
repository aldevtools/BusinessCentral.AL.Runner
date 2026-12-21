// Two test codeunits under Disabled isolation: the first writes a row and keeps its login, the second reads both. The
// second sees the login its install gave, and the row of the first is not before it.
table 52980 "NC Carry"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Integer) { } field(2; Login; DateTime) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 52981 "NC Disabled A"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Disabled_A_StoresLogin()
    var
        Active: Record "Active Session";
        Carry: Record "NC Carry";
    begin
        Active.SetRange("Session ID", SessionId());
        Active.FindFirst();
        Carry."No." := 1;
        Carry.Login := Active."Login Datetime";
        Carry.Insert();
        Commit();
    end;
}

codeunit 52982 "NC Disabled B"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Disabled_B_SameLoginAndNotBeforeTheRowOfA()
    var
        Active: Record "Active Session";
        Carry: Record "NC Carry";
    begin
        Active.SetRange("Session ID", SessionId());
        Active.FindFirst();
        Carry.Get(1);
        if Carry.Login <> Active."Login Datetime" then
            Error('another login than the first codeunit saw');
        if Carry.SystemCreatedAt < Active."Login Datetime" then
            Error('row of the first codeunit before the login');
    end;
}

table 52983 "NK Log"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Integer) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 52984 "NK Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var
        Row: Record "NK Log";
    begin
        Row."No." := 1;
        Row.Insert();
    end;
}
