table 52800 "NM Guarded Row" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { AutoIncrement = true; } } keys { key(PK; "No.") { Clustered = true; } } }
table 52801 "NM Soap Row" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { AutoIncrement = true; } } keys { key(PK; "No.") { Clustered = true; } } }
table 52802 "NM UnguardedWrites Row" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { AutoIncrement = true; } } keys { key(PK; "No.") { Clustered = true; } } }
table 52803 "NM WebOnly Row" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { AutoIncrement = true; } } keys { key(PK; "No.") { Clustered = true; } } }
table 52804 "NM AfterOther Row" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { AutoIncrement = true; } } keys { key(PK; "No.") { Clustered = true; } } }
table 52805 "NM Late Row" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { AutoIncrement = true; } } keys { key(PK; "No.") { Clustered = true; } } }

// Subscribers of the app under test to OnAfterLogin. BC raises it in each company of the install session, whose client is
// SOAP (corpus:"LT IS Install Session Tests" facts client=SOAP), so only the first one leaves at once.
codeunit 52810 "NM Login Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure GuardedExit()
    var
        Row: Record "NM Guarded Row";
    begin
        if CurrentClientType() <> ClientType::Web then
            exit;
        Row.Insert();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure SoapExit()
    var
        Row: Record "NM Soap Row";
    begin
        if CurrentClientType() = ClientType::SOAP then
            exit;
        Row.Insert();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Unguarded()
    var
        Row: Record "NM UnguardedWrites Row";
    begin
        Row.Insert();
    end;

    // The condition is false for a SOAP client: the subscriber writes in the install session.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure WebExit()
    var
        Row: Record "NM WebOnly Row";
    begin
        if CurrentClientType() = ClientType::Web then
            exit;
        Row.Insert();
    end;

    // The guard is not the first statement.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure GuardAfterWrite()
    var
        Row: Record "NM AfterOther Row";
    begin
        Row.Insert();
        if CurrentClientType() <> ClientType::Web then
            exit;
    end;

    // The guard leaves with more than an exit.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure GuardWithWriteInBranch()
    var
        Row: Record "NM Late Row";
    begin
        if CurrentClientType() <> ClientType::Web then begin
            Row.Insert();
            exit;
        end;
    end;
}

codeunit 52811 "NM Tests"
{
    Subtype = Test;

    [Test]
    procedure GuardedExit_OtherCompany()
    var
        Row: Record "NM Guarded Row";
    begin
        Row.ChangeCompany('NM Other Co');
        Row.Insert();
    end;

    [Test]
    procedure SoapExit_OtherCompany()
    var
        Row: Record "NM Soap Row";
    begin
        Row.ChangeCompany('NM Other Co');
        Row.Insert();
    end;

    [Test]
    procedure Unguarded_OtherCompany()
    var
        Row: Record "NM UnguardedWrites Row";
    begin
        Row.ChangeCompany('NM Other Co');
        Row.Insert();
    end;

    [Test]
    procedure WebExit_OtherCompany()
    var
        Row: Record "NM WebOnly Row";
    begin
        Row.ChangeCompany('NM Other Co');
        Row.Insert();
    end;

    [Test]
    procedure GuardAfterWrite_OtherCompany()
    var
        Row: Record "NM AfterOther Row";
    begin
        Row.ChangeCompany('NM Other Co');
        Row.Insert();
    end;

    [Test]
    procedure GuardWithWriteInBranch_OtherCompany()
    var
        Row: Record "NM Late Row";
    begin
        Row.ChangeCompany('NM Other Co');
        Row.Insert();
    end;
}
