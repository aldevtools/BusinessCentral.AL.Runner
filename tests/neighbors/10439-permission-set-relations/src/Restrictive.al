// The cells of corpus PR 2029 ran under TestPermissions = Disabled without an active mock. A Restrictive codeunit
// reaches the member too; the probe measured no restricted user, so these cells probe BC and the runtime refuses them
// (review of PR 10443, HIGH 2).
codeunit 54420 "NB39 Restrictive"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Helper: DotNet NB10439Helper;

    local procedure InsertRel(RoleId: Code[20]; RelatedRole: Code[20]; RelatedScope: Integer)
    var
        Rel: Record "Tenant Permission Set Rel.";
        Null: Guid;
    begin
        Rel."App ID" := Null;
        Rel."Role ID" := RoleId;
        if RelatedScope = 0 then
            Evaluate(Rel."Related App ID", '7c2e9a41-0b3d-4f6e-8a12-104390000001')
        else
            Rel."Related App ID" := Null;
        Rel."Related Role ID" := RelatedRole;
        Rel."Related Scope" := RelatedScope;
        Rel.Type := 0;
        Rel.Insert();
    end;

    [Test]
    procedure ServedUnderRestrictive()
    var
        Arr: DotNet NB10439Relations;
        App: Guid;
    begin
        Evaluate(App, '7c2e9a41-0b3d-4f6e-8a12-104390000001');
        Arr := Helper.GetPermissionSetRelations('NB39 ROOT', App, 0, 0);
        if Arr.Length <> 3 then
            Error('read %1 relations', Arr.Length);
    end;

    [Test]
    procedure ServedUnderRestrictive_TenantOnly()
    var
        Arr: DotNet NB10439Relations;
        Null: Guid;
    begin
        InsertRel('NB39 TA', 'NB39 TB', 1);
        Arr := Helper.GetPermissionSetRelations('NB39 TA', Null, 1, 0);
        if Arr.Length <> 1 then
            Error('read %1 relations', Arr.Length);
    end;

    [Test]
    procedure ServedUnderRestrictive_Both()
    var
        Arr: DotNet NB10439Relations;
        Null: Guid;
    begin
        InsertRel('NB39 TALL', 'NB39 ROOT', 0);
        Arr := Helper.GetPermissionSetRelations('NB39 TALL', Null, 1, 1);
        if Arr.Length <> 4 then
            Error('read %1 relations', Arr.Length);
    end;
}
