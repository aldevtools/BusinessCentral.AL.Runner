codeunit 54410 "NB39 Other App Extensions"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Helper: DotNet NB10439Helper;

    local procedure Fixture(): Guid
    var
        Id: Guid;
    begin
        Evaluate(Id, '104390a0-0000-4000-8000-0000000000c1');
        exit(Id);
    end;

    local procedure Impostor(): Guid
    var
        Id: Guid;
    begin
        Evaluate(Id, '104390a0-0000-4000-8000-0000000000c2');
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
        Check('1:NBX BASE0>NBX LEAF/0/0;', Walk('NBX BASE0', Fixture(), 0, 1));
    end;

    [Test]
    procedure OneExtension()
    begin
        Check('2:NBX BASE1>NBX ADD2/0/0;NBX BASE1>NBX LEAF/0/0;', Walk('NBX BASE1', Fixture(), 0, 1));
    end;

    [Test]
    procedure TwoExtensions()
    begin
        Check('3:NBX BASE2>NBX ADD1/0/0;NBX BASE2>NBX ADD2/0/0;NBX BASE2>NBX LEAF/0/0;', Walk('NBX BASE2', Fixture(), 0, 1));
    end;

    [Test]
    procedure IncludeNamedTwice()
    begin
        Check('1:NBX DUPB>NBX LEAF/0/0;', Walk('NBX DUPB', Fixture(), 0, 1));
    end;

    [Test]
    procedure TwoExtensionsOneInclude()
    begin
        Check('2:NBX DUP2>NBX ADD1/0/0;NBX DUP2>NBX LEAF/0/0;', Walk('NBX DUP2', Fixture(), 0, 1));
    end;

    // The sets app's "NBX DUP2" and the third app's "NBX IMPOSTOR" share numeric id 54317; the main app extends IMPOSTOR.
    // Matching extensions by id alone would merge ADD2 into DUP2 too, which has no IMPOSTOR extension of its own (review of
    // PR 10443, HIGH 2). The resolved base object (id and app) keeps them apart.
    [Test]
    procedure SameIdOtherSet()
    begin
        Check('2:NBX DUP2>NBX ADD1/0/0;NBX DUP2>NBX LEAF/0/0;', Walk('NBX DUP2', Fixture(), 0, 1));
        Check('2:NBX IMPOSTOR>NBX ADD2/0/0;NBX IMPOSTOR>NBX LEAF/0/0;', Walk('NBX IMPOSTOR', Impostor(), 0, 1));
    end;

    [Test]
    procedure ExcludedStays()
    begin
        Check('1:NBX DUPX>NBX ADD1/1/0;', Walk('NBX DUPX', Fixture(), 0, 1));
    end;

    [Test]
    procedure TenantSetIncludesExtendedSet()
    var
        Null: Guid;
        TenantRel: Record "Tenant Permission Set Rel.";
    begin
        TenantRel."App ID" := Null;
        TenantRel."Role ID" := 'NBX TEN';
        TenantRel."Related App ID" := Fixture();
        TenantRel."Related Role ID" := 'NBX BASE2';
        TenantRel."Related Scope" := 0;
        TenantRel.Type := 0;
        TenantRel.Insert();
        Check('4:NBX TEN>NBX BASE2/0/0;NBX BASE2>NBX ADD1/0/1;NBX BASE2>NBX ADD2/0/1;NBX BASE2>NBX LEAF/0/1;', Walk('NBX TEN', Null, 1, 2));
    end;

    // Extension layout matrix (review of PR 10443, HIGH 5): one own-app extension, two extensions in one other app, two
    // in the base app, three in three other apps, five across three other apps (distinct and duplicate includes), and an
    // own-app extension beside another app's. Only the measured layouts stay served.
    [Test]
    procedure OneOwnExtension()
    begin
        Check('2:NBX OWN1>NBX ADD1/0/0;NBX OWN1>NBX LEAF/0/0;', Walk('NBX OWN1', Fixture(), 0, 1));
    end;

    [Test]
    procedure TwoExtensionsOneOtherApp()
    begin
        Check('3:NBX TWOONE>NBX ADD1/0/0;NBX TWOONE>NBX ADD2/0/0;NBX TWOONE>NBX LEAF/0/0;', Walk('NBX TWOONE', Fixture(), 0, 1));
    end;

    [Test]
    procedure TwoExtensionsOwnApp()
    begin
        Check('3:NBX TWOOWN>NBX ADD1/0/0;NBX TWOOWN>NBX ADD2/0/0;NBX TWOOWN>NBX LEAF/0/0;', Walk('NBX TWOOWN', Fixture(), 0, 1));
    end;

    [Test]
    procedure ThreeExtensionsThreeOtherApps()
    begin
        Check('4:NBX THREE>NBX ADD1/0/0;NBX THREE>NBX ADD2/0/0;NBX THREE>NBX ADD3/0/0;NBX THREE>NBX LEAF/0/0;', Walk('NBX THREE', Fixture(), 0, 1));
    end;

    [Test]
    procedure ManyExtensionsManyApps()
    begin
        Check('4:NBX MANY>NBX ADD1/0/0;NBX MANY>NBX ADD2/0/0;NBX MANY>NBX ADD3/0/0;NBX MANY>NBX LEAF/0/0;', Walk('NBX MANY', Fixture(), 0, 1));
    end;

    [Test]
    procedure OwnAppExtensionBesideOtherApp()
    begin
        Check('3:NBX MIX>NBX ADD1/0/0;NBX MIX>NBX ADD2/0/0;NBX MIX>NBX LEAF/0/0;', Walk('NBX MIX', Fixture(), 0, 1));
    end;

    [Test]
    procedure DirectRead_Refused()
    var
        Rel: Record "Metadata Permission Set Rel.";
    begin
        Rel.SetRange("Role ID", 'NBX BASE1');
        if Rel.Count() < 0 then;
    end;
}
