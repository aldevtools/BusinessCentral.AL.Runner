table 58300 "ARS Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 58301 "ARS Other"
{
    DataClassification = SystemMetadata;
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

// Install code that writes ARS Row and is then refused (ADR-083 decision 2): `Evaluate` of `1D` into a Date is not pinned.
codeunit 58300 "ARS Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "ARS Row";
        D: Date;
    begin
        Row.Code := 'INST';
        Row.Insert();
        Evaluate(D, '1D');
    end;
}

table 58302 "ARS Later"
{
    DataClassification = SystemMetadata;
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

// Install code that runs after the refused install code and writes a table of its own (ADR-083 decision 2).
codeunit 58301 "ARS Install Later"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Later: Record "ARS Later";
    begin
        Later.Code := 'LATER';
        Later.Insert();
    end;
}

codeunit 58302 "ARS Publisher"
{
    procedure Raise()
    begin
        OnRaised();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaised()
    begin
    end;
}

// A manual subscriber that is SingleInstance: a binding of it a failed test leaves alive is not one a later failure trusts.
codeunit 58303 "ARS Manual Sub"
{
    EventSubscriberInstance = Manual;
    SingleInstance = true;

    var
        Calls: Integer;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"ARS Publisher", 'OnRaised', '', false, false)]
    local procedure OnRaised()
    begin
        Calls += 1;
    end;

    procedure CallCount(): Integer
    begin
        exit(Calls);
    end;
}
