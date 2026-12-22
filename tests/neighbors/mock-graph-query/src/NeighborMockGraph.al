// Scope: in-scope, OnPrem app (DotNet)
// Neighbors of the in-memory MockGraphQuery and of the by-value MockGraphQuery parameter (own objects, no Microsoft code).
dotnet
{
    assembly("Microsoft.Dynamics.Nav.AzureADGraphClient")
    {
        type("Microsoft.Dynamics.Nav.AzureADGraphClient.MockGraphQuery"; NgMock) { }
        type("Microsoft.Dynamics.Nav.AzureADGraphClient.GraphQuery"; NgGraph) { }
    }
    assembly("Microsoft.Dynamics.Nav.LicensingService.Model")
    {
        type("Microsoft.Dynamics.Nav.LicensingService.Model.UserInfo"; NgUser) { }
        type("Microsoft.Dynamics.Nav.LicensingService.Model.GroupInfo"; NgGroup) { }
        type("Microsoft.Dynamics.Nav.LicensingService.Model.RoleInfo"; NgRole) { }
        type("Microsoft.Dynamics.Nav.LicensingService.Model.ServicePlanInfo"; NgPlan) { }
        type("Microsoft.Dynamics.Nav.LicensingService.Model.SkuInfo"; NgSku) { }
    }
    assembly("mscorlib")
    {
        type("System.Collections.Generic.List`1"; NgList) { }
        type("System.Text.StringBuilder"; NgBuilder) { }
    }
}

codeunit 88400 "NG Holder"
{
    var
        Mock: DotNet NgMock;
        Own: DotNet NgMock;

    procedure Make()
    begin
        Mock := Mock.MockGraphQuery();
    end;

    // By value, written to: the pinned shape (Y58MockGraphQuery.al, AadGraph_Mock_SaaS_ReadsMock) reads it back in the caller.
    procedure GiveByValue(Target: DotNet NgMock)
    begin
        Target := Mock;
    end;

    // By value, filled while the caller holds the mock: the callee only works on the same mock.
    procedure AddUserByValue(Target: DotNet NgMock; U: DotNet NgUser)
    begin
        Target.AddUser(U);
    end;

    // By value, assigned twice: the second assignment finds the parameter holding the first mock.
    procedure GiveTwiceByValue(Target: DotNet NgMock)
    begin
        Target := Mock;
        Target := Mock;
    end;

    procedure ClearByValue(Target: DotNet NgMock)
    begin
        Clear(Target);
    end;

    procedure PassOnByVar(Target: DotNet NgMock)
    begin
        TakeByVar(Target);
    end;

    local procedure TakeByVar(var Inner: DotNet NgMock)
    begin
        Inner := Mock;
    end;

    // The Passed-on by value: the callee of the next call fills the same variable.
    procedure PassOnByValue(Target: DotNet NgMock)
    begin
        GiveByValue(Target);
    end;

    // A mock that holds user 'b-1': the tests tell it from a mock of their own.
    procedure MarkedMock(): DotNet NgMock
    var
        M: DotNet NgMock;
        U: DotNet NgUser;
    begin
        M := M.MockGraphQuery();
        U := U.UserInfo();
        U.ObjectId := 'b-1';
        M.AddUser(U);
        exit(M);
    end;

    procedure MakeMarked()
    begin
        Mock := MarkedMock();
    end;

    procedure GiveThenError(Target: DotNet NgMock)
    begin
        Target := Mock;
        Error('boom');
    end;

    // The global and the parameter while the call runs: what the global shows after the parameter is assigned.
    procedure GlobalShowsParameterInside(): Boolean
    begin
        Clear(Own);
        exit(FillAndLookAtGlobal(Own));
    end;

    local procedure FillAndLookAtGlobal(Target: DotNet NgMock): Boolean
    begin
        Target := Mock;
        exit(not IsNull(Own));
    end;

    procedure GiveBuilderByValue(Target: DotNet NgBuilder)
    begin
        Target := Target.StringBuilder('inside');
    end;
}

