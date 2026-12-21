// Scope: Cloud. No application dependency.
// CheckTarget compares the subscriber and explicit grouping with the expected result.
// The ten variants check the subscriber against three expected outcomes each.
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
        field(4; NativeChoice; Enum "IP Choice") { }
        field(5; OtherId; Integer) { }
        field(6; ValidatedId; Integer)
        {
            trigger OnValidate()
            begin
                Visited := true;
            end;
        }
        field(7; SumId; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("IP Source".OtherId);
        }
    }
    keys { key(PK; "Target ID") { Clustered = true; } }

    procedure RunBaseEnum()
    var
        Ref: RecordRef;
    begin
        OnBaseEnum(Rec, Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnBaseEnum(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
    end;

    procedure RunNonKey()
    var
        Ref: RecordRef;
    begin
        OnNonKey(Rec, Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnNonKey(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
    end;

    procedure RunValidated()
    var
        Ref: RecordRef;
    begin
        OnValidated(Rec, Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnValidated(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
    end;

    procedure RunFlowField()
    var
        Ref: RecordRef;
    begin
        OnFlowField(Rec, Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnFlowField(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
    end;

    procedure RunClosedEnum()
    var
        Ref: RecordRef;
    begin
        OnClosedEnum(Rec, Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnClosedEnum(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
    end;

    procedure RunExtraEnum()
    var
        Ref: RecordRef;
    begin
        OnExtraEnum(Rec, Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnExtraEnum(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
    end;

    procedure RunPublisherBody(TargetId: Integer)
    var
        Ref: RecordRef;
    begin
        Rec."Target ID" := TargetId;
        OnPublisherBody(Rec, Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPublisherBody(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
    end;

    procedure RunSubscriberBody()
    var
        Ref: RecordRef;
    begin
        OnSubscriberBody(Rec, Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSubscriberBody(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
    end;

    procedure RunSingleInstance()
    var
        Ref: RecordRef;
    begin
        OnSingleInstance(Rec, Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSingleInstance(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
    end;

    procedure RunInternal()
    var
        Ref: RecordRef;
    begin
        OnInternal(Rec, Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnInternal(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
    end;

    procedure ProbeOneParam()
    begin
        OnOneParam(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnOneParam(var Row: Record "IP Source")
    begin
    end;

    procedure ProbeAssignment()
    var Ref: RecordRef;
    begin
        OnAssignment(Rec, Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAssignment(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
    end;

    procedure ProbeNegated()
    var Ref: RecordRef;
    begin
        OnNegated(Rec, Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnNegated(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
    end;

    procedure ProbeLoop()
    var Ref: RecordRef;
    begin
        OnLoop(Rec, Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnLoop(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
    end;

    procedure ProbeUntil()
    var Ref: RecordRef;
    begin
        OnUntil(Rec, Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnUntil(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
    end;

    procedure ProbeArgument()
    var Ref: RecordRef;
    begin
        OnArgument(Rec, Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnArgument(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
    end;

    procedure ProbeDependency()
    var Ref: RecordRef;
    begin
        OnDependency(Rec, Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnDependency(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
    end;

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
        field(68549; ClosedChoice; Enum "LNG Membership Closed") { DataClassification = SystemMetadata; }
        field(68550; ExtraChoice; Enum "LNG Membership Extra") { DataClassification = SystemMetadata; }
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

    [EventSubscriber(ObjectType::Table, Database::"IP Source", 'OnBaseEnum', '', false, false)]
    local procedure HandleBaseEnum(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
        Row.Visited := true;
        if Row."Target ID" in [Database::"IP First", Database::"IP Second"] and (Row.NativeChoice = Row.NativeChoice::" ") then
            Row.Matched := true;
    end;

    [EventSubscriber(ObjectType::Table, Database::"IP Source", 'OnNonKey', '', false, false)]
    local procedure HandleNonKey(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
        Row.Visited := true;
        if Row.OtherId in [Database::"IP First", Database::"IP Second"] and (Row.Choice = Row.Choice::" ") then
            Row.Matched := true;
    end;

    [EventSubscriber(ObjectType::Table, Database::"IP Source", 'OnValidated', '', false, false)]
    local procedure HandleValidated(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
        Row.Visited := true;
        if Row.ValidatedId in [Database::"IP First", Database::"IP Second"] and (Row.Choice = Row.Choice::" ") then
            Row.Matched := true;
    end;

    [EventSubscriber(ObjectType::Table, Database::"IP Source", 'OnFlowField', '', false, false)]
    local procedure HandleFlowField(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
        Row.Visited := true;
        if Row.SumId in [Database::"IP First", Database::"IP Second"] and (Row.Choice = Row.Choice::" ") then
            Row.Matched := true;
    end;

    [EventSubscriber(ObjectType::Table, Database::"IP Source", 'OnClosedEnum', '', false, false)]
    local procedure HandleClosedEnum(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
        Row.Visited := true;
        if Row."Target ID" in [Database::"IP First", Database::"IP Second"] and (Row.ClosedChoice = Row.ClosedChoice::" ") then
            Row.Matched := true;
    end;

    [EventSubscriber(ObjectType::Table, Database::"IP Source", 'OnExtraEnum', '', false, false)]
    local procedure HandleExtraEnum(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
        Row.Visited := true;
        if Row."Target ID" in [Database::"IP First", Database::"IP Second"] and (Row.ExtraChoice = Row.ExtraChoice::" ") then
            Row.Matched := true;
    end;

    [EventSubscriber(ObjectType::Table, Database::"IP Source", 'OnPublisherBody', '', false, false)]
    local procedure HandlePublisherBody(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
        Row.Visited := true;
        if Row."Target ID" in [Database::"IP First", Database::"IP Second"] and (Row.Choice = Row.Choice::" ") then
            Row.Matched := true;
    end;

    [EventSubscriber(ObjectType::Table, Database::"IP Source", 'OnSubscriberBody', '', false, false)]
    local procedure HandleSubscriberBody(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
        Row.Matched := false;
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
    // CLAIM: With the first member and a blank enum, the subscriber matches.
    begin
        Initialize();
        CheckTarget(Database::"IP First", false, true);
    end;

    [Test]
    procedure IntegerIn_FirstSelected_DoesNotMatch()
    // CLAIM: With the first member and Selected, the subscriber does not match.
    begin
        Initialize();
        CheckTarget(Database::"IP First", true, false);
    end;

    [Test]
    procedure IntegerIn_SecondBlank_Matches()
    // CLAIM: With the second member and a blank enum, the subscriber matches.
    begin
        Initialize();
        CheckTarget(Database::"IP Second", false, true);
    end;

    [Test]
    procedure IntegerIn_SecondSelected_DoesNotMatch()
    // CLAIM: With the second member and Selected, the subscriber does not match.
    begin
        Initialize();
        CheckTarget(Database::"IP Second", true, false);
    end;

    [Test]
    procedure IntegerIn_OutsideBlank_DoesNotMatch()
    // CLAIM: With the source table ID and a blank enum, the subscriber does not match.
    begin
        Initialize();
        CheckTarget(Database::"IP Source", false, false);
    end;

    [Test]
    procedure IntegerIn_OutsideSelected_DoesNotMatch()
    // CLAIM: With the source table ID and Selected, the subscriber does not match.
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

    [Test]
    procedure IntegerIn_ZeroBlank_DoesNotMatch()
    // CLAIM: With zero and a blank enum, the subscriber does not match.
    begin
        Initialize();
        CheckTarget(0, false, false);
    end;

    [Test]
    procedure IntegerIn_ZeroSelected_DoesNotMatch()
    // CLAIM: With zero and Selected, the subscriber does not match.
    begin
        Initialize();
        CheckTarget(0, true, false);
    end;

    [Test]
    procedure IntegerIn_OneBlank_DoesNotMatch()
    // CLAIM: With one and a blank enum, the subscriber does not match.
    begin
        Initialize();
        CheckTarget(1, false, false);
    end;

    [Test]
    procedure IntegerIn_OneSelected_DoesNotMatch()
    // CLAIM: With one and Selected, the subscriber does not match.
    begin
        Initialize();
        CheckTarget(1, true, false);
    end;

    [Test]
    procedure IntegerIn_MemberPlusOneBlank_DoesNotMatch()
    // CLAIM: With the ID after the second member and a blank enum, the subscriber does not match.
    begin
        Initialize();
        CheckTarget(Database::"IP Second" + 1, false, false);
    end;

    [Test]
    procedure IntegerIn_MemberPlusOneSelected_DoesNotMatch()
    // CLAIM: With the ID after the second member and Selected, the subscriber does not match.
    begin
        Initialize();
        CheckTarget(Database::"IP Second" + 1, true, false);
    end;

    [Test]
    procedure IntegerIn_OtherAppBlank_DoesNotMatch()
    // CLAIM: With a table ID from another app and a blank enum, the subscriber does not match.
    begin
        Initialize();
        CheckTarget(Database::"IP External", false, false);
    end;

    [Test]
    procedure IntegerIn_OtherAppSelected_DoesNotMatch()
    // CLAIM: With a table ID from another app and Selected, the subscriber does not match.
    begin
        Initialize();
        CheckTarget(Database::"IP External", true, false);
    end;

    [Test]
    procedure IntegerIn_BaseEnumMemberBlank_Matches()
    // CLAIM: With a base-table enum, a member and blank match.
    begin
        Initialize();
        CheckBaseEnum(Database::"IP First", false, true);
    end;

    [Test]
    procedure IntegerIn_BaseEnumMemberSelected_DoesNotMatch()
    // CLAIM: With a base-table enum, a member and Selected do not match.
    begin
        Initialize();
        CheckBaseEnum(Database::"IP First", true, false);
    end;

    [Test]
    procedure IntegerIn_BaseEnumOutsideBlank_DoesNotMatch()
    // CLAIM: With a base-table enum, a nonmember and blank do not match.
    begin
        Initialize();
        CheckBaseEnum(Database::"IP Source", false, false);
    end;

    [Test]
    procedure IntegerIn_NonKeyMemberBlank_Matches()
    // CLAIM: With a non-key Integer, a member and blank match.
    begin
        Initialize();
        CheckNonKey(Database::"IP First", false, true);
    end;

    [Test]
    procedure IntegerIn_NonKeyMemberSelected_DoesNotMatch()
    // CLAIM: With a non-key Integer, a member and Selected do not match.
    begin
        Initialize();
        CheckNonKey(Database::"IP First", true, false);
    end;

    [Test]
    procedure IntegerIn_NonKeyOutsideBlank_DoesNotMatch()
    // CLAIM: With a non-key Integer, a nonmember and blank do not match.
    begin
        Initialize();
        CheckNonKey(Database::"IP Source", false, false);
    end;

    [Test]
    procedure IntegerIn_ValidatedMemberBlank_Matches()
    // CLAIM: With direct assignment to an Integer declaring OnValidate (no validation), a member and blank match.
    begin
        Initialize();
        CheckValidated(Database::"IP First", false, true);
    end;

    [Test]
    procedure IntegerIn_ValidatedMemberSelected_DoesNotMatch()
    // CLAIM: With direct assignment to an Integer declaring OnValidate (no validation), a member and Selected do not match.
    begin
        Initialize();
        CheckValidated(Database::"IP First", true, false);
    end;

    [Test]
    procedure IntegerIn_ValidatedOutsideBlank_DoesNotMatch()
    // CLAIM: With direct assignment to an Integer declaring OnValidate (no validation), a nonmember and blank do not match.
    begin
        Initialize();
        CheckValidated(Database::"IP Source", false, false);
    end;

    [Test]
    procedure IntegerIn_FlowFieldMemberBlank_Matches()
    // CLAIM: With an Integer FlowField summed from a stored row, a member and blank match.
    begin
        Initialize();
        CheckFlowField(Database::"IP First", false, true);
    end;

    [Test]
    procedure IntegerIn_FlowFieldMemberSelected_DoesNotMatch()
    // CLAIM: With an Integer FlowField summed from a stored row, a member and Selected do not match.
    begin
        Initialize();
        CheckFlowField(Database::"IP First", true, false);
    end;

    [Test]
    procedure IntegerIn_FlowFieldOutsideBlank_DoesNotMatch()
    // CLAIM: With an Integer FlowField summed from a stored row, a nonmember and blank do not match.
    begin
        Initialize();
        CheckFlowField(Database::"IP Source", false, false);
    end;

    [Test]
    procedure IntegerIn_ClosedEnumMemberBlank_Matches()
    // CLAIM: With a non-extensible enum, a member and blank match.
    begin
        Initialize();
        CheckClosedEnum(Database::"IP First", false, true);
    end;

    [Test]
    procedure IntegerIn_ClosedEnumMemberSelected_DoesNotMatch()
    // CLAIM: With a non-extensible enum, a member and Selected do not match.
    begin
        Initialize();
        CheckClosedEnum(Database::"IP First", true, false);
    end;

    [Test]
    procedure IntegerIn_ClosedEnumOutsideBlank_DoesNotMatch()
    // CLAIM: With a non-extensible enum, a nonmember and blank do not match.
    begin
        Initialize();
        CheckClosedEnum(Database::"IP Source", false, false);
    end;

    [Test]
    procedure IntegerIn_ExtraEnumMemberBlank_Matches()
    // CLAIM: With a three-value enum, a member and blank match.
    begin
        Initialize();
        CheckExtraEnum(Database::"IP First", false, true);
    end;

    [Test]
    procedure IntegerIn_ExtraEnumMemberSelected_DoesNotMatch()
    // CLAIM: With a three-value enum, a member and Selected do not match.
    begin
        Initialize();
        CheckExtraEnum(Database::"IP First", true, false);
    end;

    [Test]
    procedure IntegerIn_ExtraEnumOutsideBlank_DoesNotMatch()
    // CLAIM: With a three-value enum, a nonmember and blank do not match.
    begin
        Initialize();
        CheckExtraEnum(Database::"IP Source", false, false);
    end;

    [Test]
    procedure IntegerIn_PublisherBodyMemberBlank_Matches()
    // CLAIM: With an ID assigned by the publisher, a member and blank match.
    begin
        Initialize();
        CheckPublisherBody(Database::"IP First", false, true);
    end;

    [Test]
    procedure IntegerIn_PublisherBodyMemberSelected_DoesNotMatch()
    // CLAIM: With an ID assigned by the publisher, a member and Selected do not match.
    begin
        Initialize();
        CheckPublisherBody(Database::"IP First", true, false);
    end;

    [Test]
    procedure IntegerIn_PublisherBodyOutsideBlank_DoesNotMatch()
    // CLAIM: With an ID assigned by the publisher, a nonmember and blank do not match.
    begin
        Initialize();
        CheckPublisherBody(Database::"IP Source", false, false);
    end;

    [Test]
    procedure IntegerIn_SubscriberBodyMemberBlank_Matches()
    // CLAIM: With a subscriber that clears Matched first, a member and blank match.
    begin
        Initialize();
        CheckSubscriberBody(Database::"IP First", false, true);
    end;

    [Test]
    procedure IntegerIn_SubscriberBodyMemberSelected_DoesNotMatch()
    // CLAIM: With a subscriber that clears Matched first, a member and Selected do not match.
    begin
        Initialize();
        CheckSubscriberBody(Database::"IP First", true, false);
    end;

    [Test]
    procedure IntegerIn_SubscriberBodyOutsideBlank_DoesNotMatch()
    // CLAIM: With a subscriber that clears Matched first, a nonmember and blank do not match.
    begin
        Initialize();
        CheckSubscriberBody(Database::"IP Source", false, false);
    end;

    [Test]
    procedure IntegerIn_SingleInstanceMemberBlank_Matches()
    // CLAIM: With a SingleInstance subscriber, a member and blank match.
    begin
        Initialize();
        CheckSingleInstance(Database::"IP First", false, true);
    end;

    [Test]
    procedure IntegerIn_SingleInstanceMemberSelected_DoesNotMatch()
    // CLAIM: With a SingleInstance subscriber, a member and Selected do not match.
    begin
        Initialize();
        CheckSingleInstance(Database::"IP First", true, false);
    end;

    [Test]
    procedure IntegerIn_SingleInstanceOutsideBlank_DoesNotMatch()
    // CLAIM: With a SingleInstance subscriber, a nonmember and blank do not match.
    begin
        Initialize();
        CheckSingleInstance(Database::"IP Source", false, false);
    end;

    [Test]
    procedure IntegerIn_InternalMemberBlank_Matches()
    // CLAIM: With an internal subscriber, a member and blank match.
    begin
        Initialize();
        CheckInternal(Database::"IP First", false, true);
    end;

    [Test]
    procedure IntegerIn_InternalMemberSelected_DoesNotMatch()
    // CLAIM: With an internal subscriber, a member and Selected do not match.
    begin
        Initialize();
        CheckInternal(Database::"IP First", true, false);
    end;

    [Test]
    procedure IntegerIn_InternalOutsideBlank_DoesNotMatch()
    // CLAIM: With an internal subscriber, a nonmember and blank do not match.
    begin
        Initialize();
        CheckInternal(Database::"IP Source", false, false);
    end;

    local procedure CheckBaseEnum(TargetId: Integer; UseSelected: Boolean; Expected: Boolean)
    var
        Row: Record "IP Source";
    begin
        Row."Target ID" := TargetId;
        if UseSelected then
            Row.NativeChoice := Row.NativeChoice::Selected;
        Row.RunBaseEnum();
        if not Row.Visited then
            Error('BaseEnum subscriber did not run.');
        if Row.Matched <> Expected then
            Error('BaseEnum returned %1, expected %2.', Row.Matched, Expected);
    end;

    local procedure CheckNonKey(TargetId: Integer; UseSelected: Boolean; Expected: Boolean)
    var
        Row: Record "IP Source";
    begin
        Row.OtherId := TargetId;
        if UseSelected then
            Row.Choice := Row.Choice::Selected;
        Row.RunNonKey();
        if not Row.Visited then
            Error('NonKey subscriber did not run.');
        if Row.Matched <> Expected then
            Error('NonKey returned %1, expected %2.', Row.Matched, Expected);
    end;

    local procedure CheckValidated(TargetId: Integer; UseSelected: Boolean; Expected: Boolean)
    var
        Row: Record "IP Source";
    begin
        Row.ValidatedId := TargetId;
        if UseSelected then
            Row.Choice := Row.Choice::Selected;
        Row.RunValidated();
        if not Row.Visited then
            Error('Validated subscriber did not run.');
        if Row.Matched <> Expected then
            Error('Validated returned %1, expected %2.', Row.Matched, Expected);
    end;

    local procedure CheckFlowField(TargetId: Integer; UseSelected: Boolean; Expected: Boolean)
    var
        Row: Record "IP Source";
        Seed: Record "IP Source";
    begin
        Seed."Target ID" := 1;
        Seed.OtherId := TargetId;
        Seed.Insert();
        Row.CalcFields(SumId);
        Row.TestField(SumId, TargetId);
        if UseSelected then
            Row.Choice := Row.Choice::Selected;
        Row.RunFlowField();
        if not Row.Visited then
            Error('FlowField subscriber did not run.');
        if Row.Matched <> Expected then
            Error('FlowField returned %1, expected %2.', Row.Matched, Expected);
    end;

    local procedure CheckClosedEnum(TargetId: Integer; UseSelected: Boolean; Expected: Boolean)
    var
        Row: Record "IP Source";
    begin
        Row."Target ID" := TargetId;
        if UseSelected then
            Row.ClosedChoice := Row.ClosedChoice::Selected;
        Row.RunClosedEnum();
        if not Row.Visited then
            Error('ClosedEnum subscriber did not run.');
        if Row.Matched <> Expected then
            Error('ClosedEnum returned %1, expected %2.', Row.Matched, Expected);
    end;

    local procedure CheckExtraEnum(TargetId: Integer; UseSelected: Boolean; Expected: Boolean)
    var
        Row: Record "IP Source";
    begin
        Row."Target ID" := TargetId;
        if UseSelected then
            Row.ExtraChoice := Row.ExtraChoice::Selected;
        Row.RunExtraEnum();
        if not Row.Visited then
            Error('ExtraEnum subscriber did not run.');
        if Row.Matched <> Expected then
            Error('ExtraEnum returned %1, expected %2.', Row.Matched, Expected);
    end;

    local procedure CheckPublisherBody(TargetId: Integer; UseSelected: Boolean; Expected: Boolean)
    var
        Row: Record "IP Source";
    begin
        if UseSelected then
            Row.Choice := Row.Choice::Selected;
        Row.RunPublisherBody(TargetId);
        if not Row.Visited then
            Error('PublisherBody subscriber did not run.');
        if Row.Matched <> Expected then
            Error('PublisherBody returned %1, expected %2.', Row.Matched, Expected);
    end;

    local procedure CheckSubscriberBody(TargetId: Integer; UseSelected: Boolean; Expected: Boolean)
    var
        Row: Record "IP Source";
    begin
        Row."Target ID" := TargetId;
        if UseSelected then
            Row.Choice := Row.Choice::Selected;
        Row.RunSubscriberBody();
        if not Row.Visited then
            Error('SubscriberBody subscriber did not run.');
        if Row.Matched <> Expected then
            Error('SubscriberBody returned %1, expected %2.', Row.Matched, Expected);
    end;

    local procedure CheckSingleInstance(TargetId: Integer; UseSelected: Boolean; Expected: Boolean)
    var
        Row: Record "IP Source";
    begin
        Row."Target ID" := TargetId;
        if UseSelected then
            Row.Choice := Row.Choice::Selected;
        Row.RunSingleInstance();
        if not Row.Visited then
            Error('SingleInstance subscriber did not run.');
        if Row.Matched <> Expected then
            Error('SingleInstance returned %1, expected %2.', Row.Matched, Expected);
    end;

    local procedure CheckInternal(TargetId: Integer; UseSelected: Boolean; Expected: Boolean)
    var
        Row: Record "IP Source";
    begin
        Row."Target ID" := TargetId;
        if UseSelected then
            Row.Choice := Row.Choice::Selected;
        Row.RunInternal();
        if not Row.Visited then
            Error('Internal subscriber did not run.');
        if Row.Matched <> Expected then
            Error('Internal returned %1, expected %2.', Row.Matched, Expected);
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

// local object: change only enum extensibility.
enum 68549 "LNG Membership Closed"
{
    Extensible = false;
    value(0; " ") { }
    value(1; Selected) { }
}

// local object: change only the number of values.
enum 68550 "LNG Membership Extra"
{
    Extensible = true;
    value(0; " ") { }
    value(1; Selected) { }
    value(2; Extra) { }
}

// local object: vary the subscriber codeunit property.
codeunit 68551 "LNG SingleInstance Receiver"
{
    SingleInstance = true;

    [EventSubscriber(ObjectType::Table, Database::"IP Source", 'OnSingleInstance', '', false, false)]
    local procedure HandleSingleInstance(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
        Row.Visited := true;
        if Row."Target ID" in [Database::"IP First", Database::"IP Second"] and (Row.Choice = Row.Choice::" ") then
            Row.Matched := true;
    end;
}

// local object: vary the subscriber codeunit property.
codeunit 68557 "LNG Internal Receiver"
{
    Access = Internal;

    [EventSubscriber(ObjectType::Table, Database::"IP Source", 'OnInternal', '', false, false)]
    local procedure HandleInternal(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
        Row.Visited := true;
        if Row."Target ID" in [Database::"IP First", Database::"IP Second"] and (Row.Choice = Row.Choice::" ") then
            Row.Matched := true;
    end;
}

codeunit 69982 "IP Scope Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RefuseOneParam()
    var
        Row: Record "IP Source";
    begin
        Row."Target ID" := Database::"IP First";
        Row.ProbeOneParam();
        Error('Expected the numeric predicate to remain unmeasured.');
    end;

    [Test]
    procedure RefuseAssignment()
    var
        Row: Record "IP Source";
    begin
        Row."Target ID" := Database::"IP First";
        Row.ProbeAssignment();
        Error('Expected the numeric predicate to remain unmeasured.');
    end;

    [Test]
    procedure RefuseNegated()
    var
        Row: Record "IP Source";
    begin
        Row."Target ID" := Database::"IP First";
        Row.ProbeNegated();
        Error('Expected the numeric predicate to remain unmeasured.');
    end;

    [Test]
    procedure RefuseLoop()
    var
        Row: Record "IP Source";
    begin
        Row."Target ID" := Database::"IP First";
        Row.ProbeLoop();
        Error('Expected the numeric predicate to remain unmeasured.');
    end;

    [Test]
    procedure RefuseUntil()
    var
        Row: Record "IP Source";
    begin
        Row."Target ID" := Database::"IP First";
        Row.ProbeUntil();
        Error('Expected the numeric predicate to remain unmeasured.');
    end;

    [Test]
    procedure RefuseArgument()
    var
        Row: Record "IP Source";
    begin
        Row."Target ID" := Database::"IP First";
        Row.ProbeArgument();
        Error('Expected the numeric predicate to remain unmeasured.');
    end;

    [Test]
    procedure RefuseDependency()
    var
        Row: Record "IP Source";
    begin
        Row."Target ID" := Database::"IP First";
        Row.ProbeDependency();
        Error('Expected the numeric predicate to remain unmeasured.');
    end;

    [Test]
    procedure RefuseOnAfterInsertEvent()
    var
        Row: Record "IP Insert Source";
    begin
        Row."Target ID" := Database::"IP First";
        Row.Insert(false);
        Error('Expected the numeric predicate to remain unmeasured.');
    end;

    [Test]
    procedure RefuseOnBeforeModifyEvent()
    var
        Row: Record "IP Source";
    begin
        Row."Target ID" := Database::"IP First";
        Row.Insert(false);
        Row.Modify(false);
        Error('Expected the numeric predicate to remain unmeasured.');
    end;

    [Test]
    procedure RefuseOnAfterValidateEvent()
    var
        Row: Record "IP Source";
    begin
        Row."Target ID" := Database::"IP First";
        Row.Validate(OtherId, 1);
        Error('Expected the numeric predicate to remain unmeasured.');
    end;
}

codeunit 69983 "IP Scope Subscribers"
{
    local procedure Observe(Value: Boolean)
    begin
    end;

    [EventSubscriber(ObjectType::Table, Database::"IP Source", 'OnOneParam', '', false, false)]
    local procedure HandleOneParam(var Row: Record "IP Source")
    begin
        if Row."Target ID" in [Database::"IP First", Database::"IP Second"] and (Row.Choice = Row.Choice::" ") then Row.Matched := true;
    end;

    [EventSubscriber(ObjectType::Table, Database::"IP Source", 'OnAssignment', '', false, false)]
    local procedure HandleAssignment(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
        Row.Matched := Row."Target ID" in [Database::"IP First", Database::"IP Second"] and (Row.Choice = Row.Choice::" ");
    end;

    [EventSubscriber(ObjectType::Table, Database::"IP Source", 'OnNegated', '', false, false)]
    local procedure HandleNegated(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
        if not (Row."Target ID" in [Database::"IP First", Database::"IP Second"] and (Row.Choice = Row.Choice::" ")) then Row.Matched := true;
    end;

    [EventSubscriber(ObjectType::Table, Database::"IP Source", 'OnLoop', '', false, false)]
    local procedure HandleLoop(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
        while Row."Target ID" in [Database::"IP First", Database::"IP Second"] and (Row.Choice = Row.Choice::" ") do break;
    end;

    [EventSubscriber(ObjectType::Table, Database::"IP Source", 'OnUntil', '', false, false)]
    local procedure HandleUntil(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
        repeat Row.Visited := true; until Row."Target ID" in [Database::"IP First", Database::"IP Second"] and (Row.Choice = Row.Choice::" ");
    end;

    [EventSubscriber(ObjectType::Table, Database::"IP Source", 'OnArgument', '', false, false)]
    local procedure HandleArgument(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
        Observe(Row."Target ID" in [Database::"IP First", Database::"IP Second"] and (Row.Choice = Row.Choice::" "));
    end;

    [EventSubscriber(ObjectType::Table, Database::"IP Source", 'OnDependency', '', false, false)]
    local procedure HandleDependency(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
        if Row."Target ID" in [Database::"IP First", Database::"IP External"] and (Row.Choice = Row.Choice::" ") then Row.Matched := true;
    end;

    [EventSubscriber(ObjectType::Table, Database::"IP Insert Source", 'OnAfterInsertEvent', '', false, false)]
    local procedure HandleOnAfterInsertEvent(var Rec: Record "IP Insert Source"; RunTrigger: Boolean)
    begin
        if Rec."Target ID" in [Database::"IP First", Database::"IP Second"] and (Rec.Choice = Rec.Choice::" ") then Rec.Matched := true;
    end;

    [EventSubscriber(ObjectType::Table, Database::"IP Source", 'OnBeforeModifyEvent', '', false, false)]
    local procedure HandleOnBeforeModifyEvent(var Rec: Record "IP Source"; var xRec: Record "IP Source"; RunTrigger: Boolean)
    begin
        if Rec."Target ID" in [Database::"IP First", Database::"IP Second"] and (Rec.Choice = Rec.Choice::" ") then Rec.Matched := true;
    end;

    [EventSubscriber(ObjectType::Table, Database::"IP Source", 'OnAfterValidateEvent', 'OtherId', false, false)]
    local procedure HandleOnAfterValidateEvent(var Rec: Record "IP Source"; var xRec: Record "IP Source"; CurrFieldNo: Integer)
    begin
        if Rec."Target ID" in [Database::"IP First", Database::"IP Second"] and (Rec.Choice = Rec.Choice::" ") then Rec.Matched := true;
    end;
}

// Separate the insert event so it cannot refuse the setup insert of the modify test.
table 68552 "IP Insert Source"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Target ID"; Integer) { }
        field(2; Matched; Boolean) { }
    }
    keys { key(PK; "Target ID") { Clustered = true; } }
}

tableextension 68552 "IP Insert Choice" extends "IP Insert Source"
{
    fields
    {
        field(68552; Choice; Enum "IP Choice") { DataClassification = SystemMetadata; }
    }
}
