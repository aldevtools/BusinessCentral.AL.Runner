codeunit 54400 "NB39 Relations"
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

    local procedure Walk(Role: Text; App: Guid; Scope: Integer; Depth: Integer): Text
    var
        Arr: DotNet NB10439Relations;
        Rel: DotNet NB10439Relation;
        Result: Text;
        I: Integer;
    begin
        Arr := Helper.GetPermissionSetRelations(Role, App, Scope, Depth);
        for I := 0 to Arr.Length - 1 do begin
            Rel := Arr.GetValue(I);
            Result += StrSubstNo('%1>%2/%3/%4;', Rel.RoleId, Rel.RelatedRoleId, Rel.RelationType, Rel.Indent);
        end;
        exit(Format(Arr.Length) + ':' + Result);
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('Expected %1 but got %2', Expected, Actual);
    end;

    [Test]
    procedure DepthFirst_SiblingsByRoleId()
    begin
        Check('5:NB39 ROOT>NB39 EXCL/1/0;NB39 EXCL>NB39 EXCLCHILD/0/1;NB39 ROOT>NB39 MID/0/0;NB39 MID>NB39 ALEAF/0/1;NB39 ROOT>NB39 ZLEAF/0/0;',
            Walk('NB39 ROOT', Own(), 0, 5));
    end;

    [Test]
    procedure DepthZero_OwnRelationsOnly()
    begin
        Check('3:NB39 ROOT>NB39 EXCL/1/0;NB39 ROOT>NB39 MID/0/0;NB39 ROOT>NB39 ZLEAF/0/0;', Walk('NB39 ROOT', Own(), 0, 0));
    end;

    [Test]
    procedure NegativeDepth_Empty()
    begin
        Check('0:', Walk('NB39 ROOT', Own(), 0, -1));
    end;

    [Test]
    procedure UnknownRole_Empty()
    begin
        Check('0:', Walk('NB39 NOSUCH', Own(), 0, 3));
    end;

    [Test]
    procedure RoleWithoutCase()
    begin
        Check('3:NB39 ROOT>NB39 EXCL/1/0;NB39 ROOT>NB39 MID/0/0;NB39 ROOT>NB39 ZLEAF/0/0;', Walk('nb39 root', Own(), 0, 0));
    end;

    [Test]
    procedure UnknownScope_Errors()
    begin
        asserterror Walk('NB39 ROOT', Own(), 2, 0);
        if GetLastErrorCode <> 'DotNetInvoke:NotImplemented' then
            Error('Wrong error code %1', GetLastErrorCode);
    end;

    // 27.5 and 28.5 ignore an App ID that is not the set's app and answer its relations (the test of the major that BC does
    // not give fails: both tests run on every major).
    [Test]
    procedure NullAppForMetadataSet_Ignored27And28()
    var
        Null: Guid;
    begin
        Check('3:NB39 ROOT>NB39 EXCL/1/0;NB39 ROOT>NB39 MID/0/0;NB39 ROOT>NB39 ZLEAF/0/0;', Walk('NB39 ROOT', Null, 0, 0));
    end;

    // 29.0 answers none.
    [Test]
    procedure NullAppForMetadataSet_None29()
    var
        Null: Guid;
    begin
        Check('0:', Walk('NB39 ROOT', Null, 0, 0));
    end;

    [Test]
    procedure TenantScope_NoRowsForMetadataSet()
    var
        Null: Guid;
    begin
        Check('0:', Walk('NB39 ROOT', Null, 1, 3));
    end;

    [Test]
    procedure TenantScope_ChainAndCycle()
    var
        Null: Guid;
    begin
        InsertRel('NB39 TA', 'NB39 TB');
        InsertRel('NB39 TB', 'NB39 TA');
        Check('1:NB39 TA>NB39 TB/0/0;', Walk('NB39 TA', Null, 1, 4));
    end;

    [Test]
    procedure Status_Refused()
    var
        Arr: DotNet NB10439Relations;
        Rel: DotNet NB10439Relation;
        Dummy: Integer;
    begin
        Arr := Helper.GetPermissionSetRelations('NB39 ROOT', Own(), 0, 0);
        Rel := Arr.GetValue(0);
        Dummy := Rel.Status;
    end;

    local procedure InsertRel(RoleId: Code[20]; RelatedRole: Code[20])
    var
        TenantRel: Record "Tenant Permission Set Rel.";
        Null: Guid;
    begin
        TenantRel."App ID" := Null;
        TenantRel."Role ID" := RoleId;
        TenantRel."Related App ID" := Null;
        TenantRel."Related Role ID" := RelatedRole;
        TenantRel."Related Scope" := 1;
        TenantRel.Type := 0;
        TenantRel.Insert();
    end;
}