codeunit 88401 "NG Mock Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure NewUser(ObjectId: Text; Mail: Text): DotNet NgUser
    var
        U: DotNet NgUser;
    begin
        U := U.UserInfo();
        U.ObjectId := ObjectId;
        U.Mail := Mail;
        U.DisplayName := 'Name ' + ObjectId;
        exit(U);
    end;

    [Test]
    procedure ByValueMockParameter_AssignedInCallee_ReachesCaller()
    var
        Holder: Codeunit "NG Holder";
        Seen: DotNet NgMock;
        Graph: DotNet NgGraph;
        Found: DotNet NgUser;
        U: DotNet NgUser;
    begin
        Holder.Make();
        Holder.GiveByValue(Seen);
        if IsNull(Seen) then
            Error('the caller variable stayed empty');
        U := NewUser('a-1', 'a@x.test');
        Seen.AddUser(U);
        Graph := Graph.GraphQuery(Seen);
        Found := Graph.GetUserByObjectId('a-1');
        if Format(Found.Mail) <> 'a@x.test' then
            Error('wrong mail %1', Found.Mail);
    end;

    [Test]
    procedure MockLookupOfAMissingUser_RaisesTheMeasuredError()
    var
        Mock: DotNet NgMock;
        U: DotNet NgUser;
    begin
        Mock := Mock.MockGraphQuery();
        asserterror U := Mock.GetUserByObjectId('none');
        if StrPos(GetLastErrorText(), 'Sequence contains no matching element') = 0 then
            Error('wrong error: %1', GetLastErrorText());
    end;
}

codeunit 88402 "NG Plain Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ByValueOtherDotNetClass_StaysByValue()
    var
        Holder: Codeunit "NG Holder";
        B: DotNet NgBuilder;
    begin
        Holder.GiveBuilderByValue(B);
        if not IsNull(B) then
            Error('a StringBuilder by value reached the caller');
    end;

    [Test]
    procedure GraphQueryWithoutMock_StillAnswersTheNoDirectoryTier()
    var
        Graph: DotNet NgGraph;
    begin
        Graph := Graph.GraphQuery();
        if Graph.IsM365CollaborationEnabled() then
            Error('collaboration on');
        if Graph.GetEnvironmentDirectoryGroup() <> '' then
            Error('group set');
    end;
}

codeunit 88403 "NG Refusal Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GroupMembershipOfAUserTheMockDoesNotHold_IsRefused()
    var
        Mock: DotNet NgMock;
        Graph: DotNet NgGraph;
        B: Boolean;
    begin
        Mock := Mock.MockGraphQuery();
        Graph := Graph.GraphQuery(Mock);
        B := Graph.IsGroupMember('nobody', 'group');
    end;
}

