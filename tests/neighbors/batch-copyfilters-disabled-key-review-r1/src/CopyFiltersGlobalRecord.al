// A global record of a test codeunit keeps the filter group CopyFilters moved it to in the next test method. The two methods run in this order.
// Values measured on BC 28.5.
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-copyfilters-method
// Scope: in-scope
// Fixtures used: Assert; table "LT CFG Grp" (CopyFiltersGroupCells.al)
codeunit 73716 "LT CFG Global Record"
{
    Subtype = Test;

    var
        L: Text;
        GlobalRow: Record "LT CFG Grp";
        Assert: Codeunit Assert;

    [Test]
    procedure A_MoveGlobalToGroup2()
    var
        S: Record "LT CFG Grp";
    begin
        L := '';
        S.FilterGroup(2); S.SetRange(A, 1);
        GlobalRow.CopyFilters(S);
        L := 'group ' + Format(GlobalRow.FilterGroup()) + ' filters <' + GlobalRow.GetFilters() + '>';
        Assert.AreEqual('group 2 filters <A: 1>', L, 'A_MoveGlobalToGroup2');
    end;

    [Test]
    procedure B_ReadGlobalInNextTest()
    begin
        L := '';
        L := 'group ' + Format(GlobalRow.FilterGroup()) + ' filters <' + GlobalRow.GetFilters() + '>';
        GlobalRow.SetRange(B, 2);
        GlobalRow.FilterGroup(0);
        L += ' group0 <' + GlobalRow.GetFilters() + '>';
        GlobalRow.FilterGroup(2);
        L += ' group2 <' + GlobalRow.GetFilters() + '>';
        Assert.AreEqual('group 2 filters <A: 1> group0 <> group2 <A: 1, B: 2>', L, 'B_ReadGlobalInNextTest');
    end;
}
