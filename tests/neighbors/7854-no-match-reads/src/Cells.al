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
