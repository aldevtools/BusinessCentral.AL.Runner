// Scope: in-scope, OnPrem app (DotNet)
// Neighbors of the by-value MockGraphQuery parameter and of the user lookups of the in-memory Graph. Each test is one shape no
// corpus cell measures; the runner refuses it (own objects, no Microsoft code).

interface "NG Mock Iface"
{
    procedure Take(Target: DotNet NgMock);
}

codeunit 88408 "NG Mock Iface Impl" implements "NG Mock Iface"
{
    var
        Mock: DotNet NgMock;

    procedure Take(Target: DotNet NgMock)
    begin
        Mock := Mock.MockGraphQuery();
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

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NG Mock Var Publisher", 'OnFill', '', false, false)]
    local procedure OnFill(Target: DotNet NgMock)
    begin
        Mock := Mock.MockGraphQuery();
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

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NG Mock Publisher", 'OnTake', '', false, false)]
    local procedure OnTake(Target: DotNet NgMock)
    begin
        Mock := Mock.MockGraphQuery();
        Target := Mock;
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

    [Test]
    procedure CallerHoldsMock_CalleeAssignsAnother_Refused()
    var
        Holder: Codeunit "NG Holder";
        Held: DotNet NgMock;
    begin
        Holder.Make();
        Held := Held.MockGraphQuery();
        Holder.GiveByValue(Held);
    end;

    [Test]
    procedure EmptyCaller_CalleeAssignsTwice_Refused()
    var
        Holder: Codeunit "NG Holder";
        Seen: DotNet NgMock;
    begin
        Holder.Make();
        Holder.GiveTwiceByValue(Seen);
    end;

    [Test]
    procedure CallerHoldsMock_CalleeClears_Refused()
    var
        Holder: Codeunit "NG Holder";
        Held: DotNet NgMock;
    begin
        Held := Held.MockGraphQuery();
        Holder.ClearByValue(Held);
    end;

    [Test]
    procedure ByValueMockParameter_PassedOnByVar_Refused()
    var
        Holder: Codeunit "NG Holder";
        Seen: DotNet NgMock;
    begin
        Holder.Make();
        Holder.PassOnByVar(Seen);
    end;

    [Test]
    procedure VarPublisherParameter_BySubscriberByValue_EmptyVariable_Refused()
    var
        Publisher: Codeunit "NG Mock Var Publisher";
        Seen: DotNet NgMock;
    begin
        Publisher.Raise(Seen);
    end;

    [Test]
    procedure VarPublisherParameter_BySubscriberByValue_VariableAlreadySet_Refused()
    var
        Publisher: Codeunit "NG Mock Var Publisher";
        Seen: DotNet NgMock;
    begin
        Seen := Seen.MockGraphQuery();
        Publisher.Raise(Seen);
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

    [Test]
    procedure ByValueMockParameter_OfAnEventPublisher_SubscriberAssigns_Refused()
    var
        Publisher: Codeunit "NG Mock Publisher";
        Seen: DotNet NgMock;
    begin
        Publisher.Raise(Seen);
    end;

    [Test]
    procedure ByValueMockParameter_OfAnInterfaceProcedure_ImplementerAssigns_Refused()
    var
        Impl: Codeunit "NG Mock Iface Impl";
        Iface: Interface "NG Mock Iface";
        Seen: DotNet NgMock;
    begin
        Iface := Impl;
        Iface.Take(Seen);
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
}
