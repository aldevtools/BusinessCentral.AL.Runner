// Reads of system tables under a permission set that names none of them (al-runner issue 7854). Each test codeunit holds one
// cell: it lowers the session as Permissions Mock.Set does ('All Objects', then one set), reads inside asserterror from a local
// procedure of the test codeunit, and fails with the error text and code: 'STR ok <result>|Dialog' when the read went through,
// BC's permission error when it did not. One codeunit per cell, so a cell the runner refuses leaves no lowered session to the
// next one.
dotnet
{
    assembly("Microsoft.Dynamics.Nav.PermissionTestHelper")
    {
        type("Microsoft.Dynamics.Nav.Runtime.PermissionTestHelper"; "PermissionTestHelper") { }
    }
}

table 78540 "STR Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

// The narrow set: the own table only.
permissionset 78541 "STR Own Only"
{
    Assignable = true;
    Permissions = tabledata "STR Row" = R;
}

// A stand-in for the set Permissions Mock.Set assigns first: Execute on every object kind.
permissionset 78547 "All Objects"
{
    Assignable = true;
    Permissions = table * = X, report * = X, codeunit * = X, page * = X, xmlport * = X, query * = X;
}

// A second set that grants another system table.
permissionset 78548 "STR Other System"
{
    Assignable = true;
    Permissions = tabledata "Tenant Permission" = R;
}

// One set that names the own table and another system table.
permissionset 78549 "STR Own And System"
{
    Assignable = true;
    Permissions = tabledata "STR Row" = R, tabledata "Tenant Permission" = R;
}

// Read granted on the tables read here.
permissionset 78542 "STR Grant"
{
    Assignable = true;
    Permissions = tabledata "STR Row" = R, tabledata User = R, tabledata "Access Control" = R;
}

// Indirect Read on User.
permissionset 78543 "STR User Indirect"
{
    Assignable = true;
    Permissions = tabledata "STR Row" = R, tabledata User = r;
}

// Insert on User, no Read.
permissionset 78544 "STR User Insert"
{
    Assignable = true;
    Permissions = tabledata "STR Row" = R, tabledata User = I;
}

// The narrow set again, extended below: AL lets an app extend its own set (the corpus does it, for example
// tests/al-language/permissions/permission-sets/Y69PermSets.al:179 extends a set of the same app).
permissionset 78560 "STR Own Extended"
{
    Assignable = true;
    Permissions = tabledata "STR Row" = R;
}

// An extension of that set that grants another system table.
permissionsetextension 78561 "STR Own Extension" extends "STR Own Extended"
{
    Permissions = tabledata "Tenant Permission" = R;
}

// App code that reads: not a test codeunit.
codeunit 78545 "STR Reader"
{
    procedure UserIsEmpty(): Text
    var
        U: Record User;
    begin
        exit(Format(U.IsEmpty()));
    end;

    procedure AccessControlIsEmpty(): Text
    var
        A: Record "Access Control";
    begin
        exit(Format(A.IsEmpty()));
    end;
}

// The cell framing every test codeunit shares: set the role, run the read, clear the role, fail with what was observed.
codeunit 78546 "STR Lower"
{
    var
        H: DotNet PermissionTestHelper;

    procedure SetOnly(Role: Code[20])
    begin
        H := H.PermissionTestHelper();
        H.Clear();
        H.AddEffectivePermissionSet('All Objects');
        H.AddEffectivePermissionSet(Role);
    end;

    procedure SetTwo(Role: Code[20]; Other: Code[20])
    begin
        SetOnly(Role);
        H.AddEffectivePermissionSet(Other);
    end;

    procedure Restore()
    begin
        H.Clear();
    end;
}

codeunit 78550 "STR Cell 01"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Through_AccessControl_IsEmpty()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "Access Control";
        Result: Text;
    begin
        Result := Format(R.IsEmpty());
        Error('STR ok %1', Result);
    end;
}

codeunit 78551 "STR Cell 02"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Through_AccessControl_FindFirst()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "Access Control";
        Result: Text;
    begin
        Result := Format(R.FindFirst());
        Error('STR ok %1', Result);
    end;
}

codeunit 78552 "STR Cell 03"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Through_Integer_FindFirst()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record Integer;
        Result: Text;
    begin
        Result := Format(R.FindFirst()) + ' ' + Format(R.Number);
        Error('STR ok %1', Result);
    end;
}

codeunit 78553 "STR Cell 04"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Through_PermissionSet_IsEmpty()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "Permission Set";
        Result: Text;
    begin
        Result := Format(R.IsEmpty());
        Error('STR ok %1', Result);
    end;
}

