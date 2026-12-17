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
        field(4; NativeChoice; Enum "IP Choice") { }
        field(5; OtherId; Integer) { }
        field(6; ValidatedId; Integer)
        {
            trigger OnValidate()
            begin
                Visited := true;
            end;
        }
        field(7; CountId; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("IP Source");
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

    procedure RunPublisherBody()
    var
        Ref: RecordRef;
    begin
        OnPublisherBody(Rec, Ref);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPublisherBody(var Row: Record "IP Source"; var Ref: RecordRef)
    begin
        Row.Matched := false;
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
        if Row.CountId in [Database::"IP First", Database::"IP Second"] and (Row.Choice = Row.Choice::" ") then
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

    [Test]
    procedure IntegerIn_ZeroBlank_DoesNotMatch()
    begin
        Initialize();
        CheckTarget(0, false, false);
    end;

    [Test]
    procedure IntegerIn_ZeroSelected_DoesNotMatch()
    begin
        Initialize();
        CheckTarget(0, true, false);
    end;

    [Test]
    procedure IntegerIn_OneBlank_DoesNotMatch()
    begin
        Initialize();
        CheckTarget(1, false, false);
    end;

    [Test]
    procedure IntegerIn_OneSelected_DoesNotMatch()
    begin
        Initialize();
        CheckTarget(1, true, false);
    end;

    [Test]
    procedure IntegerIn_MemberPlusOneBlank_DoesNotMatch()
    begin
        Initialize();
        CheckTarget(Database::"IP Second" + 1, false, false);
    end;

    [Test]
    procedure IntegerIn_MemberPlusOneSelected_DoesNotMatch()
    begin
        Initialize();
        CheckTarget(Database::"IP Second" + 1, true, false);
    end;

    [Test]
    procedure IntegerIn_OtherAppBlank_DoesNotMatch()
    begin
        Initialize();
        CheckTarget(Database::"IP External", false, false);
    end;

    [Test]
    procedure IntegerIn_OtherAppSelected_DoesNotMatch()
    begin
        Initialize();
        CheckTarget(Database::"IP External", true, false);
    end;

    [Test]
    procedure IntegerIn_BaseEnum_ChecksPredicate()
    var
        Row: Record "IP Source";
    begin
        Initialize();
        Row."Target ID" := Database::"IP First";
        Row.RunBaseEnum();
        if not Row.Visited or not Row.Matched then
            Error('Unexpected BaseEnum predicate result.');
    end;

    [Test]
    procedure IntegerIn_NonKey_ChecksPredicate()
    var
        Row: Record "IP Source";
    begin
        Initialize();
        Row.OtherId := Database::"IP First";
        Row.RunNonKey();
        if not Row.Visited or not Row.Matched then
            Error('Unexpected NonKey predicate result.');
    end;

    [Test]
    procedure IntegerIn_Validated_ChecksPredicate()
    var
        Row: Record "IP Source";
    begin
        Initialize();
        Row.ValidatedId := Database::"IP First";
        Row.RunValidated();
        if not Row.Visited or not Row.Matched then
            Error('Unexpected Validated predicate result.');
    end;

    [Test]
    procedure IntegerIn_FlowField_ChecksPredicate()
    var
        Row: Record "IP Source";
    begin
        Initialize();
        Row.CalcFields(CountId);
        Row.RunFlowField();
        if not Row.Visited or Row.Matched then
            Error('Unexpected FlowField predicate result.');
    end;

    [Test]
    procedure IntegerIn_ClosedEnum_ChecksPredicate()
    var
        Row: Record "IP Source";
    begin
        Initialize();
        Row."Target ID" := Database::"IP First";
        Row.RunClosedEnum();
        if not Row.Visited or not Row.Matched then
            Error('Unexpected ClosedEnum predicate result.');
    end;

    [Test]
    procedure IntegerIn_ExtraEnum_ChecksPredicate()
    var
        Row: Record "IP Source";
    begin
        Initialize();
        Row."Target ID" := Database::"IP First";
        Row.RunExtraEnum();
        if not Row.Visited or not Row.Matched then
            Error('Unexpected ExtraEnum predicate result.');
    end;

    [Test]
    procedure IntegerIn_PublisherBody_ChecksPredicate()
    var
        Row: Record "IP Source";
    begin
        Initialize();
        Row."Target ID" := Database::"IP First";
        Row.RunPublisherBody();
        if not Row.Visited or not Row.Matched then
            Error('Unexpected PublisherBody predicate result.');
    end;

    [Test]
    procedure IntegerIn_SubscriberBody_ChecksPredicate()
    var
        Row: Record "IP Source";
    begin
        Initialize();
        Row."Target ID" := Database::"IP First";
        Row.RunSubscriberBody();
        if not Row.Visited or not Row.Matched then
            Error('Unexpected SubscriberBody predicate result.');
    end;

    [Test]
    procedure IntegerIn_SingleInstance_ChecksPredicate()
    var
        Row: Record "IP Source";
    begin
        Initialize();
        Row."Target ID" := Database::"IP First";
        Row.RunSingleInstance();
        if not Row.Visited or not Row.Matched then
            Error('Unexpected SingleInstance predicate result.');
    end;

    [Test]
    procedure IntegerIn_Internal_ChecksPredicate()
    var
        Row: Record "IP Source";
    begin
        Initialize();
        Row."Target ID" := Database::"IP First";
        Row.RunInternal();
        if not Row.Visited or not Row.Matched then
            Error('Unexpected Internal predicate result.');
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