// Neighbors of the collections the mock answers: a read must not write, and a collection whose source changed refuses.
codeunit 88404 "NG Collection Tests"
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

    local procedure NewUser(ObjectId: Text): DotNet NgUser
    var
        U: DotNet NgUser;
    begin
        U := U.UserInfo();
        U.ObjectId := ObjectId;
        U.UserPrincipalName := ObjectId + '@x.test';
        U.Mail := ObjectId + '@x.test';
        exit(U);
    end;

    local procedure NewGroup(ObjectId: Text; Name: Text): DotNet NgGroup
    var
        G: DotNet NgGroup;
    begin
        G := G.GroupInfo();
        G.ObjectId := ObjectId;
        G.DisplayName := Name;
        exit(G);
    end;

    local procedure NewPlan(Name: Text): DotNet NgPlan
    var
        P: DotNet NgPlan;
    begin
        P := P.ServicePlanInfo();
        P.ServicePlanName := Name;
        exit(P);
    end;

    local procedure NewSku(): DotNet NgSku
    var
        S: DotNet NgSku;
    begin
        S := S.SkuInfo();
        exit(S);
    end;

    local procedure NewRole(Name: Text): DotNet NgRole
    var
        R: DotNet NgRole;
    begin
        R := R.RoleInfo();
        R.DisplayName := Name;
        exit(R);
    end;

    // HIGH 1: a read of a user's Groups or Roles that no statement set refuses, with or without an earlier lookup.
    [Test]
    procedure GroupsOfUserWithoutGroups_Foreach()
    var
        U: DotNet NgUser;
        G: DotNet NgGroup;
        N: Integer;
    begin
        NewMock();
        U := NewUser('g2');
        Mock.AddUser(U);
        foreach G in U.Groups do
            N += 1;
    end;

    [Test]
    procedure GroupsOfUserWithoutGroups_ForeachAfterIsGroupMember()
    var
        U: DotNet NgUser;
        G: DotNet NgGroup;
        N: Integer;
    begin
        NewMock();
        U := NewUser('g2');
        Mock.AddUser(U);
        Mock.AddGroup(NewGroup('grp-a', 'Team A'));
        if Graph.IsGroupMember('g2', 'grp-a') then
            Error('outsider is in the group');
        foreach G in U.Groups do
            N += 1;
    end;

    [Test]
    procedure GroupsOfUserWithoutGroups_ForeachAfterGetGroupMembers()
    var
        U: DotNet NgUser;
        G: DotNet NgGroup;
        M: DotNet NgUser;
        N: Integer;
    begin
        NewMock();
        U := NewUser('g2');
        Mock.AddUser(U);
        Mock.AddGroup(NewGroup('grp-a', 'Team A'));
        foreach M in Graph.GetGroupMembers('Team A') do
            N += 1;
        foreach G in U.Groups do
            N += 1;
    end;

    [Test]
    procedure RolesOfUserWithoutRoles_Foreach()
    var
        U: DotNet NgUser;
        R: DotNet NgRole;
        N: Integer;
    begin
        NewMock();
        U := NewUser('r2');
        Mock.AddUser(U);
        foreach R in U.Roles do
            N += 1;
    end;

    [Test]
    procedure RolesOfUserWithoutRoles_ForeachAfterIsGroupMember()
    var
        U: DotNet NgUser;
        R: DotNet NgRole;
        N: Integer;
    begin
        NewMock();
        U := NewUser('r2');
        Mock.AddUser(U);
        Mock.AddGroup(NewGroup('grp-a', 'Team A'));
        if Graph.IsGroupMember('r2', 'grp-a') then
            Error('outsider is in the group');
        foreach R in U.Roles do
            N += 1;
    end;

    // HIGH 2: a collection whose source changed refuses at its next use.
    [Test]
    procedure ListHeldAcrossAdd_Skus()
    var
        Skus: DotNet NgList;
        Item: DotNet NgSku;
        N: Integer;
    begin
        NewMock();
        Skus := Mock.GetDirectorySubscribedSkus();
        Mock.AddDirectorySubscribedSku(NewSku());
        foreach Item in Skus do
            N += 1;
    end;

    [Test]
    procedure ListHeldAcrossAdd_AssignedPlans()
    var
        U: DotNet NgUser;
        P: DotNet NgList;
        Item: DotNet NgPlan;
        N: Integer;
    begin
        NewMock();
        U := NewUser('p1');
        Mock.AddUser(U);
        P := Graph.GetUserAssignedPlans(U);
        Mock.AddAssignedPlanToUser(U, NewPlan('Three'));
        foreach Item in P do
            N += 1;
    end;

    [Test]
    procedure ListHeldAcrossAdd_AssignedPlansProperty()
    var
        U: DotNet NgUser;
        P: DotNet NgList;
        Item: DotNet NgPlan;
        N: Integer;
    begin
        NewMock();
        U := NewUser('p1');
        Mock.AddUser(U);
        P := U.AssignedPlans;
        Mock.AddAssignedPlanToUser(U, NewPlan('Three'));
        foreach Item in P do
            N += 1;
    end;

    [Test]
    procedure ListHeldAcrossAdd_Roles()
    var
        R: DotNet NgList;
        Item: DotNet NgRole;
        N: Integer;
    begin
        NewMock();
        R := Graph.GetDirectoryRoles();
        Mock.AddDirectoryRole(NewRole('Admin'));
        foreach Item in R do
            N += 1;
    end;

    [Test]
    procedure ListHeldAcrossAdd_GroupMembers()
    var
        U: DotNet NgUser;
        G: DotNet NgGroup;
        M: DotNet NgList;
        Item: DotNet NgUser;
        N: Integer;
    begin
        NewMock();
        U := NewUser('g1');
        G := NewGroup('grp-a', 'Team A');
        Mock.AddUser(U);
        Mock.AddGroup(G);
        M := Graph.GetGroupMembers('Team A');
        Mock.AddUserGroup(U, G);
        foreach Item in M do
            N += 1;
    end;

    [Test]
    procedure AddInsideForeach_AssignedPlans()
    var
        U: DotNet NgUser;
        Item: DotNet NgPlan;
        N: Integer;
    begin
        NewMock();
        U := NewUser('p1');
        Mock.AddUser(U);
        Mock.AddAssignedPlanToUser(U, NewPlan('One'));
        foreach Item in U.AssignedPlans do begin
            N += 1;
            Mock.AddAssignedPlanToUser(U, NewPlan('Other'));
        end;
    end;

    [Test]
    procedure AddInsideForeach_SkuPlans()
    var
        Sku: DotNet NgSku;
        Item: DotNet NgPlan;
        N: Integer;
    begin
        Sku := NewSku();
        Sku.ServicePlans().Add(NewPlan('One'));
        foreach Item in Sku.ServicePlans() do begin
            N += 1;
            Sku.ServicePlans().Add(NewPlan('Other'));
        end;
    end;

    [Test]
    procedure SkuPlansHeldAcrossAdd()
    var
        Sku: DotNet NgSku;
        P: DotNet NgList;
        Item: DotNet NgPlan;
        N: Integer;
    begin
        Sku := NewSku();
        P := Sku.ServicePlans();
        Sku.ServicePlans().Add(NewPlan('One'));
        foreach Item in P do
            N += 1;
    end;

    [Test]
    procedure SameObjectAddedTwice_Refused()
    var
        U: DotNet NgUser;
    begin
        NewMock();
        U := NewUser('d1');
        Mock.AddUser(U);
        Mock.AddUser(U);
    end;

}

