// Neighbors of the lock of a RecordRef that holds something (issue 10598, al-vm `records/stale_rule.rs` `recordref_lock_shape`): the write of an
// old Insert buffer after another variable changed the row, under a RecordRef.LockTable with a filter, a row or an argument. Main refuses them.
table 50100 "LHS Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Body; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50101 "LHS Side"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 50102 "LHS Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Main serves the lock of a fresh RecordRef.
    [Test]
    procedure PlainLock()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        Ref: RecordRef;
    begin
        MakeBuffer(Stale);
        Ref.Open(Database::"LHS Row"); Ref.LockTable();
        CheckWrite(Stale, false, 'new');
    end;

    // Main serves a Record lock, with a filter too.
    [Test]
    procedure RecordLockWithFilter()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        Ref: RecordRef;
    begin
        MakeBuffer(Stale);
        Any.SetRange(Id, 1); Any.LockTable();
        CheckWrite(Stale, false, 'new');
    end;

    // Main raises here too: no lock, a lock that a Commit ended, and one of another table.
    [Test]
    procedure NoLockRaises()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        Ref: RecordRef;
    begin
        MakeBuffer(Stale);
        CheckWrite(Stale, false, 'raised');
    end;

    [Test]
    procedure FilterThenCommitRaises()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        Ref: RecordRef;
    begin
        MakeBuffer(Stale);
        Ref.Open(Database::"LHS Row"); Ref.Field(1).SetRange(1); Ref.LockTable(); Commit();
        CheckWrite(Stale, false, 'raised');
    end;

    [Test]
    procedure FilterOnTheKey()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        Ref: RecordRef;
    begin
        MakeBuffer(Stale);
        Ref.Open(Database::"LHS Row"); Ref.Field(1).SetRange(1); Ref.LockTable();
        CheckWrite(Stale, false, 'new');
    end;

    [Test]
    procedure FilterOnNoRow()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        Ref: RecordRef;
    begin
        MakeBuffer(Stale);
        Ref.Open(Database::"LHS Row"); Ref.Field(1).SetRange(99); Ref.LockTable();
        CheckWrite(Stale, true, 'gone');
    end;

    [Test]
    procedure FilterOnBody()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        Ref: RecordRef;
    begin
        MakeBuffer(Stale);
        Ref.Open(Database::"LHS Row"); Ref.Field(2).SetRange('other'); Ref.LockTable();
        CheckWrite(Stale, false, 'new');
    end;

    [Test]
    procedure FilterByView()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        Ref: RecordRef;
    begin
        MakeBuffer(Stale);
        Ref.Open(Database::"LHS Row"); Ref.SetView('WHERE(Field1=FILTER(1))'); Ref.LockTable();
        CheckWrite(Stale, true, 'gone');
    end;

    [Test]
    procedure FilterGroupTwo()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        Ref: RecordRef;
    begin
        MakeBuffer(Stale);
        Ref.Open(Database::"LHS Row"); Ref.FilterGroup(2); Ref.Field(1).SetRange(1); Ref.FilterGroup(0); Ref.LockTable();
        CheckWrite(Stale, false, 'new');
    end;

    [Test]
    procedure WaitTrue()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        Ref: RecordRef;
    begin
        MakeBuffer(Stale);
        Ref.Open(Database::"LHS Row"); Ref.LockTable(true);
        CheckWrite(Stale, false, 'new');
    end;

    [Test]
    procedure WaitTrueWithFilter()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        Ref: RecordRef;
    begin
        MakeBuffer(Stale);
        Ref.Open(Database::"LHS Row"); Ref.Field(1).SetRange(1); Ref.LockTable(true);
        CheckWrite(Stale, true, 'gone');
    end;

    [Test]
    procedure AfterFindFirst()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        Ref: RecordRef;
    begin
        MakeBuffer(Stale);
        Ref.Open(Database::"LHS Row"); Ref.FindFirst(); Ref.LockTable();
        CheckWrite(Stale, false, 'new');
    end;

    [Test]
    procedure AfterLoop()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        Ref: RecordRef;
    begin
        MakeBuffer(Stale);
        Ref.Open(Database::"LHS Row"); if Ref.FindSet() then repeat until Ref.Next() = 0; Ref.LockTable();
        CheckWrite(Stale, true, 'gone');
    end;

    [Test]
    procedure OfAReadRecord()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        Ref: RecordRef;
    begin
        MakeBuffer(Stale);
        Any.Get(1); Ref.GetTable(Any); Ref.LockTable();
        CheckWrite(Stale, false, 'new');
    end;

    [Test]
    procedure OfAFilteredRecord()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        Ref: RecordRef;
    begin
        MakeBuffer(Stale);
        Any.SetRange(Id, 1); Ref.GetTable(Any); Ref.LockTable();
        CheckWrite(Stale, false, 'new');
    end;

    [Test]
    procedure TwoFilteredLocks()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        Ref: RecordRef;
    begin
        MakeBuffer(Stale);
        Ref.Open(Database::"LHS Row"); Ref.Field(1).SetRange(1); Ref.LockTable(); Ref.Field(1).SetRange(2); Ref.LockTable();
        CheckWrite(Stale, false, 'new');
    end;

    [Test]
    procedure OtherTableFilteredRaises()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        Ref: RecordRef;
    begin
        MakeBuffer(Stale);
        Ref.Open(Database::"LHS Side"); Ref.Field(1).SetRange(1); Ref.LockTable();
        CheckWrite(Stale, false, 'raised');
    end;

    [Test]
    procedure GroupMinusOneOneMatch()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        SideRec: Record "LHS Side";
        Ref: RecordRef;
        Side: RecordRef;
    begin
        MakeBuffer(Stale);
        Ref.Open(Database::"LHS Row"); Ref.FilterGroup(-1); Ref.Field(1).SetRange(1); Ref.Field(2).SetRange('none'); Ref.FilterGroup(0); Ref.LockTable();
        CheckWrite(Stale, false, 'new');
    end;

    [Test]
    procedure GroupMinusOneNoMatch()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        SideRec: Record "LHS Side";
        Ref: RecordRef;
        Side: RecordRef;
    begin
        MakeBuffer(Stale);
        Ref.Open(Database::"LHS Row"); Ref.FilterGroup(-1); Ref.Field(1).SetRange(2); Ref.Field(2).SetRange('none'); Ref.FilterGroup(0); Ref.LockTable(true);
        CheckWrite(Stale, true, 'gone');
    end;

    [Test]
    procedure GroupMinusOneFoundTrueFalse()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        SideRec: Record "LHS Side";
        Ref: RecordRef;
        Side: RecordRef;
    begin
        MakeBuffer(Stale);
        Ref.Open(Database::"LHS Row"); Ref.FilterGroup(-1); Ref.Field(1).SetRange(1); Ref.Field(2).SetRange('none'); Ref.FilterGroup(0); Ref.FindFirst(); Ref.LockTable(true, false);
        CheckWrite(Stale, false, 'new');
    end;

    [Test]
    procedure FilterFindFirstTrueFalse()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        SideRec: Record "LHS Side";
        Ref: RecordRef;
        Side: RecordRef;
    begin
        MakeBuffer(Stale);
        Ref.Open(Database::"LHS Row"); Ref.Field(1).SetRange(1); Ref.FindFirst(); Ref.LockTable(true, false);
        CheckWrite(Stale, false, 'new');
    end;

    [Test]
    procedure FiveLocksFilterChanged()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        SideRec: Record "LHS Side";
        Ref: RecordRef;
        Side: RecordRef;
    begin
        MakeBuffer(Stale);
        Ref.Open(Database::"LHS Row"); Ref.Field(1).SetRange(1); Ref.LockTable(); Ref.Field(1).SetRange(2); Ref.LockTable(); Ref.Field(1).SetRange(3); Ref.LockTable(); Ref.Field(1).SetRange(1); Ref.LockTable(); Ref.Field(1).SetRange(2); Ref.LockTable();
        CheckWrite(Stale, false, 'new');
    end;

    [Test]
    procedure TwoLocksFilterCleared()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        SideRec: Record "LHS Side";
        Ref: RecordRef;
        Side: RecordRef;
    begin
        MakeBuffer(Stale);
        Ref.Open(Database::"LHS Row"); Ref.Field(1).SetRange(1); Ref.LockTable(); Ref.Reset(); Ref.LockTable();
        CheckWrite(Stale, true, 'gone');
    end;

    [Test]
    procedure RepeatedBesideSide()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        SideRec: Record "LHS Side";
        Ref: RecordRef;
        Side: RecordRef;
    begin
        MakeBuffer(Stale);
        Side.Open(Database::"LHS Side"); Side.Field(1).SetRange(1); Side.LockTable(); Side.Field(1).SetRange(2); Side.LockTable(); Ref.Open(Database::"LHS Row"); Ref.Field(1).SetRange(1); Ref.LockTable(); Ref.LockTable();
        CheckWrite(Stale, false, 'new');
    end;

    [Test]
    procedure SideOnlyRepeatedRaises()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        SideRec: Record "LHS Side";
        Ref: RecordRef;
        Side: RecordRef;
    begin
        MakeBuffer(Stale);
        Side.Open(Database::"LHS Side"); Side.Field(1).SetRange(1); Side.LockTable(); Side.Field(1).SetRange(2); Side.LockTable();
        CheckWrite(Stale, false, 'raised');
    end;

    [Test]
    procedure CompanyF1FilterRaises()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        SideRec: Record "LHS Side";
        Ref: RecordRef;
        Side: RecordRef;
    begin
        MakeBuffer(Stale);
        Ref.Open(Database::"LHS Row", false, 'My Company'); Ref.Field(1).SetRange(1); Ref.LockTable();
        CheckWrite(Stale, false, 'raised');
    end;

    [Test]
    procedure CompanyF2FilterRaises()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        SideRec: Record "LHS Side";
        Ref: RecordRef;
        Side: RecordRef;
    begin
        MakeBuffer(Stale);
        SideRec.LockTable(); Ref.Open(Database::"LHS Row", false, 'My Company'); Ref.Field(1).SetRange(1); Ref.LockTable();
        CheckWrite(Stale, false, 'raised');
    end;

    [Test]
    procedure CompanyF4SideTrueRaises()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        SideRec: Record "LHS Side";
        Ref: RecordRef;
        Side: RecordRef;
    begin
        MakeBuffer(Stale);
        Any.ChangeCompany('My Company'); Any.LockTable(); Side.Open(Database::"LHS Side"); Side.LockTable(true);
        CheckWrite(Stale, false, 'raised');
    end;

    [Test]
    procedure CompanyF5SideFilterRaises()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        SideRec: Record "LHS Side";
        Ref: RecordRef;
        Side: RecordRef;
    begin
        MakeBuffer(Stale);
        Side.Open(Database::"LHS Side"); Side.Field(1).SetRange(1); Side.LockTable(); Any.ChangeCompany('My Company'); Any.LockTable();
        CheckWrite(Stale, false, 'raised');
    end;

    [Test]
    procedure CompanyF6BothRaises()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        SideRec: Record "LHS Side";
        Ref: RecordRef;
        Side: RecordRef;
    begin
        MakeBuffer(Stale);
        Side.Open(Database::"LHS Side"); Side.Field(1).SetRange(1); Side.LockTable(); Ref.Open(Database::"LHS Row", false, 'My Company'); Ref.LockTable(true);
        CheckWrite(Stale, false, 'raised');
    end;

    // No cell: a Delete of another row beside the lock stays refused.
    [Test]
    procedure FilterThenDeleteOther()
    var
        Stale: Record "LHS Row";
        Any: Record "LHS Row";
        Ref: RecordRef;
    begin
        MakeBuffer(Stale);
        Ref.Open(Database::"LHS Row"); Ref.Field(1).SetRange(1); Ref.LockTable(); Any.Get(2); Any.Delete(false);
        CheckWrite(Stale, false, 'new');
    end;

    /// <summary>Stale holds row 1 as it was inserted; the stored row has Body 'other', committed.</summary>
    local procedure MakeBuffer(var Stale: Record "LHS Row")
    var
        Other: Record "LHS Row";
    begin
        Stale.DeleteAll();
        Other.Id := 2;
        Other.Insert(false);
        Commit();
        Stale.Id := 1;
        Stale.Insert(false);
        Other.Get(1);
        Other.Body := 'other';
        Other.Modify(false);
        Commit();
    end;

    local procedure CheckWrite(var Stale: Record "LHS Row"; IsDelete: Boolean; Expected: Text)
    var
        Stored: Record "LHS Row";
        Result: Text;
    begin
        Stale.Body := 'new';
        if Expected = 'raised' then begin
            asserterror Stale.Modify(false);
            if GetLastErrorCode() <> 'DB:RecordChanged' then
                Error('raised %1', GetLastErrorCode());
            exit;
        end;
        if IsDelete then
            Stale.Delete(false)
        else
            Stale.Modify(false);
        Result := 'gone';
        if Stored.Get(1) then
            Result := Stored.Body;
        if Result <> Expected then
            Error('the row reads %1', Result);
    end;
}
