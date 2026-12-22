// Scope: in-scope, OnPrem app (DotNet)
// Neighbors of the by-value MockGraphQuery parameter and of the user lookups of the in-memory Graph. Each test is one shape no
// corpus cell measures (own objects, no Microsoft code). The parameter shapes are served as BC 28.5 answered them, through
// assumption mock-graph-query-by-value-parameter; the lookup shapes are refused.

interface "NG Mock Iface"
{
    procedure Take(Target: DotNet NgMock);
}

codeunit 88408 "NG Mock Iface Impl" implements "NG Mock Iface"
{
    var
        Mock: DotNet NgMock;
        Marked: Codeunit "NG Holder";

    procedure Take(Target: DotNet NgMock)
    begin
        Mock := Marked.MarkedMock();
        Target := Mock;
    end;
}

interface "NG Mock Idle Iface"
{
    procedure Look(Target: DotNet NgMock);
}

codeunit 88409 "NG Mock Idle Impl" implements "NG Mock Idle Iface"
{
    procedure Look(Target: DotNet NgMock)
    begin
    end;
}

codeunit 88410 "NG Mock Idle Publisher"
{
    [IntegrationEvent(false, false)]
    procedure OnLook(Target: DotNet NgMock)
    begin
    end;

    procedure Raise(Target: DotNet NgMock)
    begin
        OnLook(Target);
    end;
}

codeunit 88411 "NG Mock Var Publisher"
{
    [IntegrationEvent(false, false)]
    procedure OnFill(var Target: DotNet NgMock)
    begin
    end;

    procedure Raise(var Target: DotNet NgMock)
    begin
        OnFill(Target);
    end;
}

codeunit 88412 "NG Mock Var Subscriber"
{
    EventSubscriberInstance = StaticAutomatic;

    var
        Mock: DotNet NgMock;
        Marked: Codeunit "NG Holder";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NG Mock Var Publisher", 'OnFill', '', false, false)]
    local procedure OnFill(Target: DotNet NgMock)
    begin
        Mock := Marked.MarkedMock();
        Target := Mock;
    end;
}

codeunit 88406 "NG Mock Publisher"
{
    [IntegrationEvent(false, false)]
    procedure OnTake(Target: DotNet NgMock)
    begin
    end;

    procedure Raise(Target: DotNet NgMock)
    begin
        OnTake(Target);
    end;
}

codeunit 88407 "NG Mock Subscriber"
{
    EventSubscriberInstance = StaticAutomatic;

    var
        Mock: DotNet NgMock;
        Marked: Codeunit "NG Holder";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NG Mock Publisher", 'OnTake', '', false, false)]
    local procedure OnTake(Target: DotNet NgMock)
    begin
        Mock := Marked.MarkedMock();
        Target := Mock;
    end;
}

// The helper shapes: the by-value parameter is bound through an event or an interface call, and a procedure one or two direct
// calls further down assigns it. The binding decides, not the routine that holds the assignment.
codeunit 88413 "NG Mock Helper Publisher"
{
    [IntegrationEvent(false, false)]
    procedure OnFillByHelper(var Target: DotNet NgMock)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnFillTwoDeep(var Target: DotNet NgMock)
    begin
    end;

    procedure RaiseByHelper(var Target: DotNet NgMock)
    begin
        OnFillByHelper(Target);
    end;

    procedure RaiseTwoDeep(var Target: DotNet NgMock)
    begin
        OnFillTwoDeep(Target);
    end;
}