codeunit 78554 "STR Cell 05"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Through_CodeCoverage_FindFirst()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "Code Coverage";
        Result: Text;
    begin
        Result := Format(R.FindFirst());
        Error('STR ok %1', Result);
    end;
}

codeunit 78555 "STR Cell 06"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Denied_User_IsEmpty()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record User;
        Result: Text;
    begin
        Result := Format(R.IsEmpty());
        Error('STR ok %1', Result);
    end;
}

codeunit 78556 "STR Cell 07"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Denied_User_FindFirst()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record User;
        Result: Text;
    begin
        Result := Format(R.FindFirst());
        Error('STR ok %1', Result);
    end;
}

codeunit 78557 "STR Cell 08"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Denied_ServerInstance_FindFirst()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "Server Instance";
        Result: Text;
    begin
        Result := Format(R.FindFirst());
        Error('STR ok %1', Result);
    end;
}

codeunit 78558 "STR Cell 09"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Denied_TenantWebService_IsEmpty()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "Tenant Web Service";
        Result: Text;
    begin
        Result := Format(R.IsEmpty());
        Error('STR ok %1', Result);
    end;
}

codeunit 78559 "STR Cell 10"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Denied_UserPersonalization_FindFirst()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "User Personalization";
        Result: Text;
    begin
        Result := Format(R.FindFirst());
        Error('STR ok %1', Result);
    end;
}

codeunit 78560 "STR Cell 11"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure DeniedEmpty_ScheduledTask_IsEmpty()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "Scheduled Task";
        Result: Text;
    begin
        Result := Format(R.IsEmpty());
        Error('STR ok %1', Result);
    end;
}

codeunit 78561 "STR Cell 12"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure DeniedEmpty_TenantMedia_FindFirst()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "Tenant Media";
        Result: Text;
    begin
        Result := Format(R.FindFirst());
        Error('STR ok %1', Result);
    end;
}

codeunit 78562 "STR Cell 13"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure DeniedEmpty_TenantMedia_IsEmpty()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "Tenant Media";
        Result: Text;
    begin
        Result := Format(R.IsEmpty());
        Error('STR ok %1', Result);
    end;
}

codeunit 78563 "STR Cell 14"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_User_FindSet()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record User;
        Result: Text;
    begin
        Result := Format(R.FindSet());
        Error('STR ok %1', Result);
    end;
}

codeunit 78564 "STR Cell 15"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_User_FindLast()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record User;
        Result: Text;
    begin
        Result := Format(R.FindLast());
        Error('STR ok %1', Result);
    end;
}

codeunit 78565 "STR Cell 16"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_User_Get()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record User;
        Result: Text;
    begin
        Result := Format(R.Get(UserSecurityId()));
        Error('STR ok %1', Result);
    end;
}

codeunit 78566 "STR Cell 17"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_User_SetRange_FindFirst()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record User;
        Result: Text;
    begin
        R.SetRange("User Name", UserId());
        Result := Format(R.FindFirst());
        Error('STR ok %1', Result);
    end;
}

codeunit 78567 "STR Cell 18"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_User_FilterGroup2_IsEmpty()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record User;
        Result: Text;
    begin
        R.FilterGroup(2);
        R.SetRange("User Name", UserId());
        R.FilterGroup(0);
        Result := Format(R.IsEmpty());
        Error('STR ok %1', Result);
    end;
}

codeunit 78568 "STR Cell 19"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_AccessControl_SetRange_IsEmpty()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "Access Control";
        Result: Text;
    begin
        R.SetRange("Role ID", 'STR');
        Result := Format(R.IsEmpty());
        Error('STR ok %1', Result);
    end;
}

codeunit 78569 "STR Cell 20"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_User_RecordRef_FindFirst()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: RecordRef;
        Result: Text;
    begin
        R.Open(Database::User);
        Result := Format(R.FindFirst());
        Error('STR ok %1', Result);
    end;
}

codeunit 78570 "STR Cell 21"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_AccessControl_RecordRef_IsEmpty()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: RecordRef;
        Result: Text;
    begin
        R.Open(Database::"Access Control");
        Result := Format(R.IsEmpty());
        Error('STR ok %1', Result);
    end;
}

codeunit 78571 "STR Cell 22"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_AccessControl_FindSet()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "Access Control";
        Result: Text;
    begin
        Result := Format(R.FindSet());
        Error('STR ok %1', Result);
    end;
}

codeunit 78572 "STR Cell 23"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_AccessControl_Count()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "Access Control";
        Result: Text;
    begin
        Result := Format(R.Count() >= 0);
        Error('STR ok %1', Result);
    end;
}

