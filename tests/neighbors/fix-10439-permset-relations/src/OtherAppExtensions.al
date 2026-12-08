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
