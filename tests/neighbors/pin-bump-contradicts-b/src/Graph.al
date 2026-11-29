// GraphQuery on a tier without Entra ID (graph-no-directory-members; pinned by
// tests/al-language-onprem-dotnet/dotnet/graph-mock/Y93GraphNoDirectory.al).
dotnet
{
    assembly("Microsoft.Dynamics.Nav.AzureADGraphClient")
    {
        type("Microsoft.Dynamics.Nav.AzureADGraphClient.GraphQuery"; PbcbGraphQuery) { }
    }
    assembly("Microsoft.Dynamics.Nav.LicensingService.Model")
    {
        type("Microsoft.Dynamics.Nav.LicensingService.Model.UserInfo"; PbcbUserInfo) { }
    }
}

codeunit 58702 "PBCB Graph Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Graph_GetUserByObjectId_Raises()
    var
        G: DotNet PbcbGraphQuery;
        U: DotNet PbcbUserInfo;
    begin
        G := G.GraphQuery();
        asserterror U := G.GetUserByObjectId('');
        if GetLastErrorCode() <> 'DotNetInvoke:NullReference' then
            Error('code %1', GetLastErrorCode());
    end;

    [Test]
    procedure Graph_NullUserInfo_ObjectId_Raises()
    var
        U: DotNet PbcbUserInfo;
        S: Text;
    begin
        asserterror S := Format(U.ObjectId());
        if GetLastErrorCode() <> 'DotNetVariableNotCreated' then
            Error('code %1', GetLastErrorCode());
    end;
}
