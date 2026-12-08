permissionsetextension 54410 "NB39X EXT MAIN1" extends "NB39X X1"
{
    IncludedPermissionSets = "NB39X ADD2";
}

permissionsetextension 54411 "NB39X EXT MAIN2" extends "NB39X X2"
{
    IncludedPermissionSets = "NB39X ADD1";
}

permissionset 54412 "NB39X TENANTLIKE"
{
    Assignable = true;
    IncludedPermissionSets = "NB39X X2";
}

// BC does not compile a name twice in one list or a set both included and excluded (corpus-pr2029 must-not-compile 4020-4027); this
// mix of a repeat and an exclude is the shape the sema check does not judge, so the run reaches the rows and refuses.
permissionset 54415 "NB39X MIXED"
{
    Assignable = true;
    IncludedPermissionSets = "NB39X LEAF", "NB39X LEAF";
    ExcludedPermissionSets = "NB39X LEAF";
}

codeunit 54413 "NB39 Other App Extensions"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Helper: DotNet NB10439Helper;

    local procedure FixtureApp(): Guid
    var
        Id: Guid;
    begin
        Evaluate(Id, '{104390a0-0000-4000-8000-0000000000a1}');
        exit(Id);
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
    procedure NoExtension()
    begin
        Check('1:NB39X X0>NB39X LEAF/0/0;', Walk('NB39X X0', FixtureApp(), 0, 1));
    end;

    [Test]
    procedure ExtendedByOneOtherApp()
    begin
        Check('2:NB39X X1>NB39X ADD2/0/0;NB39X X1>NB39X LEAF/0/0;', Walk('NB39X X1', FixtureApp(), 0, 1));
    end;

    [Test]
    procedure ExtendedByTwoOtherApps()
    begin
        Check(
            '3:NB39X X2>NB39X ADD1/0/0;NB39X X2>NB39X ADD2/0/0;NB39X X2>NB39X LEAF/0/0;',
            Walk('NB39X X2', FixtureApp(), 0, 1));
    end;

    [Test]
    procedure ExtendedSetUnderAnotherSet()
    begin
        Check(
            '4:NB39X TENANTLIKE>NB39X X2/0/0;NB39X X2>NB39X ADD1/0/1;NB39X X2>NB39X ADD2/0/1;NB39X X2>NB39X LEAF/0/1;',
            Walk('NB39X TENANTLIKE', Own(), 0, 2));
    end;

    local procedure Own(): Guid
    var
        Info: ModuleInfo;
    begin
        NavApp.GetCurrentModuleInfo(Info);
        exit(Info.Id);
    end;

    [Test]
    procedure UnrelatedSetWithoutSingleTarget_DoesNotBlock()
    begin
        Check('1:NB39X X0>NB39X LEAF/0/0;', Walk('NB39X X0', FixtureApp(), 0, 1));
    end;

    [Test]
    procedure SetNamingTwoSets_Refused()
    begin
        Walk('NB39X USESTWIN', ExtensionApp(), 0, 1);
    end;

    [Test]
    procedure RepeatedAndExcludedName_Refused()
    begin
        Walk('NB39X MIXED', ExtensionApp(), 0, 1);
    end;

    local procedure ExtensionApp(): Guid
    var
        Id: Guid;
    begin
        Evaluate(Id, '{104390a0-0000-4000-8000-0000000000b1}');
        exit(Id);
    end;

    [Test]
    procedure TableReadOfExtendedSet_Refused()
    var
        Rel: Record "Metadata Permission Set Rel.";
    begin
        Rel.SetRange("Role ID", 'NB39X X1');
        if Rel.FindFirst() then;
    end;
}

permissionsetextension 54415 "NB39X EXT MAIN DUP2" extends "NB39X DUP2" { IncludedPermissionSets = "NB39X ADD1"; }

permissionset 54416 "NB39 SAMEBASE" { Assignable = true; IncludedPermissionSets = "NB39X LEAF"; }

permissionsetextension 54417 "NB39 EXT SAME" extends "NB39 SAMEBASE" { IncludedPermissionSets = "NB39X LEAF"; }

codeunit 54418 "NB39 Duplicate Includes"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Helper: DotNet NB10439Helper;

    local procedure Walk(Role: Text; App: Guid): Text
    var
        Arr: DotNet NB10439Relations;
        Rel: DotNet NB10439Relation;
        Result: Text;
        I: Integer;
    begin
        Arr := Helper.GetPermissionSetRelations(Role, App, 0, 0);
        for I := 0 to Arr.Length - 1 do begin
            Rel := Arr.GetValue(I);
            Result += StrSubstNo('%1>%2/%3;', Rel.RoleId, Rel.RelatedRoleId, Rel.RelationType);
        end;
        exit(Format(Arr.Length) + ':' + Result);
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('Expected %1 but got %2', Expected, Actual);
    end;

    local procedure FixtureApp(): Guid
    var
        Id: Guid;
    begin
        Evaluate(Id, '{104390a0-0000-4000-8000-0000000000a1}');
        exit(Id);
    end;

    local procedure Own(): Guid
    var
        Info: ModuleInfo;
    begin
        NavApp.GetCurrentModuleInfo(Info);
        exit(Info.Id);
    end;

    [Test]
    procedure IncludeOfBaseAndExtension_OneItem()
    begin
        Check('1:NB39X DUPB>NB39X LEAF/0;', Walk('NB39X DUPB', FixtureApp()));
    end;

    [Test]
    procedure IncludeOfTwoExtensions_OneItem()
    begin
        Check('2:NB39X DUP2>NB39X ADD1/0;NB39X DUP2>NB39X LEAF/0;', Walk('NB39X DUP2', FixtureApp()));
    end;

    [Test]
    procedure ExtensionIncludesExcludedSet_ExcludeStays()
    begin
        Check('1:NB39X DUPX>NB39X ADD1/1;', Walk('NB39X DUPX', FixtureApp()));
    end;

    [Test]
    procedure IncludeOfSameAppExtension_OneItem()
    begin
        Check('1:NB39 SAMEBASE>NB39X LEAF/0;', Walk('NB39 SAMEBASE', Own()));
    end;
}
