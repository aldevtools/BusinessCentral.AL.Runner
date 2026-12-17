// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-al-operators
// Scope: Cloud. No application dependency.
// Each test checks the subscriber result and the explicitly grouped equivalent.
enum 69981 "IP Choice"
{
    Extensible = true;
    value(0; " ") { }
    value(1; Selected) { }
}

// local object: the publisher carries an integer field through a table event.
table 69981 "IP Source"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Target ID"; Integer) { }
        field(2; Matched; Boolean) { }
        field(3; Visited; Boolean) { }
    }
    keys { key(PK; "Target ID") { Clustered = true; } }

    procedure EvaluateTarget()
    var
        Ref: RecordRef;
    begin
        OnCheckTarget(Rec, Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnCheckTarget(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
    end;
}

// local object: the compared enum field is supplied by a table extension.
tableextension 69981 "IP Choice Field" extends "IP Source"
{
    fields
    {
        field(69981; Choice; Enum "IP Choice") { DataClassification = SystemMetadata; }
    }
}

// local object: the first table ID in the set.
table 69982 "IP First"
{
    DataClassification = SystemMetadata;
    fields { field(1; Entry; Integer) { } }
    keys { key(PK; Entry) { Clustered = true; } }
}

// local object: the second table ID in the set.
table 69983 "IP Second"
{
    DataClassification = SystemMetadata;
    fields { field(1; Entry; Integer) { } }
    keys { key(PK; Entry) { Clustered = true; } }
}

// local object: the predicate is evaluated inside an automatic table subscriber.
codeunit 69984 "IP Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"IP Source", OnCheckTarget, '', false, false)]
    local procedure OnCheckTarget(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
        Row.Visited := true;
        if Row."Target ID" in [Database::"IP First", Database::"IP Second"] and (Row.Choice = Row.Choice::" ") then
            Row.Matched := true;
    end;
}

codeunit 51883 "IP Membership Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure IntegerIn_FirstBlank_Matches()
    begin
        Initialize();
        CheckTarget(Database::"IP First", false, true);
    end;

    [Test]
    procedure IntegerIn_FirstSelected_DoesNotMatch()
    begin
        Initialize();
        CheckTarget(Database::"IP First", true, false);
    end;

    [Test]
    procedure IntegerIn_SecondBlank_Matches()
    begin
        Initialize();
        CheckTarget(Database::"IP Second", false, true);
    end;

    [Test]
    procedure IntegerIn_SecondSelected_DoesNotMatch()
    begin
        Initialize();
        CheckTarget(Database::"IP Second", true, false);
    end;

    [Test]
    procedure IntegerIn_OutsideBlank_DoesNotMatch()
    begin
        Initialize();
        CheckTarget(Database::"IP Source", false, false);
    end;

    [Test]
    procedure IntegerIn_OutsideSelected_DoesNotMatch()
    begin
        Initialize();
        CheckTarget(Database::"IP Source", true, false);
    end;

    local procedure Initialize()
    var
        Row: Record "IP Source";
    begin
        Row.DeleteAll();
    end;

    local procedure CheckTarget(TargetId: Integer; UseSelected: Boolean; Expected: Boolean)
    var
        Row: Record "IP Source";
        Grouped: Boolean;
    begin
        Row."Target ID" := TargetId;
        if UseSelected then
            Row.Choice := Row.Choice::Selected;
        Grouped := (Row."Target ID" in [Database::"IP First", Database::"IP Second"]) and (Row.Choice = Row.Choice::" ");
        if Grouped <> Expected then
            Error('Explicit grouping returned %1, expected %2.', Grouped, Expected);
        Row.EvaluateTarget();
        if not Row.Visited then
            Error('Subscriber did not run.');
        if Row.Matched <> Expected then
            Error('Subscriber returned %1, expected %2.', Row.Matched, Expected);
    end;
}
