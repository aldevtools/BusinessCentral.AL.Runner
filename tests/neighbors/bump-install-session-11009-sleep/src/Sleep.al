// The install routine calls Sleep, so its clock, and the stamps of its row, run ahead of the real clock. The test session
// logs in after the row and not after its own clock or the row the test inserts (assumption install-row-created-at).
table 52960 "NS Log"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Integer) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 52961 "NS Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var
        Row: Record "NS Log";
    begin
        Row."No." := 1;
        Row.Insert();
        Sleep(3000);
        Row."No." := 2;
        Row.Insert();
    end;
}

codeunit 52962 "NS Tests"
{
    Subtype = Test;

    local procedure LoginTime(): DateTime
    var
        Active: Record "Active Session";
    begin
        Active.SetRange("Session ID", SessionId());
        Active.FindFirst();
        exit(Active."Login Datetime");
    end;

    [Test]
    procedure Sleep_Login_NotAfterCurrentDateTime()
    begin
        if LoginTime() > CurrentDateTime() then
            Error('login after CurrentDateTime');
    end;

    [Test]
    procedure Sleep_Login_NotAfterARowTheTestInserts()
    var
        Row: Record "NS Log";
    begin
        Row."No." := 10;
        Row.Insert();
        Row.Get(10);
        if LoginTime() > Row.SystemCreatedAt then
            Error('login after the row the test inserted');
    end;

    [Test]
    procedure Sleep_Login_AfterTheInstallRows()
    var
        Row: Record "NS Log";
    begin
        Row.FindLast();
        if LoginTime() <= Row.SystemCreatedAt then
            Error('login not after the install rows');
    end;
}
