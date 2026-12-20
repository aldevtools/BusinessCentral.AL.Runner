// What a login start serves to a session of another test codeunit (ADR-073 amendment 2026-12-19): the state the login code
// leaves in a SingleInstance codeunit, as every test codeunit of the app sees it after the company opens.
// Three test codeunits: two of one isolation (one login start between them), one under another isolation (its own key).
table 50300 "NR Row"
{
    fields { field(1; "No."; Integer) { } field(2; Note; Text[50]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 50300 "NR Login"
{
    SingleInstance = true;

    var
        Raised: Integer;
        Stored: Text;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure OnOpen()
    begin
        Raised += 1;
        Stored := 'login ' + Format(Raised);
    end;

    procedure RaisedCount(): Integer
    begin
        exit(Raised);
    end;

    procedure StoredText(): Text
    begin
        exit(Stored);
    end;
}

codeunit 50301 "NR Assert"
{
    procedure Equal(Expected: Text; Actual: Text; What: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;
}
