codeunit 78730 "NMN Cell 01"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FilterOutsideKey_FindSet()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, true);
        Error('NMN ok %1', R.FindSet());
    end;
}

codeunit 78731 "NMN Cell 02"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FilterOutsideKey_IsEmpty()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, true);
        Error('NMN ok %1', R.IsEmpty());
    end;
}

codeunit 78732 "NMN Cell 03"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TwoSets_FindSet()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        Steps.Assign('NMN None Two');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, true);
        Error('NMN ok %1', R.FindSet());
    end;
}

codeunit 78733 "NMN Cell 04"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SetGrantsInsertOnly_Count()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN Insert Only');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, true);
        Error('NMN ok %1', R.Count());
    end;
}

codeunit 78734 "NMN Cell 05"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SecondKey_FindLast()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Row";
    begin
        R.SetCurrentKey(Active);
        R.SetRange(Active, true);
        Error('NMN ok %1', R.FindLast());
    end;
}

codeunit 78735 "NMN Cell 06"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FilterGroup2_FindMinus()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Row";
    begin
        R.FilterGroup(2);
        R.SetRange(Active, true);
        R.FilterGroup(0);
        Error('NMN ok %1', R.Find('-'));
    end;
}

codeunit 78736 "NMN Cell 07"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure OwnCompanyByName_IsEmpty()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Row";
    begin
        R.ChangeCompany(CompanyName());
        R.SetRange(Active, true);
        Error('NMN ok %1', R.IsEmpty());
    end;
}

codeunit 78737 "NMN Cell 08"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure InTrigger_FindSet()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        T: Record "NMN Trigger";
    begin
        T.Id := 1;
        T.Insert(true);
    end;
}

codeunit 78738 "NMN Cell 09"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure InSubscriber_IsEmpty()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        P: Codeunit "NMN Publisher";
        Result: Text;
    begin
        P.OnAsk(Result);
        Error('NMN ok %1', Result);
    end;
}

codeunit 78739 "NMN Cell 10"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure InherentExecuteOnly_IsEmpty()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Inherent X";
    begin
        R.SetRange(Active, true);
        Error('NMN ok %1', R.IsEmpty());
    end;
}

codeunit 78740 "NMN Cell 11"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Granted_IsEmpty_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        G: Codeunit "NMN Granted";
    begin
        Error('NMN ok %1', G.Read('isempty', true));
    end;
}

codeunit 78741 "NMN Cell 12"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Granted_FindSet_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        G: Codeunit "NMN Granted";
    begin
        Error('NMN ok %1', G.Read('findset', true));
    end;
}

codeunit 78742 "NMN Cell 13"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Granted_IsEmpty_Match()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        G: Codeunit "NMN Granted";
    begin
        Error('NMN ok %1', G.Read('isempty', false));
    end;
}

codeunit 78743 "NMN Cell 14"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure DepTable_Count()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Dep";
    begin
        R.SetRange(Active, true);
        Error('NMN ok %1', R.Count());
    end;
}

codeunit 78744 "NMN Cell 15"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure DepTable_DepCode_Count()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        D: Codeunit "NMN Dep Reader";
    begin
        Error('NMN ok %1', D.CountActive());
    end;
}

codeunit 78745 "NMN Cell 16"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure DepTable_IsEmpty()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Dep";
    begin
        R.SetRange(Active, true);
        Error('NMN ok %1', R.IsEmpty());
    end;
}

codeunit 78746 "NMN Cell 17"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure DepTable_DepCode_IsEmpty()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        D: Codeunit "NMN Dep Reader";
    begin
        Error('NMN ok %1', D.NoneActive());
    end;
}

codeunit 78747 "NMN Cell 18"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SecurityFilteringSet_IsEmpty()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Row";
    begin
        R.SecurityFiltering(SecurityFilter::Ignored);
        R.SetRange(Active, true);
        Error('NMN ok %1', R.IsEmpty());
    end;
}

codeunit 78748 "NMN Cell 19"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SecurityFilteringDeclared_FindSet()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        [SecurityFiltering(SecurityFilter::Filtered)]
        R: Record "NMN Row";
    begin
        R.SetRange(Active, true);
        Error('NMN ok %1', R.FindSet());
    end;
}

codeunit 78749 "NMN Cell 20"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RecordRef_IsEmpty()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"NMN Row");
        Ref.Field(2).SetRange(true);
        Error('NMN ok %1', Ref.IsEmpty());
    end;
}

codeunit 78750 "NMN Cell 21"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure IndirectInSets_IsEmpty()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN Indirect');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, true);
        Error('NMN ok %1', R.IsEmpty());
    end;
}

codeunit 78751 "NMN Cell 22"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure InherentInsert_IsEmpty()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Inherent";
    begin
        R.SetRange(Active, true);
        Error('NMN ok %1', R.IsEmpty());
    end;
}

codeunit 78752 "NMN Cell 23"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CountApprox()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, true);
        Error('NMN ok %1', R.CountApprox());
    end;
}

codeunit 78753 "NMN Cell 24"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CalcSums()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, true);
        R.CalcSums(Amount);
        Error('NMN ok %1', R.Amount);
    end;
}

