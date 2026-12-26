codeunit 79990 "Nb CFG Target Group"
{
    Subtype = Test;

    // Corpus "LT CFG Group Cells": the target takes the source's group. A target standing in -5 writes no filter there.
    [Test]
    procedure TargetInGroupMinus5_NoOwnFilter()
    var
        S: Record "Nb CFG Row";
        T: Record "Nb CFG Row";
        Assert: Codeunit Assert;
    begin
        S.FilterGroup(2);
        S.SetRange(A, 1);
        T.FilterGroup(-5);
        T.CopyFilters(S);
        Assert.AreEqual(2, T.FilterGroup(), 'group');
        Assert.AreEqual('1', T.GetFilter(A), 'filter');
    end;

    // Both records stand in -5: the group does not move, and main refused the copy.
    [Test]
    procedure TargetInGroupMinus5_SourceInGroupMinus5()
    var
        S: Record "Nb CFG Row";
        T: Record "Nb CFG Row";
        Assert: Codeunit Assert;
    begin
        S.SetRange(A, 1);
        S.FilterGroup(-5);
        T.FilterGroup(-5);
        T.CopyFilters(S);
        Assert.AreEqual(-5, T.FilterGroup(), 'group');
        T.FilterGroup(0);
        Assert.AreEqual('1', T.GetFilter(A), 'filter');
    end;

    // Filters in groups 3 and 7 come over, and the group moves to 7.
    [Test]
    procedure FiltersInGroups3And7_ComeOver()
    var
        S: Record "Nb CFG Row";
        T: Record "Nb CFG Row";
        Assert: Codeunit Assert;
    begin
        S.FilterGroup(3);
        S.SetRange(A, 1);
        S.FilterGroup(7);
        S.SetRange(B, 2);
        T.CopyFilters(S);
        Assert.AreEqual(7, T.FilterGroup(), 'group');
        Assert.AreEqual('2', T.GetFilter(B), 'filter 7');
    end;

    // Corpus "LT CFG Group Cells": the target's own filter in group 1 (the global group) stays. The corpus cells read it
    // through a third variable too, which the runner refuses on main; this reads it on the target only.
    [Test]
    procedure TargetOwnGroup1Filter_Stays()
    var
        S: Record "Nb CFG Row";
        T: Record "Nb CFG Row";
        Assert: Codeunit Assert;
    begin
        S.FilterGroup(2);
        S.SetRange(A, 1);
        T.FilterGroup(1);
        T.SetRange(B, 2);
        T.FilterGroup(0);
        T.CopyFilters(S);
        Assert.AreEqual('1', T.GetFilter(A), 'group 2');
        T.FilterGroup(1);
        Assert.AreEqual('2', T.GetFilter(B), 'group 1');
    end;
}

table 79990 "Nb CFG Row"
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