codeunit 88414 "NG Mock Helper Subscriber"
{
    EventSubscriberInstance = StaticAutomatic;

    var
        Mock: DotNet NgMock;
        Marked: Codeunit "NG Holder";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NG Mock Helper Publisher", 'OnFillByHelper', '', false, false)]
    local procedure OnFillByHelper(Target: DotNet NgMock)
    begin
        Fill(Target);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NG Mock Helper Publisher", 'OnFillTwoDeep', '', false, false)]
    local procedure OnFillTwoDeep(Target: DotNet NgMock)
    var
        Holder: Codeunit "NG Holder";
    begin
        Holder.MakeMarked();
        Holder.PassOnByValue(Target);
    end;

    local procedure Fill(Target: DotNet NgMock)
    begin
        Mock := Marked.MarkedMock();
        Target := Mock;
    end;
}

interface "NG Mock Helper Iface"
{
    procedure Take(Target: DotNet NgMock);
}

codeunit 88415 "NG Mock Helper Impl" implements "NG Mock Helper Iface"
{
    var
        Mock: DotNet NgMock;
        Marked: Codeunit "NG Holder";

    // The assignment is in "NG Holder", a codeunit that implements no interface.
    procedure Take(Target: DotNet NgMock)
    var
        Holder: Codeunit "NG Holder";
    begin
        Holder.MakeMarked();
        Holder.GiveByValue(Target);
    end;

    // No interface call and no event: a direct call with an empty variable, the measured shape.
    procedure FillOwnVariable(): Boolean
    var
        Seen: DotNet NgMock;
    begin
        Fill(Seen);
        exit(not IsNull(Seen));
    end;

    local procedure Fill(Target: DotNet NgMock)
    begin
        Mock := Marked.MarkedMock();
        Target := Mock;
    end;
}

codeunit 88417 "NG Mock Global Holder"
{
    var
        Kept: DotNet NgMock;
        Marked: Codeunit "NG Holder";

    procedure Hold()
    begin
        Kept := Kept.MockGraphQuery();
    end;

    procedure Get(): DotNet NgMock
    begin
        exit(Kept);
    end;

    procedure ChangeGlobalByValue()
    begin
        UseByValue(Kept);
    end;

    procedure ChangeGlobalByVar()
    begin
        UseByVar(Kept);
    end;

    local procedure UseByValue(Target: DotNet NgMock)
    begin
        FillGlobal();
    end;

    local procedure UseByVar(var Target: DotNet NgMock)
    begin
        FillGlobal();
    end;

    local procedure FillGlobal()
    begin
        Marked.MakeMarked();
        Kept := Marked.MarkedMock();
    end;

    procedure ParameterThenGlobal()
    begin
        AssignThenChangeGlobal(Kept);
    end;

    local procedure AssignThenChangeGlobal(Target: DotNet NgMock)
    begin
        Target := Target.MockGraphQuery();
        FillGlobal();
    end;

    procedure AssignSecondThenFirst(var Seen: DotNet NgMock)
    begin
        SecondThenFirst(Seen, Seen);
    end;

    local procedure SecondThenFirst(First: DotNet NgMock; Second: DotNet NgMock)
    begin
        Second := Second.MockGraphQuery();
        Marked.MakeMarked();
        First := Marked.MarkedMock();
    end;

    procedure AssignFirstOfTwo(var Seen: DotNet NgMock)
    begin
        AssignFirst(Seen, Seen);
    end;

    local procedure AssignFirst(First: DotNet NgMock; Second: DotNet NgMock)
    begin
        Marked.MakeMarked();
        First := Marked.MarkedMock();
    end;
}