codeunit 78754 "NMN Cell 25"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindPlus()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, true);
        Error('NMN ok %1', R.Find('+'));
    end;
}

codeunit 78755 "NMN Cell 26"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindSetTrue()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Row";
    begin
        R.SetRange(Active, true);
        Error('NMN ok %1', R.FindSet(true));
    end;
}

codeunit 78756 "NMN Cell 27"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Granted_FindFirst_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        G: Codeunit "NMN Granted";
    begin
        Error('NMN ok %1', G.Read('findfirst', true));
    end;
}

codeunit 78757 "NMN Cell 28"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Granted_FindSet_Match()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        G: Codeunit "NMN Granted";
    begin
        Error('NMN ok %1', G.Read('findset', false));
    end;
}

// Cells 29 to 34: the pinned shape, which needs no assumption, and beside it one other fact each.
codeunit 78758 "NMN Cell 29"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Pinned_IsEmpty()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Int";
    begin
        R.SetRange(Id, 100);
        Error('NMN ok %1', R.IsEmpty());
    end;
}

codeunit 78759 "NMN Cell 30"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Pinned_FindSet()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Int";
    begin
        R.SetRange(Id, 100);
        Error('NMN ok %1', R.FindSet());
    end;
}

codeunit 78760 "NMN Cell 31"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Pinned_SecurityFilteringIgnored()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Int";
    begin
        R.SecurityFiltering(SecurityFilter::Ignored);
        R.SetRange(Id, 100);
        Error('NMN ok %1', R.IsEmpty());
    end;
}

codeunit 78761 "NMN Cell 32"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Pinned_InherentInsert()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Int Inherent";
    begin
        R.SetRange(Id, 100);
        Error('NMN ok %1', R.IsEmpty());
    end;
}

codeunit 78762 "NMN Cell 33"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Pinned_OtherCompany()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Int";
    begin
        R.ChangeCompany('Contoso');
        R.SetRange(Id, 100);
        Error('NMN ok %1', R.IsEmpty());
    end;
}

codeunit 78763 "NMN Cell 34"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Pinned_DependencyTable()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN Dep None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Dep Int";
    begin
        R.SetRange(Id, 100);
        Error('NMN ok %1', R.IsEmpty());
    end;
}

// Cells 35 to 43: the reads of cells 11 to 13 with another grant of the reading object, and in a page.
codeunit 78764 "NMN Cell 35"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GrantedLowerR_FindSet_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        G: Codeunit "NMN Granted Low R";
    begin
        Error('NMN ok %1', G.Read('findset', true));
    end;
}

codeunit 78765 "NMN Cell 36"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GrantedLowerR_IsEmpty_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        G: Codeunit "NMN Granted Low R";
    begin
        Error('NMN ok %1', G.Read('isempty', true));
    end;
}

codeunit 78766 "NMN Cell 37"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GrantedLowerR_IsEmpty_Match()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        G: Codeunit "NMN Granted Low R";
    begin
        Error('NMN ok %1', G.Read('isempty', false));
    end;
}

codeunit 78767 "NMN Cell 38"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GrantedUpperR_FindSet_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        G: Codeunit "NMN Granted Up R";
    begin
        Error('NMN ok %1', G.Read('findset', true));
    end;
}

codeunit 78768 "NMN Cell 39"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GrantedUpperR_IsEmpty_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        G: Codeunit "NMN Granted Up R";
    begin
        Error('NMN ok %1', G.Read('isempty', true));
    end;
}

codeunit 78769 "NMN Cell 40"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GrantedUpperR_IsEmpty_Match()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        G: Codeunit "NMN Granted Up R";
    begin
        Error('NMN ok %1', G.Read('isempty', false));
    end;
}

codeunit 78770 "NMN Cell 41"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GrantedPage_FindSet_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        G: Page "NMN Granted Page";
    begin
        Error('NMN ok %1', G.Read('findset', true));
    end;
}

codeunit 78771 "NMN Cell 42"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GrantedPage_IsEmpty_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        G: Page "NMN Granted Page";
    begin
        Error('NMN ok %1', G.Read('isempty', true));
    end;
}

codeunit 78772 "NMN Cell 43"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GrantedPage_IsEmpty_Match()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        G: Page "NMN Granted Page";
    begin
        Error('NMN ok %1', G.Read('isempty', false));
    end;
}

// Cells 44 to 47: the read of cells 29 and 30 in the test method, behind one more procedure, and with a record that a FindFirst
// positioned before it.
codeunit 78773 "NMN Cell 44"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Direct_IsEmpty()
    var
        Steps: Codeunit "NMN Steps";
        R: Record "NMN Int";
        Observed: Text;
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        R.SetRange(Id, 100);
        asserterror Error('NMN ok %1', R.IsEmpty());
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;
}

codeunit 78774 "NMN Cell 45"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Forwarded_IsEmpty()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        asserterror Forward();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Forward()
    begin
        Op();
    end;

    local procedure Op()
    var
        R: Record "NMN Int";
    begin
        R.SetRange(Id, 100);
        Error('NMN ok %1', R.IsEmpty());
    end;
}

