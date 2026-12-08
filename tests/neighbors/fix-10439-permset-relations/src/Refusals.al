// The refusals of GetPermissionSetRelations that tenant rows reach (Tenant Permission Set Rel. rows the test writes): each shape the
// probe did not measure. Main refused the whole member, so each of these is refused on main and on head (no difference).
codeunit 54414 "NB39 Refusals"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Helper: DotNet NB10439Helper;

    local procedure Walk(Role: Text; Depth: Integer): Integer
    var
        Null: Guid;
        Arr: DotNet NB10439Relations;
    begin
        Arr := Helper.GetPermissionSetRelations(Role, Null, 1, Depth);
        exit(Arr.Length);
    end;

    local procedure InsertRel(AppId: Guid; RoleId: Code[20]; RelatedApp: Guid; RelatedRole: Code[20]; RelatedScope: Integer)
    var
        TenantRel: Record "Tenant Permission Set Rel.";
    begin
        TenantRel."App ID" := AppId;
        TenantRel."Role ID" := RoleId;
        TenantRel."Related App ID" := RelatedApp;
        TenantRel."Related Role ID" := RelatedRole;
        TenantRel."Related Scope" := RelatedScope;
        TenantRel.Type := 0;
        TenantRel.Insert();
    end;

    local procedure SomeApp(Last: Integer): Guid
    var
        Id: Guid;
    begin
        Evaluate(Id, '{104390a0-0000-4000-8000-0000000000c' + Format(Last) + '}');
        exit(Id);
    end;

    // The first difference of two sibling Role IDs is a character whose sort position nothing measured ('#').
    [Test]
    procedure Order_UnmeasuredCharacter_Refused()
    var
        Null: Guid;
    begin
        InsertRel(Null, 'NB39 RU', Null, 'NB39 A#', 1);
        InsertRel(Null, 'NB39 RU', Null, 'NB39 AB', 1);
        Walk('NB39 RU', 0);
    end;

    // Two siblings of one Role ID under two non-null App IDs.
    [Test]
    procedure Order_TwoNonNullAppIds_Refused()
    var
        Null: Guid;
    begin
        InsertRel(Null, 'NB39 RA', SomeApp(1), 'NB39 SIB', 1);
        InsertRel(Null, 'NB39 RA', SomeApp(2), 'NB39 SIB', 1);
        Walk('NB39 RA', 0);
    end;

    // A Tenant row that sits under a non-null App ID, asked for with the null App ID.
    [Test]
    procedure TenantRow_NonNullApp_Refused()
    var
        Null: Guid;
    begin
        InsertRel(SomeApp(1), 'NB39 RN', Null, 'NB39 SIB', 1);
        Walk('NB39 RN', 0);
    end;

    // Rows of one Role ID under two App IDs.
    [Test]
    procedure RowsUnderTwoAppIds_Refused()
    var
        Null: Guid;
    begin
        InsertRel(Null, 'NB39 RT', Null, 'NB39 SIB', 1);
        InsertRel(SomeApp(1), 'NB39 RT', Null, 'NB39 SIB', 1);
        Walk('NB39 RT', 0);
    end;

    [Test]
    procedure GetValue_OutOfRange_Refused()
    var
        Null: Guid;
        Arr: DotNet NB10439Relations;
        Rel: DotNet NB10439Relation;
    begin
        InsertRel(Null, 'NB39 RG', Null, 'NB39 SIB', 1);
        Arr := Helper.GetPermissionSetRelations('NB39 RG', Null, 1, 0);
        Rel := Arr.GetValue(1);
    end;
}