codeunit 78573 "STR Cell 24"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_User_FindFirst_Statement()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record User;
        Result: Text;
    begin
        R.FindFirst();
        Error('STR ok %1', Result);
    end;
}

codeunit 78574 "STR Cell 25"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_Company_FindFirst()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record Company;
        Result: Text;
    begin
        Result := Format(R.FindFirst());
        Error('STR ok %1', Result);
    end;
}

codeunit 78575 "STR Cell 26"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_User_ReadByAppCode()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        Reader: Codeunit "STR Reader";
        Result: Text;
    begin
        Result := Reader.UserIsEmpty();
        Error('STR ok %1', Result);
    end;
}

codeunit 78576 "STR Cell 27"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_AccessControl_ReadByAppCode()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        Reader: Codeunit "STR Reader";
        Result: Text;
    begin
        Result := Reader.AccessControlIsEmpty();
        Error('STR ok %1', Result);
    end;
}

codeunit 78577 "STR Cell 28"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_User_MarkedOnly_IsEmpty()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record User;
        Result: Text;
    begin
        R.MarkedOnly(true);
        Result := Format(R.IsEmpty());
        Error('STR ok %1', Result);
    end;
}

codeunit 78578 "STR Cell 29"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_User_Temporary_FindFirst()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record User temporary;
        Result: Text;
    begin
        Result := Format(R.FindFirst());
        Error('STR ok %1', Result);
    end;
}

codeunit 78579 "STR Cell 30"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_User_DeleteAll()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record User;
        Result: Text;
    begin
        Result := Format(R.Count());
        R.DeleteAll();
        Error('STR ok %1', Result);
    end;
}

codeunit 78580 "STR Cell 31"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_User_IndirectSet_IsEmpty()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR User Indirect');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record User;
        Result: Text;
    begin
        Result := Format(R.IsEmpty());
        Error('STR ok %1', Result);
    end;
}

codeunit 78581 "STR Cell 32"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_User_InsertOnlySet_IsEmpty()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR User Insert');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record User;
        Result: Text;
    begin
        Result := Format(R.IsEmpty());
        Error('STR ok %1', Result);
    end;
}

codeunit 78582 "STR Cell 33"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_User_Granted_IsEmpty()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Grant');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record User;
        Result: Text;
    begin
        Result := Format(R.IsEmpty());
        Error('STR ok %1', Result);
    end;
}

codeunit 78583 "STR Cell 34"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_AccessControl_Granted_FindFirst()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Grant');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "Access Control";
        Result: Text;
    begin
        Result := Format(R.FindFirst());
        Error('STR ok %1', Result);
    end;
}

codeunit 78584 "STR Cell 35"
{
    Subtype = Test;
    TestPermissions = Disabled;
    Permissions = tabledata User = R;

    [Test]
    procedure Neighbor_User_ObjectPermissions_IsEmpty()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record User;
        Result: Text;
    begin
        Result := Format(R.IsEmpty());
        Error('STR ok %1', Result);
    end;
}

// A control that passes on every major and both binaries: Read granted on User, the value not observed.
codeunit 78585 "STR Cell 36"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Control_User_Granted_IsEmpty_Passes()
    var
        Lower: Codeunit "STR Lower";
        R: Record User;
    begin
        Lower.SetOnly('STR Grant');
        if R.IsEmpty() then;
        Lower.Restore();
    end;
}

codeunit 78586 "STR Cell 37"
{
    Subtype = Test;

    [Test]
    procedure Neighbor_User_DefaultTestPermissions_IsEmpty()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record User;
        Result: Text;
    begin
        Result := Format(R.IsEmpty());
        Error('STR ok %1', Result);
    end;
}

codeunit 78587 "STR Cell 38"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_User_TwoSets_IsEmpty()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetTwo('STR Own Only', 'STR Other System');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record User;
        Result: Text;
    begin
        Result := Format(R.IsEmpty());
        Error('STR ok %1', Result);
    end;
}

codeunit 78588 "STR Cell 39"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_User_SetNamesSystemTable_IsEmpty()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own And System');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record User;
        Result: Text;
    begin
        Result := Format(R.IsEmpty());
        Error('STR ok %1', Result);
    end;
}

codeunit 78589 "STR Cell 40"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Neighbor_User_ExtendedSet_IsEmpty()
    var
        Lower: Codeunit "STR Lower";
        Observed: Text;
    begin
        Lower.SetOnly('STR Own Extended');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Lower.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record User;
        Result: Text;
    begin
        Result := Format(R.IsEmpty());
        Error('STR ok %1', Result);
    end;
}