codeunit 78775 "NMN Cell 46"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Positioned_IsEmpty()
    var
        Steps: Codeunit "NMN Steps";
        R: Record "NMN Int";
        Observed: Text;
    begin
        Steps.SeedInt();
        R.FindFirst();
        Steps.SetOnly('NMN None');
        asserterror Op(R);
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op(var R: Record "NMN Int")
    begin
        R.SetRange(Id, 100);
        Error('NMN ok %1', R.IsEmpty());
    end;
}

codeunit 78776 "NMN Cell 47"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Positioned_FindSet()
    var
        Steps: Codeunit "NMN Steps";
        R: Record "NMN Int";
        Observed: Text;
    begin
        Steps.SeedInt();
        R.FindFirst();
        Steps.SetOnly('NMN None');
        asserterror Op(R);
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op(var R: Record "NMN Int")
    begin
        R.SetRange(Id, 100);
        Error('NMN ok %1', R.FindSet());
    end;
}

// Cells 48 to 53: the reads of a denied table that the Permissions property of the reading object grants (corpus PR 2329): a codeunit with
// RM and RIMD, and a page with r, R, rm and RM, its procedure called directly and by an action of the open page, or by a page handler.
codeunit 78780 "NMN Cell 48"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Steps: Codeunit "NMN Steps";
        Current: Codeunit "NMN Current Read";

    [Test]
    procedure UpperRm_FindSet_NoMatch()
    begin
        ReadDirect('findset', true);
    end;

    [Test]
    procedure UpperRm_FindLast_NoMatch()
    begin
        ReadDirect('findlast', true);
    end;

    [Test]
    procedure UpperRm_FindMinus_NoMatch()
    begin
        ReadDirect('find-', true);
    end;

    [Test]
    procedure UpperRm_Count_NoMatch()
    begin
        ReadDirect('count', true);
    end;

    [Test]
    procedure UpperRm_IsEmpty_NoMatch()
    begin
        ReadDirect('isempty', true);
    end;

    [Test]
    procedure UpperRm_IsEmpty_Match()
    begin
        ReadDirect('isempty', false);
    end;

    local procedure ReadDirect(Method: Text; Value: Boolean)
    var
        Reader: Codeunit "NMN Granted RM U";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', Reader.Read(Method, Value));
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;
}

codeunit 78781 "NMN Cell 49"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Steps: Codeunit "NMN Steps";
        Current: Codeunit "NMN Current Read";

    [Test]
    procedure UpperRimd_FindSet_NoMatch()
    begin
        ReadDirect('findset', true);
    end;

    [Test]
    procedure UpperRimd_FindLast_NoMatch()
    begin
        ReadDirect('findlast', true);
    end;

    [Test]
    procedure UpperRimd_FindMinus_NoMatch()
    begin
        ReadDirect('find-', true);
    end;

    [Test]
    procedure UpperRimd_Count_NoMatch()
    begin
        ReadDirect('count', true);
    end;

    [Test]
    procedure UpperRimd_IsEmpty_NoMatch()
    begin
        ReadDirect('isempty', true);
    end;

    [Test]
    procedure UpperRimd_IsEmpty_Match()
    begin
        ReadDirect('isempty', false);
    end;

    local procedure ReadDirect(Method: Text; Value: Boolean)
    var
        Reader: Codeunit "NMN Granted RIMD U";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', Reader.Read(Method, Value));
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;
}

