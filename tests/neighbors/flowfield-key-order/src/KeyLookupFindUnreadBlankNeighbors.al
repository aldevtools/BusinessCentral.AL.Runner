// Find('=') from blank lookups under a Code lookup key. From a primary key assigned in code nothing read the lookups, and BC
// finds nothing although the row's looked up value is blank too (BC 28.5), so the runner does not run it. A filled row
// answers false, Find('=>') and a Find after a read find the row.
table 69610 "FUB Source"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Rank; Code[10]) { }
    }
    keys { key(PK; "Code") { } }
}

table 69611 "FUB Line"
{
    fields
    {
        field(1; No; Code[10]) { }
        field(2; Link; Code[10]) { }
        field(3; ByRank; Code[10]) { FieldClass = FlowField; CalcFormula = lookup("FUB Source".Rank where("Code" = field(Link))); }
    }
    keys { key(PK; No) { } }
}

codeunit 69612 "FUB Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A and Z hold a blank looked up value, E a filled one.
    local procedure Seed()
    var
        S: Record "FUB Source";
    begin
        S.DeleteAll();
        S."Code" := 'X';
        S.Rank := 'R';
        S.Insert();
        Add('A', '');
        Add('E', 'X');
        Add('Z', '');
        Commit();
    end;

    local procedure Add(No: Code[10]; Link: Code[10])
    var
        L: Record "FUB Line";
    begin
        if L.Get(No) then
            L.Delete();
        L.No := No;
        L.Link := Link;
        L.Insert();
    end;

    local procedure Assigned(var L: Record "FUB Line"; No: Code[10])
    begin
        Seed();
        L.SetCurrentKey(ByRank);
        L.No := No;
    end;

    // The served tests stand first: after a refused test they would be flagged for that too.
    [Test]
    procedure FindEqual_AssignedKeyOnAFilledRow_AnswersFalse()
    var
        L: Record "FUB Line";
    begin
        Assigned(L, 'E');
        if L.Find('=') then
            Error('found');
    end;

    [Test]
    procedure FindEqualGreater_AssignedKeyOnABlankRow_FindsIt()
    var
        L: Record "FUB Line";
    begin
        Assigned(L, 'A');
        if not L.Find('=>') then
            Error('not found');
        if L.No <> 'A' then
            Error('row %1', L.No);
    end;

    [Test]
    procedure FindEqual_BlankRowAfterARead_FindsIt()
    var
        L: Record "FUB Line";
    begin
        Seed();
        L.SetCurrentKey(ByRank);
        L.FindFirst();
        if not L.Find('=') then
            Error('not found');
    end;

    [Test]
    procedure FindEqual_AssignedKeyOnABlankRow_NotRun()
    var
        L: Record "FUB Line";
    begin
        Assigned(L, 'A');
        L.Find('=');
    end;

    [Test]
    procedure FindWithoutArgument_AssignedKeyOnABlankRow_NotRun()
    var
        L: Record "FUB Line";
    begin
        Assigned(L, 'Z');
        L.Find();
    end;
}
