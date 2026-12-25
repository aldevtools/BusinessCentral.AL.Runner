codeunit 79991 "Nb CFG Self Group1"
{
    Subtype = Test;

    // A record copied to itself loses its group 0 filter and keeps its group 1 filter (BC 28.5; corpus pull request 2778).
    // Its own table: a group 1 filter holds for every record of the table in the session.
    [Test]
    procedure SelfCopy_Group0Goes_Group1Stays()
    var
        S: Record "Nb CFG Self Row";
        Assert: Codeunit Assert;
    begin
        S.SetRange(A, 1);
        S.FilterGroup(1);
        S.SetRange(B, 2);
        S.FilterGroup(0);
        S.CopyFilters(S);
        Assert.AreEqual(0, S.FilterGroup(), 'group');
        Assert.AreEqual('', S.GetFilter(A), 'group 0');
        S.FilterGroup(1);
        Assert.AreEqual('2', S.GetFilter(B), 'group 1');
    end;
}

table 79991 "Nb CFG Self Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
    }
    keys
    {
        key(PK; Id) { }
    }
}