codeunit 78782 "NMN Cell 50"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Steps: Codeunit "NMN Steps";
        Current: Codeunit "NMN Current Read";

    [Test]
    procedure PageLowerR_Closed_FindSet_NoMatch()
    begin
        ReadDirect('findset', true);
    end;

    [Test]
    procedure PageLowerR_Closed_FindLast_NoMatch()
    begin
        ReadDirect('findlast', true);
    end;

    [Test]
    procedure PageLowerR_Closed_FindMinus_NoMatch()
    begin
        ReadDirect('find-', true);
    end;

    [Test]
    procedure PageLowerR_Closed_Count_NoMatch()
    begin
        ReadDirect('count', true);
    end;

    [Test]
    procedure PageLowerR_Closed_IsEmpty_NoMatch()
    begin
        ReadDirect('isempty', true);
    end;

    [Test]
    procedure PageLowerR_Closed_IsEmpty_Match()
    begin
        ReadDirect('isempty', false);
    end;

    [Test]
    procedure PageLowerR_Action_FindSet_NoMatch()
    begin
        ReadByAction('findset', true);
    end;

    [Test]
    procedure PageLowerR_Action_FindLast_NoMatch()
    begin
        ReadByAction('findlast', true);
    end;

    [Test]
    procedure PageLowerR_Action_FindMinus_NoMatch()
    begin
        ReadByAction('find-', true);
    end;

    [Test]
    procedure PageLowerR_Action_Count_NoMatch()
    begin
        ReadByAction('count', true);
    end;

    [Test]
    procedure PageLowerR_Action_IsEmpty_NoMatch()
    begin
        ReadByAction('isempty', true);
    end;

    [Test]
    procedure PageLowerR_Action_IsEmpty_Match()
    begin
        ReadByAction('isempty', false);
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure PageLowerR_Handler_FindSet_NoMatch()
    begin
        ReadInHandler('findset', true);
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure PageLowerR_Handler_IsEmpty_NoMatch()
    begin
        ReadInHandler('isempty', true);
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure PageLowerR_Handler_IsEmpty_Match()
    begin
        ReadInHandler('isempty', false);
    end;

    local procedure ReadDirect(Method: Text; Value: Boolean)
    var
        Reader: Page "NMN Granted Page r";
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', Reader.Read(Method, Value));
        ShowError();
    end;

    local procedure ReadByAction(Method: Text; Value: Boolean)
    var
        Reader: TestPage "NMN Granted Page r";
    begin
        Steps.Seed();
        Current.Put(Method, Value);
        Reader.OpenView();
        Steps.SetOnly('NMN None');
        asserterror Reader.ReadRows.Invoke();
        ShowError();
    end;

    local procedure ReadInHandler(Method: Text; Value: Boolean)
    var
        Reader: Page "NMN Granted Page r";
    begin
        Steps.Seed();
        Commit();
        Current.Put(Method, Value);
        asserterror Reader.RunModal();
        ShowError();
    end;

    [ModalPageHandler]
    procedure HandlePage(var Reader: Page "NMN Granted Page r"; var Response: Action)
    begin
        Steps.SetOnly('NMN None');
        Error('NMN ok %1', Reader.Read(Current.GetMethod(), Current.GetValue()));
    end;

    local procedure ShowError()
    var
        Observed: Text;
    begin
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;
}

codeunit 78783 "NMN Cell 51"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Steps: Codeunit "NMN Steps";
        Current: Codeunit "NMN Current Read";

    [Test]
    procedure PageUpperR_Closed_FindSet_NoMatch()
    begin
        ReadDirect('findset', true);
    end;

    [Test]
    procedure PageUpperR_Closed_FindLast_NoMatch()
    begin
        ReadDirect('findlast', true);
    end;

    [Test]
    procedure PageUpperR_Closed_FindMinus_NoMatch()
    begin
        ReadDirect('find-', true);
    end;

    [Test]
    procedure PageUpperR_Closed_Count_NoMatch()
    begin
        ReadDirect('count', true);
    end;

    [Test]
    procedure PageUpperR_Closed_IsEmpty_NoMatch()
    begin
        ReadDirect('isempty', true);
    end;

    [Test]
    procedure PageUpperR_Closed_IsEmpty_Match()
    begin
        ReadDirect('isempty', false);
    end;

    [Test]
    procedure PageUpperR_Action_FindSet_NoMatch()
    begin
        ReadByAction('findset', true);
    end;

    [Test]
    procedure PageUpperR_Action_FindLast_NoMatch()
    begin
        ReadByAction('findlast', true);
    end;

    [Test]
    procedure PageUpperR_Action_FindMinus_NoMatch()
    begin
        ReadByAction('find-', true);
    end;

    [Test]
    procedure PageUpperR_Action_Count_NoMatch()
    begin
        ReadByAction('count', true);
    end;

    [Test]
    procedure PageUpperR_Action_IsEmpty_NoMatch()
    begin
        ReadByAction('isempty', true);
    end;

    [Test]
    procedure PageUpperR_Action_IsEmpty_Match()
    begin
        ReadByAction('isempty', false);
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure PageUpperR_Handler_FindSet_NoMatch()
    begin
        ReadInHandler('findset', true);
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure PageUpperR_Handler_IsEmpty_NoMatch()
    begin
        ReadInHandler('isempty', true);
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure PageUpperR_Handler_IsEmpty_Match()
    begin
        ReadInHandler('isempty', false);
    end;

    local procedure ReadDirect(Method: Text; Value: Boolean)
    var
        Reader: Page "NMN Granted Page R U";
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', Reader.Read(Method, Value));
        ShowError();
    end;

    local procedure ReadByAction(Method: Text; Value: Boolean)
    var
        Reader: TestPage "NMN Granted Page R U";
    begin
        Steps.Seed();
        Current.Put(Method, Value);
        Reader.OpenView();
        Steps.SetOnly('NMN None');
        asserterror Reader.ReadRows.Invoke();
        ShowError();
    end;

    local procedure ReadInHandler(Method: Text; Value: Boolean)
    var
        Reader: Page "NMN Granted Page R U";
    begin
        Steps.Seed();
        Commit();
        Current.Put(Method, Value);
        asserterror Reader.RunModal();
        ShowError();
    end;

    [ModalPageHandler]
    procedure HandlePage(var Reader: Page "NMN Granted Page R U"; var Response: Action)
    begin
        Steps.SetOnly('NMN None');
        Error('NMN ok %1', Reader.Read(Current.GetMethod(), Current.GetValue()));
    end;

    local procedure ShowError()
    var
        Observed: Text;
    begin
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;
}

