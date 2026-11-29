// GetBySystemId of the null Guid on a temporary record (al-runner issue 9563). Rows inserted with Insert() hold the null
// SystemId. The measured rule: the first row in primary key order whose SystemId is null, whatever the filters, key, order
// and position, in the statement and the Boolean form. The tests that expect a row follow the measured cells; the others
// change one fact the cells do not measure and expect main's answer: no row found.
table 50440 "NGN Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "No.") { }
        key(ByName; Name) { }
    }
}

codeunit 50441 "NGN Tests"
{
    Subtype = Test;

    // B1 first, then B0: the first row in key order is not the first inserted.
    local procedure Seed(var T: Record "NGN Row" temporary)
    begin
        T.Reset();
        T.DeleteAll();
        T.Init();
        T."No." := 'B1';
        T.Name := 'aa';
        T.Insert();
        T.Init();
        T."No." := 'B0';
        T.Name := 'zz';
        T.Insert();
    end;

    local procedure ExpectRow(var T: Record "NGN Row" temporary; Expected: Code[20])
    var
        Id: Guid;
    begin
        T.GetBySystemId(Id);
        if T."No." <> Expected then
            Error('Read %1', T."No.");
    end;

    local procedure ExpectMiss(var T: Record "NGN Row" temporary)
    var
        Id: Guid;
    begin
        asserterror T.GetBySystemId(Id);
        if GetLastErrorCode() <> 'DB:RecordNotFound' then
            Error('Expected no row, got %1', GetLastErrorCode());
    end;

    [Test]
    procedure Measured_TwoNullRows_ReadsFirst()
    var
        T: Record "NGN Row" temporary;
    begin
        Seed(T);
        Clear(T);
        ExpectRow(T, 'B0');
    end;

    [Test]
    procedure OneNullRow_ReadsIt()
    var
        T: Record "NGN Row" temporary;
    begin
        T.Init();
        T."No." := 'B5';
        T.Insert();
        Clear(T);
        ExpectRow(T, 'B5');
    end;

    [Test]
    procedure KeySet_ReadsFirstInPrimaryKey()
    var
        T: Record "NGN Row" temporary;
    begin
        Seed(T);
        Clear(T);
        T.SetCurrentKey(Name);
        ExpectRow(T, 'B0');
    end;

    [Test]
    procedure Descending_ReadsFirstInPrimaryKey()
    var
        T: Record "NGN Row" temporary;
    begin
        Seed(T);
        Clear(T);
        T.Ascending(false);
        ExpectRow(T, 'B0');
    end;

    [Test]
    procedure Filtered_IgnoresFilter()
    var
        T: Record "NGN Row" temporary;
    begin
        Seed(T);
        Clear(T);
        T.SetRange("No.", 'B1');
        ExpectRow(T, 'B0');
        if T.GetFilters() <> 'No.: B1' then
            Error('Filters %1', T.GetFilters());
    end;

    [Test]
    procedure MixedRows_SkipsGivenId()
    var
        T: Record "NGN Row" temporary;
    begin
        Seed(T);
        T.Init();
        T."No." := 'A0';
        T.SystemId := '{00000000-0000-0000-0000-0000000000C1}';
        T.Insert(false, true);
        Clear(T);
        ExpectRow(T, 'B0');
    end;

    [Test]
    procedure BooleanForm_ReadsFirst()
    var
        T: Record "NGN Row" temporary;
        Id: Guid;
    begin
        Seed(T);
        Clear(T);
        if not T.GetBySystemId(Id) then
            Error('Not found');
        if T."No." <> 'B0' then
            Error('Read %1', T."No.");
    end;

    [Test]
    procedure FilterGroup_KeepsMiss()
    var
        T: Record "NGN Row" temporary;
    begin
        Seed(T);
        Clear(T);
        T.FilterGroup(2);
        ExpectMiss(T);
    end;

    [Test]
    procedure Marked_KeepsMiss()
    var
        T: Record "NGN Row" temporary;
    begin
        Seed(T);
        T.Get('B1');
        T.Mark(true);
        T.MarkedOnly(true);
        ExpectMiss(T);
    end;

    [Test]
    procedure RecordRef_KeepsMiss()
    var
        T: Record "NGN Row" temporary;
        R: RecordRef;
        Id: Guid;
    begin
        Seed(T);
        Clear(T);
        R.GetTable(T);
        asserterror R.GetBySystemId(Id);
        if GetLastErrorCode() <> 'DB:RecordNotFound' then
            Error('Expected no row, got %1', GetLastErrorCode());
    end;

    [Test]
    procedure Database_KeepsMiss()
    var
        D: Record "NGN Row";
        Id: Guid;
    begin
        D.DeleteAll();
        D.Init();
        D."No." := 'B0';
        D.Insert();
        Clear(D);
        asserterror D.GetBySystemId(Id);
        if GetLastErrorCode() <> 'DB:RecordNotFound' then
            Error('Expected no row, got %1', GetLastErrorCode());
    end;

    [Test]
    procedure EmptyTemp_KeepsMiss()
    var
        T: Record "NGN Row" temporary;
    begin
        ExpectMiss(T);
    end;
}
