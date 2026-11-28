// GetBySystemId of the null Guid on a temporary record (al-runner issue 9563). The measured shape: two rows inserted with
// Insert(), so both hold the null SystemId, Clear, then the statement form reads the first row in primary key order.
// Every other test changes one fact of that shape and expects main's answer: no row found.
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

    local procedure Seed(var T: Record "NGN Row" temporary)
    begin
        T.Reset();
        T.DeleteAll();
        T.Init();
        T."No." := 'B0';
        T.Name := 'zz';
        T.Insert();
        T.Init();
        T."No." := 'B1';
        T.Name := 'aa';
        T.Insert();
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
        Id: Guid;
    begin
        Seed(T);
        T.Get('B1');
        Id := T.SystemId;
        Clear(T);
        T.GetBySystemId(Id);
        if T."No." <> 'B0' then
            Error('Read %1', T."No.");
    end;

    [Test]
    procedure OneNullRow_ReadsIt()
    var
        T: Record "NGN Row" temporary;
        Id: Guid;
    begin
        T.Init();
        T."No." := 'B5';
        T.Insert();
        Clear(T);
        T.GetBySystemId(Id);
        if T."No." <> 'B5' then
            Error('Read %1', T."No.");
    end;

    [Test]
    procedure KeySet_KeepsMiss()
    var
        T: Record "NGN Row" temporary;
    begin
        Seed(T);
        Clear(T);
        T.SetCurrentKey(Name);
        ExpectMiss(T);
    end;

    [Test]
    procedure Descending_KeepsMiss()
    var
        T: Record "NGN Row" temporary;
    begin
        Seed(T);
        Clear(T);
        T.Ascending(false);
        ExpectMiss(T);
    end;

    [Test]
    procedure Filtered_KeepsMiss()
    var
        T: Record "NGN Row" temporary;
    begin
        Seed(T);
        Clear(T);
        T.SetRange("No.", 'B1');
        ExpectMiss(T);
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
    procedure MixedRows_KeepsMiss()
    var
        T: Record "NGN Row" temporary;
    begin
        Seed(T);
        T.Init();
        T."No." := 'A0';
        T.SystemId := '{00000000-0000-0000-0000-0000000000C1}';
        T.Insert(false, true);
        Clear(T);
        ExpectMiss(T);
    end;

    [Test]
    procedure BooleanForm_KeepsFalse()
    var
        T: Record "NGN Row" temporary;
        Id: Guid;
    begin
        Seed(T);
        Clear(T);
        if T.GetBySystemId(Id) then
            Error('Found %1', T."No.");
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