codeunit 78784 "NMN Cell 52"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Steps: Codeunit "NMN Steps";
        Current: Codeunit "NMN Current Read";

    [Test]
    procedure PageLowerRm_Closed_FindSet_NoMatch()
    begin
        ReadDirect('findset', true);
    end;

    [Test]
    procedure PageLowerRm_Closed_FindLast_NoMatch()
    begin
        ReadDirect('findlast', true);
    end;

    [Test]
    procedure PageLowerRm_Closed_FindMinus_NoMatch()
    begin
        ReadDirect('find-', true);
    end;

    [Test]
    procedure PageLowerRm_Closed_Count_NoMatch()
    begin
        ReadDirect('count', true);
    end;

    [Test]
    procedure PageLowerRm_Closed_IsEmpty_NoMatch()
    begin
        ReadDirect('isempty', true);
    end;

    [Test]
    procedure PageLowerRm_Closed_IsEmpty_Match()
    begin
        ReadDirect('isempty', false);
    end;

    [Test]
    procedure PageLowerRm_Action_FindSet_NoMatch()
    begin
        ReadByAction('findset', true);
    end;

    [Test]
    procedure PageLowerRm_Action_FindLast_NoMatch()
    begin
        ReadByAction('findlast', true);
    end;

    [Test]
    procedure PageLowerRm_Action_FindMinus_NoMatch()
    begin
        ReadByAction('find-', true);
    end;

    [Test]
    procedure PageLowerRm_Action_Count_NoMatch()
    begin
        ReadByAction('count', true);
    end;

    [Test]
    procedure PageLowerRm_Action_IsEmpty_NoMatch()
    begin
        ReadByAction('isempty', true);
    end;

    [Test]
    procedure PageLowerRm_Action_IsEmpty_Match()
    begin
        ReadByAction('isempty', false);
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure PageLowerRm_Handler_FindSet_NoMatch()
    begin
        ReadInHandler('findset', true);
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure PageLowerRm_Handler_IsEmpty_NoMatch()
    begin
        ReadInHandler('isempty', true);
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure PageLowerRm_Handler_IsEmpty_Match()
    begin
        ReadInHandler('isempty', false);
    end;

    local procedure ReadDirect(Method: Text; Value: Boolean)
    var
        Reader: Page "NMN Granted Page";
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', Reader.Read(Method, Value));
        ShowError();
    end;

    local procedure ReadByAction(Method: Text; Value: Boolean)
    var
        Reader: TestPage "NMN Granted Page";
    begin
        Steps.Seed();
        Current.Put(Method, Value);
        Reader.OpenView();
        Steps.SetOnly('NMN None');
        asserterror Reader.ReadRows.Invoke();
        ShowError();
    end;

    local procedure ReadInHandler(Method: Text; Value: Boolean)
    var
        Reader: Page "NMN Granted Page";
    begin
        Steps.Seed();
        Commit();
        Current.Put(Method, Value);
        asserterror Reader.RunModal();
        ShowError();
    end;

    [ModalPageHandler]
    procedure HandlePage(var Reader: Page "NMN Granted Page"; var Response: Action)
    begin
        Steps.SetOnly('NMN None');
        Error('NMN ok %1', Reader.Read(Current.GetMethod(), Current.GetValue()));
    end;

    local procedure ShowError()
    var
        Observed: Text;
    begin
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;
}

codeunit 78785 "NMN Cell 53"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Steps: Codeunit "NMN Steps";
        Current: Codeunit "NMN Current Read";

    [Test]
    procedure PageUpperRm_Closed_FindSet_NoMatch()
    begin
        ReadDirect('findset', true);
    end;

    [Test]
    procedure PageUpperRm_Closed_FindLast_NoMatch()
    begin
        ReadDirect('findlast', true);
    end;

    [Test]
    procedure PageUpperRm_Closed_FindMinus_NoMatch()
    begin
        ReadDirect('find-', true);
    end;

    [Test]
    procedure PageUpperRm_Closed_Count_NoMatch()
    begin
        ReadDirect('count', true);
    end;

    [Test]
    procedure PageUpperRm_Closed_IsEmpty_NoMatch()
    begin
        ReadDirect('isempty', true);
    end;

    [Test]
    procedure PageUpperRm_Closed_IsEmpty_Match()
    begin
        ReadDirect('isempty', false);
    end;

    [Test]
    procedure PageUpperRm_Action_FindSet_NoMatch()
    begin
        ReadByAction('findset', true);
    end;

    [Test]
    procedure PageUpperRm_Action_FindLast_NoMatch()
    begin
        ReadByAction('findlast', true);
    end;

    [Test]
    procedure PageUpperRm_Action_FindMinus_NoMatch()
    begin
        ReadByAction('find-', true);
    end;

    [Test]
    procedure PageUpperRm_Action_Count_NoMatch()
    begin
        ReadByAction('count', true);
    end;

    [Test]
    procedure PageUpperRm_Action_IsEmpty_NoMatch()
    begin
        ReadByAction('isempty', true);
    end;

    [Test]
    procedure PageUpperRm_Action_IsEmpty_Match()
    begin
        ReadByAction('isempty', false);
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure PageUpperRm_Handler_FindSet_NoMatch()
    begin
        ReadInHandler('findset', true);
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure PageUpperRm_Handler_IsEmpty_NoMatch()
    begin
        ReadInHandler('isempty', true);
    end;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure PageUpperRm_Handler_IsEmpty_Match()
    begin
        ReadInHandler('isempty', false);
    end;

    local procedure ReadDirect(Method: Text; Value: Boolean)
    var
        Reader: Page "NMN Granted Page RM U";
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', Reader.Read(Method, Value));
        ShowError();
    end;

    local procedure ReadByAction(Method: Text; Value: Boolean)
    var
        Reader: TestPage "NMN Granted Page RM U";
    begin
        Steps.Seed();
        Current.Put(Method, Value);
        Reader.OpenView();
        Steps.SetOnly('NMN None');
        asserterror Reader.ReadRows.Invoke();
        ShowError();
    end;

    local procedure ReadInHandler(Method: Text; Value: Boolean)
    var
        Reader: Page "NMN Granted Page RM U";
    begin
        Steps.Seed();
        Commit();
        Current.Put(Method, Value);
        asserterror Reader.RunModal();
        ShowError();
    end;

    [ModalPageHandler]
    procedure HandlePage(var Reader: Page "NMN Granted Page RM U"; var Response: Action)
    begin
        Steps.SetOnly('NMN None');
        Error('NMN ok %1', Reader.Read(Current.GetMethod(), Current.GetValue()));
    end;

    local procedure ShowError()
    var
        Observed: Text;
    begin
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;
}

