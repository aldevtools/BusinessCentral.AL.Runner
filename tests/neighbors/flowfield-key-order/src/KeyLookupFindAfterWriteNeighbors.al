// Find() and Find('=') forms after a read of a set and a write of the lookup source, under a Code lookup key: BC answers from
// the looked up values it kept (corpus PR 3024, "REC KLC Tests"), so the runner does not run them. A Find('=') that answers
// false leaves the variable on its row and Next reads the rows of now from there.
table 69600 "FAW Source"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Rank; Code[10]) { }
    }
    keys { key(PK; "Code") { } }
}

table 69601 "FAW Line"
{
    fields
    {
        field(1; No; Integer) { }
        field(2; Link; Code[10]) { }
        field(3; ByRank; Code[10]) { FieldClass = FlowField; CalcFormula = lookup("FAW Source".Rank where("Code" = field(Link))); }
    }
    keys { key(PK; No) { } }
}

codeunit 69602 "FAW Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Seed()
    var
        L: Record "FAW Line";
        S: Record "FAW Source";
        i: Integer;
    begin
        L.DeleteAll();
        S.DeleteAll();
        for i := 1 to 4 do begin
            S."Code" := 'P' + Format(i);
            S.Rank := 'P' + Format(i);
            S.Insert();
            L.No := i * 10;
            L.Link := S."Code";
            L.Insert();
        end;
        Commit();
    end;

    local procedure ReadThenWrite(var L: Record "FAW Line")
    var
        S: Record "FAW Source";
    begin
        Seed();
        L.SetCurrentKey(ByRank);
        L.FindFirst();
        S.Get('P1');
        S.Rank := 'P35';
        S.Modify();
    end;

    // First in the codeunit: after a refused test it would be flagged for that too.
    [Test]
    procedure FindEqualThatAnswersFalse_ThenNext_ReadsTheRowsOfNow()
    var
        L: Record "FAW Line";
        Other: Record "FAW Line";
        Steps: Integer;
    begin
        Seed();
        L.SetCurrentKey(ByRank);
        L.Get(20);
        Other.Get(20);
        Other.Delete();
        if L.Find('=') then
            Error('the deleted row was found');
        Steps := L.Next();
        if (Steps <> 1) or (L.No <> 30) then
            Error('Next: %1, row %2', Steps, L.No);
    end;

    [Test]
    procedure FindWithoutArgument_AfterSetReadAndSourceWrite_NotRun()
    var
        L: Record "FAW Line";
    begin
        ReadThenWrite(L);
        L.Find();
    end;

    [Test]
    procedure FindEqual_AfterSetReadAndSourceWrite_NotRun()
    var
        L: Record "FAW Line";
    begin
        ReadThenWrite(L);
        L.Find('=');
    end;

    [Test]
    procedure FindEqualGreater_AfterSetReadAndSourceWrite_NotRun()
    var
        L: Record "FAW Line";
    begin
        ReadThenWrite(L);
        L.Find('=>');
    end;
}