codeunit 88405 "NG Mock Parameter Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mock: DotNet NgMock;
        Graph: DotNet NgGraph;

    local procedure NewMock()
    begin
        Mock := Mock.MockGraphQuery();
        Graph := Graph.GraphQuery(Mock);
    end;

    local procedure NewUser(ObjectId: Text; Principal: Text; Mail: Text): DotNet NgUser
    var
        U: DotNet NgUser;
    begin
        U := U.UserInfo();
        U.ObjectId := ObjectId;
        U.UserPrincipalName := Principal;
        U.Mail := Mail;
        exit(U);
    end;

    local procedure NewPlan(Name: Text): DotNet NgPlan
    var
        P: DotNet NgPlan;
    begin
        P := P.ServicePlanInfo();
        P.ServicePlanName := Name;
        exit(P);
    end;

    local procedure ExpectMarked(Seen: DotNet NgMock)
    var
        U: DotNet NgUser;
    begin
        if IsNull(Seen) then
            Error('the caller variable is empty');
        // Raises when the mock is not the one the callee assigned.
        U := Seen.GetUserByObjectId('b-1');
    end;

    [Test]
    procedure CallerHoldsMock_CalleeAssignsAnother_CallerHoldsTheNewMock()
    var
        Holder: Codeunit "NG Holder";
        Held: DotNet NgMock;
    begin
        Holder.MakeMarked();
        Held := Held.MockGraphQuery();
        Holder.GiveByValue(Held);
        ExpectMarked(Held);
    end;

    [Test]
    procedure EmptyCaller_CalleeAssignsTwice_ReachesCaller()
    var
        Holder: Codeunit "NG Holder";
        Seen: DotNet NgMock;
    begin
        Holder.MakeMarked();
        Holder.GiveTwiceByValue(Seen);
        ExpectMarked(Seen);
    end;

    [Test]
    procedure ByValueMockParameter_PassedOnByVar_ReachesCaller()
    var
        Holder: Codeunit "NG Holder";
        Seen: DotNet NgMock;
    begin
        Holder.MakeMarked();
        Holder.PassOnByVar(Seen);
        ExpectMarked(Seen);
    end;

    [Test]
    procedure EmptyCaller_ArrayElement_CalleeAssigns_ReachesThatElement()
    var
        Holder: Codeunit "NG Holder";
        Seen: array[2] of DotNet NgMock;
    begin
        Holder.MakeMarked();
        Holder.GiveByValue(Seen[1]);
        ExpectMarked(Seen[1]);
        if not IsNull(Seen[2]) then
            Error('the other element was filled');
    end;

    [Test]
    procedure EmptyCaller_CalleeAssignsThenErrors_CallerKeepsTheMock()
    var
        Holder: Codeunit "NG Holder";
        Seen: DotNet NgMock;
    begin
        Holder.MakeMarked();
        asserterror Holder.GiveThenError(Seen);
        ExpectMarked(Seen);
    end;

    [Test]
    procedure EmptyGlobalByValue_CalleeChangesItByName_KeepsTheNewMock()
    var
        Globals: Codeunit "NG Mock Global Holder";
    begin
        Globals.ChangeGlobalByValue();
        ExpectMarked(Globals.Get());
    end;

    [Test]
    procedure HeldGlobalByValue_CalleeChangesItByName_KeepsTheNewMock()
    var
        Globals: Codeunit "NG Mock Global Holder";
    begin
        Globals.Hold();
        Globals.ChangeGlobalByValue();
        ExpectMarked(Globals.Get());
    end;

    [Test]
    procedure GlobalByVar_CalleeChangesItByName_KeepsTheNewMock()
    var
        Globals: Codeunit "NG Mock Global Holder";
    begin
        Globals.ChangeGlobalByVar();
        ExpectMarked(Globals.Get());
    end;

    [Test]
    procedure EmptyVariableTwice_CalleeAssignsFirst_ReachesCaller()
    var
        Globals: Codeunit "NG Mock Global Holder";
        Seen: DotNet NgMock;
    begin
        Globals.AssignFirstOfTwo(Seen);
        ExpectMarked(Seen);
    end;

    [Test]
    procedure HeldVariableTwice_CalleeAssignsFirst_ReachesCaller()
    var
        Globals: Codeunit "NG Mock Global Holder";
        Seen: DotNet NgMock;
    begin
        Seen := Seen.MockGraphQuery();
        Globals.AssignFirstOfTwo(Seen);
        ExpectMarked(Seen);
    end;

    [Test]
    procedure VarPublisherParameter_BySubscriberByValue_EmptyVariable_ReachesCaller()
    var
        Publisher: Codeunit "NG Mock Var Publisher";
        Seen: DotNet NgMock;
    begin
        Publisher.Raise(Seen);
        ExpectMarked(Seen);
    end;

    [Test]
    procedure VarPublisherParameter_BySubscriberByValue_VariableAlreadySet_CallerHoldsTheNewMock()
    var
        Publisher: Codeunit "NG Mock Var Publisher";
        Seen: DotNet NgMock;
    begin
        Seen := Seen.MockGraphQuery();
        Publisher.Raise(Seen);
        ExpectMarked(Seen);
    end;

    [Test]
    procedure ByValueMockParameter_OfAnEventPublisher_EmptyVariable_NoMockBuilt_Runs()
    var
        Publisher: Codeunit "NG Mock Idle Publisher";
        Seen: DotNet NgMock;
    begin
        Publisher.Raise(Seen);
    end;

    [Test]
    procedure ByValueMockParameter_OfAnInterfaceProcedure_EmptyVariable_NoMockBuilt_Runs()
    var
        Impl: Codeunit "NG Mock Idle Impl";
        Iface: Interface "NG Mock Idle Iface";
        Seen: DotNet NgMock;
    begin
        Iface := Impl;
        Iface.Look(Seen);
    end;

    // The argument is a function result, no variable: the call keeps the by-value copy, as a call by name does.
    [Test]
    procedure InterfaceProcedure_FunctionResultArgument_Runs()
    var
        Impl: Codeunit "NG Mock Idle Impl";
        Iface: Interface "NG Mock Idle Iface";
    begin
        Iface := Impl;
        Iface.Look(NoMock());
    end;

    local procedure NoMock(): DotNet NgMock
    var
        None: DotNet NgMock;
    begin
        exit(None);
    end;

    [Test]
    procedure ByValueMockParameter_OfAnEventPublisher_SubscriberAssigns_ReachesCaller()
    var
        Publisher: Codeunit "NG Mock Publisher";
        Seen: DotNet NgMock;
    begin
        Publisher.Raise(Seen);
        ExpectMarked(Seen);
    end;

    [Test]
    procedure ByValueMockParameter_OfAnInterfaceProcedure_ImplementerAssigns_ReachesCaller()
    var
        Impl: Codeunit "NG Mock Iface Impl";
        Iface: Interface "NG Mock Iface";
        Seen: DotNet NgMock;
    begin
        Iface := Impl;
        Iface.Take(Seen);
        ExpectMarked(Seen);
    end;

    [Test]
    procedure SubscriberByValue_PassesOnToAHelperThatAssigns_ReachesCaller()
    var
        Publisher: Codeunit "NG Mock Helper Publisher";
        Seen: DotNet NgMock;
    begin
        Publisher.RaiseByHelper(Seen);
        ExpectMarked(Seen);
    end;

    [Test]
    procedure SubscriberByValue_HelperTwoCallsDeepAssigns_ReachesCaller()
    var
        Publisher: Codeunit "NG Mock Helper Publisher";
        Seen: DotNet NgMock;
    begin
        Publisher.RaiseTwoDeep(Seen);
        ExpectMarked(Seen);
    end;

    [Test]
    procedure InterfaceImplementer_PassesOnToAHelperInACodeunitWithoutInterface_ReachesCaller()
    var
        Impl: Codeunit "NG Mock Helper Impl";
        Iface: Interface "NG Mock Helper Iface";
        Seen: DotNet NgMock;
    begin
        Iface := Impl;
        Iface.Take(Seen);
        ExpectMarked(Seen);
    end;

    [Test]
    procedure ImplementingCodeunit_LocalProcedureCalledDirectly_ReachesCaller()
    var
        Impl: Codeunit "NG Mock Helper Impl";
    begin
        if not Impl.FillOwnVariable() then
            Error('the caller variable stayed empty');
    end;

    [Test]
    procedure ImplementingCodeunit_InterfaceProcedureCalledDirectly_ReachesCaller()
    var
        Impl: Codeunit "NG Mock Iface Impl";
        Seen: DotNet NgMock;
    begin
        Impl.Take(Seen);
        ExpectMarked(Seen);
    end;

    [Test]
    procedure TwoUsersWithOnePrincipalName_Refused()
    var
        U: DotNet NgUser;
    begin
        NewMock();
        Mock.AddUser(NewUser('a-1', 'same@x.test', 'one@x.test'));
        Mock.AddUser(NewUser('a-2', 'same@x.test', 'two@x.test'));
        U := Graph.GetUser('same@x.test');
    end;

    [Test]
    procedure ThreeUsersWithOnePrincipalName_Refused()
    var
        U: DotNet NgUser;
    begin
        NewMock();
        Mock.AddUser(NewUser('a-1', 'same@x.test', 'one@x.test'));
        Mock.AddUser(NewUser('a-2', 'other@x.test', 'two@x.test'));
        Mock.AddUser(NewUser('a-3', 'same@x.test', 'three@x.test'));
        Mock.AddUser(NewUser('a-4', 'same@x.test', 'four@x.test'));
        U := Graph.GetUser('same@x.test');
    end;

    [Test]
    procedure TwoUsersWithPrincipalNamesThatDifferInCase_Refused()
    var
        U: DotNet NgUser;
    begin
        NewMock();
        Mock.AddUser(NewUser('a-1', 'Case@x.test', 'one@x.test'));
        Mock.AddUser(NewUser('a-2', 'case@X.test', 'two@x.test'));
        U := Graph.GetUser('CASE@x.test');
    end;

    [Test]
    procedure TwoUsersWithOneMail_AuthorizationEmail_Refused()
    var
        U: DotNet NgUser;
    begin
        NewMock();
        Mock.AddUser(NewUser('a-1', 'same@x.test', 'same@x.test'));
        Mock.AddUser(NewUser('a-2', 'same@x.test', 'same@x.test'));
        U := Graph.GetUserByAuthorizationEmail('same@x.test');
    end;

    [Test]
    procedure TwoUsersWithOneMail_OtherPrincipalNames_AuthorizationEmail_Refused()
    var
        U: DotNet NgUser;
    begin
        NewMock();
        Mock.AddUser(NewUser('a-1', 'p1@x.test', 'same@x.test'));
        Mock.AddUser(NewUser('a-2', 'p2@x.test', 'same@x.test'));
        U := Graph.GetUserByAuthorizationEmail('same@x.test');
    end;

    [Test]
    procedure TwoAddsOnOneHeldCollection_Refused()
    var
        Sku: DotNet NgSku;
        P: DotNet NgList;
    begin
        Sku := Sku.SkuInfo();
        P := Sku.ServicePlans();
        P.Add(NewPlan('One'));
        P.Add(NewPlan('Two'));
    end;

    [Test]
    procedure ParameterAssignedThenGlobalByName_Refused()
    var
        Globals: Codeunit "NG Mock Global Holder";
    begin
        Globals.ParameterThenGlobal();
        ExpectMarked(Globals.Get());
    end;

    [Test]
    procedure VariableTwice_BothAssigned_Refused()
    var
        Globals: Codeunit "NG Mock Global Holder";
        Seen: DotNet NgMock;
    begin
        Globals.AssignSecondThenFirst(Seen);
        ExpectMarked(Seen);
    end;
}

// Last, in a codeunit of its own: a refused test flags the tests that run after it.
codeunit 88416 "NG Mock Clear Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CallerHoldsMock_CalleeClears_Refused()
    var
        Holder: Codeunit "NG Holder";
        Held: DotNet NgMock;
    begin
        Held := Held.MockGraphQuery();
        Holder.ClearByValue(Held);
    end;
}