// Cells 54 to 58: another company, whose error text names it, a RecordRef and SecurityFiltering (corpus PR 2329). Cells 56 and 59 to 61 are the reads that find a row there.
codeunit 78786 "NMN Cell 54"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure OtherCompany_FindSet_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText().Replace('''' + Format(SessionId()) + '''', '<session>') + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Int";
    begin
        R.ChangeCompany('Contoso');
        R.SetRange(Id, 100);
        Error('NMN ok %1', R.FindSet());
    end;
}

codeunit 78787 "NMN Cell 55"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure OtherCompany_IsEmpty_Match()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText().Replace('''' + Format(SessionId()) + '''', '<session>') + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Int";
    begin
        R.ChangeCompany('Contoso');
        R.SetRange(Id, 1);
        Error('NMN ok %1', R.IsEmpty());
    end;
}

codeunit 78788 "NMN Cell 56"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure OtherCompany_FindFirst_Match()
    var
        Steps: Codeunit "NMN Steps";
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Steps.CheckOtherCompany();
    end;

    local procedure Op()
    var
        R: Record "NMN Int";
    begin
        R.ChangeCompany('Contoso');
        R.SetRange(Id, 1);
        Error('NMN ok %1', R.FindFirst());
    end;
}

codeunit 78791 "NMN Cell 59"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure OtherCompany_Get_Match()
    var
        Steps: Codeunit "NMN Steps";
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Steps.CheckOtherCompany();
    end;

    local procedure Op()
    var
        R: Record "NMN Int";
    begin
        R.ChangeCompany('Contoso');
        Error('NMN ok %1', R.Get(1));
    end;
}

codeunit 78792 "NMN Cell 60"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure OtherCompany_FindSet_Match()
    var
        Steps: Codeunit "NMN Steps";
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Steps.CheckOtherCompany();
    end;

    local procedure Op()
    var
        R: Record "NMN Int";
    begin
        R.ChangeCompany('Contoso');
        R.SetRange(Id, 1);
        Error('NMN ok %1', R.FindSet());
    end;
}

codeunit 78793 "NMN Cell 61"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure OtherCompany_Count_Match()
    var
        Steps: Codeunit "NMN Steps";
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Steps.CheckOtherCompany();
    end;

    local procedure Op()
    var
        R: Record "NMN Int";
    begin
        R.ChangeCompany('Contoso');
        R.SetRange(Id, 1);
        Error('NMN ok %1', R.Count());
    end;
}

codeunit 78789 "NMN Cell 57"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RecordRef_FindSet_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText().Replace('''' + Format(SessionId()) + '''', '<session>') + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NMN Int");
        RR.Field(1).SetRange(100);
        Error('NMN ok %1', RR.FindSet());
    end;
}

codeunit 78790 "NMN Cell 58"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Ignored_FindSet_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText().Replace('''' + Format(SessionId()) + '''', '<session>') + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Int";
    begin
        R.SecurityFiltering(SecurityFilter::Ignored);
        R.SetRange(Id, 100);
        Error('NMN ok %1', R.FindSet());
    end;
}

// Cells 62 and 63: the route of the read. The pinned read is made in a procedure the test method calls, through a local record
// (Cell 45 here). Main's predicate does not ask where the record comes from: a global record, a local beside a global and a record
// passed as a parameter keep main's clean answer. The read in the test method itself (Cell 44) is flagged.
codeunit 78794 "NMN Cell 62"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        G: Record "NMN Int";

    [Test]
    procedure Global_IsEmpty()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        asserterror GlobalOp();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure LocalBesideGlobal_IsEmpty()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        asserterror LocalOp();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure GlobalOp()
    begin
        G.SetRange(Id, 100);
        Error('NMN ok %1', G.IsEmpty());
    end;

    local procedure LocalOp()
    var
        R: Record "NMN Int";
    begin
        R.SetRange(Id, 100);
        Error('NMN ok %1', R.IsEmpty());
    end;
}

