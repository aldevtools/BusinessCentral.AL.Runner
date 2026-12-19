// Active mock permission cells (review of PR 10443, HIGH 2): full, direct-only, indirect-only and missing grants, each
// relation table alone and a walk that reaches both. The probe measured only TestPermissions = Disabled with no set
// assigned; the runtime refuses these states until BC measures them.
permissionset 54436 "NB39 P FULL"
{
    Assignable = true;
    Permissions = tabledata "Metadata Permission Set Rel." = RIMD, tabledata "Tenant Permission Set Rel." = RIMD;
}
permissionset 54437 "NB39 P DIRECT"
{
    Assignable = true;
    Permissions = tabledata "Metadata Permission Set Rel." = R, tabledata "Tenant Permission Set Rel." = R;
}
permissionset 54438 "NB39 P INDIRECT"
{
    Assignable = true;
    Permissions = tabledata "Metadata Permission Set Rel." = r, tabledata "Tenant Permission Set Rel." = r;
}
permissionset 54439 "NB39 P METADIRECT"
{
    Assignable = true;
    Permissions = tabledata "Metadata Permission Set Rel." = R;
}
permissionset 54440 "NB39 P TENANTDIRECT"
{
    Assignable = true;
    Permissions = tabledata "Tenant Permission Set Rel." = R;
}
permissionset 54441 "NB39 P METAINDIRECT"
{
    Assignable = true;
    Permissions = tabledata "Metadata Permission Set Rel." = r;
}
permissionset 54442 "NB39 P TENANTINDIRECT"
{
    Assignable = true;
    Permissions = tabledata "Tenant Permission Set Rel." = r;
}
permissionset 54443 "NB39 P MISSING"
{
    Assignable = true;
}

codeunit 54450 "NB39 Permission Sessions"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Helper: DotNet NB10439Helper;

    local procedure Own(): Guid
    var
        Info: ModuleInfo;
    begin
        NavApp.GetCurrentModuleInfo(Info);
        exit(Info.Id);
    end;

    local procedure EnsureTenant(RoleId: Code[20]; RelatedRole: Code[20]; RelatedScope: Integer)
    var
        Rel: Record "Tenant Permission Set Rel.";
        Null: Guid;
    begin
        Rel.SetRange("Role ID", RoleId);
        Rel.SetRange("Related Role ID", RelatedRole);
        if Rel.FindFirst() then
            exit;
        Rel.Init();
        Rel."App ID" := Null;
        Rel."Role ID" := RoleId;
        if RelatedScope = 0 then
            Rel."Related App ID" := Own()
        else
            Rel."Related App ID" := Null;
        Rel."Related Role ID" := RelatedRole;
        Rel."Related Scope" := RelatedScope;
        Rel.Type := 0;
        Rel.Insert();
    end;

    local procedure WalkShape(Shape: Integer): Integer
    var
        Arr: DotNet NB10439Relations;
        Null: Guid;
    begin
        case Shape of
            0:
                Arr := Helper.GetPermissionSetRelations('NB39 ROOT', Own(), 0, 0);
            1:
                begin
                    EnsureTenant('NB39 TA', 'NB39 TB', 1);
                    Arr := Helper.GetPermissionSetRelations('NB39 TA', Null, 1, 0);
                end;
            2:
                begin
                    EnsureTenant('NB39 TALL', 'NB39 ROOT', 0);
                    Arr := Helper.GetPermissionSetRelations('NB39 TALL', Null, 1, 1);
                end;
        end;
        exit(Arr.Length);
    end;

    local procedure Observed(Grant: Text): Text
    var
        P: DotNet NB10439PermHelper;
        S: Text;
    begin
        P := P.PermissionTestHelper();
        P.AddEffectivePermissionSet(Grant);
        S := 'm=' + Format(WalkShape(0));
        S += ';t=' + Format(WalkShape(1));
        S += ';b=' + Format(WalkShape(2));
        P.Clear();
        exit(S);
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('Expected %1 but got %2', Expected, Actual);
    end;

    [Test]
    procedure Disabled_AllShapes()
    begin
        Check('m=3;t=1;b=4', 'm=' + Format(WalkShape(0)) + ';t=' + Format(WalkShape(1)) + ';b=' + Format(WalkShape(2)));
    end;

    [Test]
    procedure MockFull_AllShapes()
    begin
        Check('m=3;t=1;b=4', Observed('NB39 P FULL'));
    end;

    [Test]
    procedure MockDirectOnly_AllShapes()
    begin
        Check('m=3;t=1;b=4', Observed('NB39 P DIRECT'));
    end;

    [Test]
    procedure MockIndirectOnly_AllShapes()
    begin
        Check('m=3;t=1;b=4', Observed('NB39 P INDIRECT'));
    end;

    [Test]
    procedure MockMissing_AllShapes()
    begin
        Check('m=3;t=1;b=4', Observed('NB39 P MISSING'));
    end;

    [Test]
    procedure MockMetadataOnly_AllShapes()
    begin
        Check('m=3;t=1;b=4', Observed('NB39 P METADIRECT'));
    end;

    [Test]
    procedure MockTenantOnly_AllShapes()
    begin
        Check('m=3;t=1;b=4', Observed('NB39 P TENANTDIRECT'));
    end;

    [Test]
    procedure MockMetadataOnlyIndirect_AllShapes()
    begin
        Check('m=3;t=1;b=4', Observed('NB39 P METAINDIRECT'));
    end;

    [Test]
    procedure MockTenantOnlyIndirect_AllShapes()
    begin
        Check('m=3;t=1;b=4', Observed('NB39 P TENANTINDIRECT'));
    end;
}
