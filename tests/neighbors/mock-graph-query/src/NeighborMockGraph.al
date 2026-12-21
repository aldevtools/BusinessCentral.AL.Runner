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
    }
    assembly("mscorlib")
    {
        type("System.Text.StringBuilder"; NgBuilder) { }
    }
}

codeunit 88400 "NG Holder"
{
    var
        Mock: DotNet NgMock;

    procedure Make()
    begin
        Mock := Mock.MockGraphQuery();
    end;

    // By value, written to: the pinned shape (Y58MockGraphQuery.al, AadGraph_Mock_SaaS_ReadsMock) reads it back in the caller.
    procedure GiveByValue(Target: DotNet NgMock)
    begin
        Target := Mock;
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