codeunit 78800 "NMN Cell 63"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Parameter_IsEmpty()
    var
        Steps: Codeunit "NMN Steps";
        R: Record "NMN Int";
        Observed: Text;
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        asserterror Op(R);
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op(var R: Record "NMN Int")
    begin
        R.SetRange(Id, 100);
        Error('NMN ok %1', R.IsEmpty());
    end;
}

// Cell 64: reads of another company that are not served. Without a match only FindSet through a Record in the pinned shape is
// (Cell 54): FindLast, Find('-') and Count keep main's answer, the own company's text. The reads with a match there keep main's answer
// too. No row lists them.
codeunit 78801 "NMN Cell 64"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure OtherCompany_FindLast_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        asserterror FindLastOp();
        Observed := GetLastErrorText().Replace('''' + Format(SessionId()) + '''', '<session>') + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure OtherCompany_FindMinus_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        asserterror FindMinusOp();
        Observed := GetLastErrorText().Replace('''' + Format(SessionId()) + '''', '<session>') + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure OtherCompany_Count_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        asserterror CountOp();
        Observed := GetLastErrorText().Replace('''' + Format(SessionId()) + '''', '<session>') + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure OtherCompany_RecordRef_IsEmpty_Match()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        asserterror RecordRefOp();
        Observed := GetLastErrorText().Replace('''' + Format(SessionId()) + '''', '<session>') + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure OtherCompany_IndirectSet_FindSet_Match()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN Int Indirect');
        asserterror FindSetOp();
        Observed := GetLastErrorText().Replace('''' + Format(SessionId()) + '''', '<session>') + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure OtherCompany_CompositeKey_Get_Match()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.SeedInt();
        SeedPair();
        Steps.SetOnly('NMN None');
        asserterror PairGetOp();
        Observed := GetLastErrorText().Replace('''' + Format(SessionId()) + '''', '<session>') + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure FindLastOp()
    var
        R: Record "NMN Int";
    begin
        R.ChangeCompany('Contoso');
        R.SetRange(Id, 100);
        Error('NMN ok %1', R.FindLast());
    end;

    local procedure FindMinusOp()
    var
        R: Record "NMN Int";
    begin
        R.ChangeCompany('Contoso');
        R.SetRange(Id, 100);
        Error('NMN ok %1', R.Find('-'));
    end;

    local procedure CountOp()
    var
        R: Record "NMN Int";
    begin
        R.ChangeCompany('Contoso');
        R.SetRange(Id, 100);
        Error('NMN ok %1', R.Count());
    end;

    local procedure RecordRefOp()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NMN Int", false, 'Contoso');
        RR.Field(1).SetRange(1);
        Error('NMN ok %1', RR.IsEmpty());
    end;

    local procedure FindSetOp()
    var
        R: Record "NMN Int";
    begin
        R.ChangeCompany('Contoso');
        R.SetRange(Id, 1);
        Error('NMN ok %1', R.FindSet());
    end;

    local procedure PairGetOp()
    var
        P: Record "NMN Pair";
    begin
        P.ChangeCompany('Contoso');
        Error('NMN ok %1', P.Get(1, 2));
    end;

    local procedure SeedPair()
    var
        P: Record "NMN Pair";
    begin
        P.ChangeCompany('Contoso');
        P.A := 1;
        P.B := 2;
        P.Insert();
    end;
}

// Cell 65: the same reads in grants and rights that are not served. Each keeps main's answer, so no row lists them: a page with RIMD, a
// Card page whose source table is the read one, a List page, a RecordRef under a codeunit's grant (for FindSet and IsEmpty without a
// match and IsEmpty with one), and a table with an inherent Modify or Delete (without a match).
codeunit 78810 "NMN Cell 65"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PageRimd_FindSet_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        SeedInherent();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', PageRimdRead('findset', true));
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure PageRimd_IsEmpty_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        SeedInherent();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', PageRimdRead('isempty', true));
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure PageRimd_IsEmpty_Match()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        SeedInherent();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', PageRimdRead('isempty', false));
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure PageSource_FindSet_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        SeedInherent();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', PageSrcRead('findset', true));
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure PageSource_IsEmpty_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        SeedInherent();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', PageSrcRead('isempty', true));
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure PageSource_IsEmpty_Match()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        SeedInherent();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', PageSrcRead('isempty', false));
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure ListPage_FindSet_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        SeedInherent();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', ListRead('findset', true));
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure ListPage_IsEmpty_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        SeedInherent();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', ListRead('isempty', true));
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure ListPage_IsEmpty_Match()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        SeedInherent();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', ListRead('isempty', false));
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure RecordRef_FindSet_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        SeedInherent();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', RefRead('findset', true));
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure RecordRef_IsEmpty_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        SeedInherent();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', RefRead('isempty', true));
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure RecordRef_IsEmpty_Match()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        SeedInherent();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', RefRead('isempty', false));
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure InherentM_FindSet_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        SeedInherent();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', InherentMFindSet());
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure InherentM_IsEmpty_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        SeedInherent();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', InherentMIsEmpty());
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure InherentD_FindSet_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        SeedInherent();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', InherentDFindSet());
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure InherentD_IsEmpty_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.Seed();
        SeedInherent();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', InherentDIsEmpty());
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure PageRimdRead(Method: Text; Value: Boolean): Text
    var
        P: Page "NMN Granted Page RIMD U";
    begin
        exit(P.Read(Method, Value));
    end;

    local procedure PageSrcRead(Method: Text; Value: Boolean): Text
    var
        P: Page "NMN Granted Page Src";
    begin
        exit(P.Read(Method, Value));
    end;

    local procedure ListRead(Method: Text; Value: Boolean): Text
    var
        P: Page "NMN Granted List";
    begin
        exit(P.Read(Method, Value));
    end;

    local procedure RefRead(Method: Text; Value: Boolean): Text
    var
        C: Codeunit "NMN Granted Ref";
    begin
        exit(C.Read(Method, Value));
    end;

    local procedure InherentMFindSet(): Boolean
    var
        R: Record "NMN Inherent M";
    begin
        R.SetRange(Active, true);
        exit(R.FindSet());
    end;

    local procedure InherentMIsEmpty(): Boolean
    var
        R: Record "NMN Inherent M";
    begin
        R.SetRange(Active, true);
        exit(R.IsEmpty());
    end;

    local procedure InherentDFindSet(): Boolean
    var
        R: Record "NMN Inherent D";
    begin
        R.SetRange(Active, true);
        exit(R.FindSet());
    end;

    local procedure InherentDIsEmpty(): Boolean
    var
        R: Record "NMN Inherent D";
    begin
        R.SetRange(Active, true);
        exit(R.IsEmpty());
    end;

    local procedure SeedInherent()
    var
        M: Record "NMN Inherent M";
        D: Record "NMN Inherent D";
    begin
        M."Code" := 'A';
        if M.Insert() then;
        D."Code" := 'A';
        if D.Insert() then;
    end;
}

// Cell 66: reads out of a page action: a FindFirst that finds a row, a FlowField and a subscriber of an action without OnAction keep
// main's answer and code.
codeunit 78814 "NMN Cell 66"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Action_FindFirst_Match()
    var
        Steps: Codeunit "NMN Steps";
        P: TestPage "NMN Action Controls";
        Observed: Text;
    begin
        Steps.Seed();
        P.OpenView();
        Steps.SetOnly('NMN None');
        asserterror P.FindFirstMatch.Invoke();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure Action_FlowField()
    var
        Steps: Codeunit "NMN Steps";
        P: TestPage "NMN Action Controls";
        Observed: Text;
    begin
        Steps.Seed();
        P.OpenView();
        Steps.SetOnly('NMN None');
        asserterror P.FlowRead.Invoke();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure Action_Subscriber_NoBody()
    var
        Steps: Codeunit "NMN Steps";
        P: TestPage "NMN Action Controls";
        Observed: Text;
    begin
        Steps.Seed();
        P.OpenView();
        Steps.SetOnly('NMN None');
        asserterror P.NoBody.Invoke();
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;
}

// Cell 67: Find('-') without a match in a codeunit whose grant is r or R, which corpus PR 2318 measures only with a Code key. It keeps
// main's refusal, so no row lists it.
codeunit 78815 "NMN Cell 67"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure GrantedLowerR_FindDash_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        G: Codeunit "NMN Granted Low R";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', G.Read('find-', true));
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    [Test]
    procedure GrantedUpperR_FindDash_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        G: Codeunit "NMN Granted Up R";
        Observed: Text;
    begin
        Steps.Seed();
        Steps.SetOnly('NMN None');
        asserterror Error('NMN ok %1', G.Read('find-', true));
        Observed := GetLastErrorText() + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;
}

// Cell 54's read of another company under ReadIsolation UpdLock: every cell reads with Default, so this keeps main's refusal (review of
// PR 10879, round 6, HIGH 2).
codeunit 78816 "NMN Cell 68"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure OtherCompany_FindSet_UpdLock_NoMatch()
    var
        Steps: Codeunit "NMN Steps";
        Observed: Text;
    begin
        Steps.SeedInt();
        Steps.SetOnly('NMN None');
        asserterror Op();
        Observed := GetLastErrorText().Replace('''' + Format(SessionId()) + '''', '<session>') + '|' + GetLastErrorCode();
        Steps.Restore();
        Error(Observed);
    end;

    local procedure Op()
    var
        R: Record "NMN Int";
    begin
        R.ChangeCompany('Contoso');
        R.ReadIsolation := IsolationLevel::UpdLock;
        R.SetRange(Id, 100);
        Error('NMN ok %1', R.FindSet());
    end;
}