// Served shapes of the collections. A separate codeunit that runs before every refusal: a test that runs after a refused
// step is flagged (ran-after-refused-step), and these must stay clean passes.
codeunit 88399 "NG Served Collection Tests"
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

    local procedure NewUser(ObjectId: Text): DotNet NgUser
    var
        U: DotNet NgUser;
    begin
        U := U.UserInfo();
        U.ObjectId := ObjectId;
        U.UserPrincipalName := ObjectId + '@x.test';
        U.Mail := ObjectId + '@x.test';
        exit(U);
    end;

    local procedure NewGroup(ObjectId: Text; Name: Text): DotNet NgGroup
    var
        G: DotNet NgGroup;
    begin
        G := G.GroupInfo();
        G.ObjectId := ObjectId;
        G.DisplayName := Name;
        exit(G);
    end;

    local procedure NewPlan(Name: Text): DotNet NgPlan
    var
        P: DotNet NgPlan;
    begin
        P := P.ServicePlanInfo();
        P.ServicePlanName := Name;
        exit(P);
    end;

    // The lookups themselves stay served for a user without groups (Y58 MockGraph_Groups, 'outsider is in group').
    [Test]
    procedure IsGroupMemberOfUserWithoutGroups_AnswersNo()
    begin
        NewMock();
        Mock.AddUser(NewUser('g2'));
        Mock.AddGroup(NewGroup('grp-a', 'Team A'));
        if Graph.IsGroupMember('g2', 'grp-a') then
            Error('outsider is in the group');
    end;

    // A by-value MockGraphQuery parameter of a caller that holds a mock: the callee fills the same mock, the caller reads it.
    [Test]
    procedure HeldMockPassedByValue_CalleeFillsTheSameMock_StaysServed()
    var
        Holder: Codeunit "NG Holder";
        Held: DotNet NgMock;
        G: DotNet NgGraph;
        Found: DotNet NgUser;
    begin
        Held := Held.MockGraphQuery();
        Holder.AddUserByValue(Held, NewUser('held-1'));
        G := G.GraphQuery(Held);
        Found := G.GetUserByObjectId('held-1');
        if Format(Found.ObjectId) <> 'held-1' then
            Error('wrong user %1', Found.ObjectId);
    end;

    // The pinned shape through a by-value pass-on: the empty caller variable is filled two calls down.
    [Test]
    procedure EmptyCaller_PassedOnByValue_CalleeAssigns_ReachesCaller()
    var
        Holder: Codeunit "NG Holder";
        Seen: DotNet NgMock;
    begin
        Holder.Make();
        Holder.PassOnByValue(Seen);
        if IsNull(Seen) then
            Error('the caller variable stayed empty');
    end;

    // Collections whose source did not change stay served.
    [Test]
    procedure ListHeldAcrossAnUnrelatedAdd_StaysServed()
    var
        Skus: DotNet NgList;
        Item: DotNet NgSku;
        N: Integer;
    begin
        NewMock();
        Skus := Mock.GetDirectorySubscribedSkus();
        Mock.AddUser(NewUser('u1'));
        foreach Item in Skus do
            N += 1;
        if N <> 0 then
            Error('skus %1', N);
    end;

    [Test]
    procedure AssignedPlansOfOneUser_AddToAnotherUser_StaysServed()
    var
        U1: DotNet NgUser;
        U2: DotNet NgUser;
        P: DotNet NgList;
        Item: DotNet NgPlan;
        N: Integer;
    begin
        NewMock();
        U1 := NewUser('p1');
        U2 := NewUser('p2');
        Mock.AddUser(U1);
        Mock.AddUser(U2);
        Mock.AddAssignedPlanToUser(U1, NewPlan('One'));
        P := Graph.GetUserAssignedPlans(U1);
        Mock.AddAssignedPlanToUser(U2, NewPlan('Two'));
        foreach Item in P do
            N += 1;
        if N <> 1 then
            Error('plans %1', N);
    end;

    [Test]
    procedure ListRereadAfterAdd_ShowsTheAdd()
    var
        U: DotNet NgUser;
        Item: DotNet NgPlan;
        N: Integer;
    begin
        NewMock();
        U := NewUser('p1');
        Mock.AddUser(U);
        foreach Item in U.AssignedPlans do
            N += 1;
        Mock.AddAssignedPlanToUser(U, NewPlan('One'));
        foreach Item in U.AssignedPlans do
            N += 10;
        if N <> 10 then
            Error('plans %1', N);
    end;
}
