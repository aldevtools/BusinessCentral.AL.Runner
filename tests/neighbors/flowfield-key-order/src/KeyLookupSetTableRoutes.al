table 75996 "LKN Route Line"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; "Setup Code"; Code[10]) { }
        field(3; Qty; Integer) { }
        field(10; Ranking; Integer) { FieldClass = FlowField; CalcFormula = lookup("LKN Num Setup".Amount where("Code" = field("Setup Code"))); }
    }
    keys { key(PK; "No.") { } }
}

// RecordRef.SetTable from a RecordRef that has a lookup FlowField key, by the route that gave it the key and by the kind of
// the target.
codeunit 75997 "LKN Route Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Initialize()
    var
        L: Record "LKN Route Line";
    begin
        L.DeleteAll();
        L."No." := 'A';
        L.Qty := 2;
        L.Insert();
        L."No." := 'B';
        L.Qty := 3;
        L.Insert();
        Commit();
    end;

    local procedure ViewRef(var Ref: RecordRef)
    begin
        Ref.Open(Database::"LKN Route Line");
        Ref.SetView('SORTING(Ranking)');
    end;

    local procedure GetRef(var Ref: RecordRef)
    var
        L: Record "LKN Route Line";
    begin
        L.SetCurrentKey(Ranking);
        Ref.GetTable(L);
    end;

    local procedure DoGet(var L: Record "LKN Route Line")
    begin
        L.Get('A');
        if L.Qty <> 2 then
            Error('qty %1', L.Qty);
    end;

    local procedure DoInsert(var L: Record "LKN Route Line")
    begin
        L."No." := 'C';
        L.Insert();
        if L.Count() < 1 then
            Error('count %1', L.Count());
    end;

    local procedure DoDelete(var L: Record "LKN Route Line")
    begin
        L."No." := 'A';
        L.Delete();
    end;

    local procedure DoRename(var L: Record "LKN Route Line")
    begin
        L."No." := 'A';
        L.Rename('D');
        if L."No." <> 'D' then
            Error('no %1', L."No.");
    end;

    local procedure DoCalcSums(var L: Record "LKN Route Line"; Expected: Integer)
    begin
        L.CalcSums(Qty);
        if L.Qty <> Expected then
            Error('sum %1', L.Qty);
    end;

    local procedure AddRow(var T: Record "LKN Route Line" temporary)
    begin
        T."No." := 'A';
        T.Qty := 2;
        T.Insert();
    end;

    [Test]
    procedure SetView_Normal_Get()
    var
        L: Record "LKN Route Line";
        Ref: RecordRef;
    begin
        Initialize();
        ViewRef(Ref);
        Ref.SetTable(L);
        DoGet(L);
    end;

    // GetTable of a record that SetTable filled keeps the fact of its own source. First in the codeunit: no refused
    // step runs before it.
    [Test]
    procedure GetTableOfASetTableTarget_Normal_Delete()
    var
        L: Record "LKN Route Line";
        L2: Record "LKN Route Line";
        Ref: RecordRef;
        Ref2: RecordRef;
    begin
        Initialize();
        ViewRef(Ref);
        Ref.SetTable(L);
        Ref2.GetTable(L);
        Ref2.SetTable(L2);
        DoDelete(L2);
    end;

    [Test]
    procedure SetView_Normal_Insert()
    var
        L: Record "LKN Route Line";
        Ref: RecordRef;
    begin
        Initialize();
        ViewRef(Ref);
        Ref.SetTable(L);
        DoInsert(L);
    end;

    [Test]
    procedure SetView_Normal_Delete()
    var
        L: Record "LKN Route Line";
        Ref: RecordRef;
    begin
        Initialize();
        ViewRef(Ref);
        Ref.SetTable(L);
        DoDelete(L);
    end;

    [Test]
    procedure SetView_Normal_Rename()
    var
        L: Record "LKN Route Line";
        Ref: RecordRef;
    begin
        Initialize();
        ViewRef(Ref);
        Ref.SetTable(L);
        DoRename(L);
    end;

    [Test]
    procedure SetView_Normal_CalcSums()
    var
        L: Record "LKN Route Line";
        Ref: RecordRef;
    begin
        Initialize();
        ViewRef(Ref);
        Ref.SetTable(L);
        DoCalcSums(L, 5);
    end;

    [Test]
    procedure SetView_Temporary_Get()
    var
        T: Record "LKN Route Line" temporary;
        Ref: RecordRef;
    begin
        Initialize();
        AddRow(T);
        ViewRef(Ref);
        Ref.SetTable(T);
        DoGet(T);
    end;

    [Test]
    procedure SetView_Temporary_Insert()
    var
        T: Record "LKN Route Line" temporary;
        Ref: RecordRef;
    begin
        Initialize();
        AddRow(T);
        ViewRef(Ref);
        Ref.SetTable(T);
        DoInsert(T);
    end;

    [Test]
    procedure SetView_Temporary_Delete()
    var
        T: Record "LKN Route Line" temporary;
        Ref: RecordRef;
    begin
        Initialize();
        AddRow(T);
        ViewRef(Ref);
        Ref.SetTable(T);
        DoDelete(T);
    end;

    [Test]
    procedure SetView_Temporary_Rename()
    var
        T: Record "LKN Route Line" temporary;
        Ref: RecordRef;
    begin
        Initialize();
        AddRow(T);
        ViewRef(Ref);
        Ref.SetTable(T);
        DoRename(T);
    end;

    [Test]
    procedure SetView_Temporary_CalcSums()
    var
        T: Record "LKN Route Line" temporary;
        Ref: RecordRef;
    begin
        Initialize();
        AddRow(T);
        ViewRef(Ref);
        Ref.SetTable(T);
        DoCalcSums(T, 2);
    end;

    [Test]
    procedure GetTable_Temporary_Get()
    var
        T: Record "LKN Route Line" temporary;
        Ref: RecordRef;
    begin
        Initialize();
        AddRow(T);
        GetRef(Ref);
        Ref.SetTable(T);
        DoGet(T);
    end;

    [Test]
    procedure GetTable_Temporary_Insert()
    var
        T: Record "LKN Route Line" temporary;
        Ref: RecordRef;
    begin
        Initialize();
        AddRow(T);
        GetRef(Ref);
        Ref.SetTable(T);
        DoInsert(T);
    end;

    [Test]
    procedure GetTable_Temporary_Delete()
    var
        T: Record "LKN Route Line" temporary;
        Ref: RecordRef;
    begin
        Initialize();
        AddRow(T);
        GetRef(Ref);
        Ref.SetTable(T);
        DoDelete(T);
    end;

    [Test]
    procedure GetTable_Temporary_Rename()
    var
        T: Record "LKN Route Line" temporary;
        Ref: RecordRef;
    begin
        Initialize();
        AddRow(T);
        GetRef(Ref);
        Ref.SetTable(T);
        DoRename(T);
    end;

    [Test]
    procedure GetTable_Temporary_CalcSums()
    var
        T: Record "LKN Route Line" temporary;
        Ref: RecordRef;
    begin
        Initialize();
        AddRow(T);
        GetRef(Ref);
        Ref.SetTable(T);
        DoCalcSums(T, 2);
    end;

    // The RecordRef got its key from GetTable and then set a key of its own.
    [Test]
    procedure GetTableThenSetView_Normal_Delete()
    var
        L: Record "LKN Route Line";
        Ref: RecordRef;
    begin
        Initialize();
        GetRef(Ref);
        Ref.SetView('SORTING(Ranking)');
        Ref.SetTable(L);
        DoDelete(L);
    end;

    // The key comes from RecordRef.Copy of a record, also on a RecordRef that had a GetTable before.
    [Test]
    procedure GetTableThenRefCopy_Normal_Delete()
    var
        L: Record "LKN Route Line";
        L2: Record "LKN Route Line";
        Ref: RecordRef;
    begin
        Initialize();
        GetRef(Ref);
        L2.SetCurrentKey(Ranking);
        Ref.Copy(L2);
        Ref.SetTable(L);
        DoDelete(L);
    end;

    // From here on every test is one the head refuses.
    [Test]
    procedure GetTable_Normal_Get()
    var
        L: Record "LKN Route Line";
        Ref: RecordRef;
    begin
        Initialize();
        GetRef(Ref);
        Ref.SetTable(L);
        DoGet(L);
    end;

    [Test]
    procedure GetTable_Normal_Insert()
    var
        L: Record "LKN Route Line";
        Ref: RecordRef;
    begin
        Initialize();
        GetRef(Ref);
        Ref.SetTable(L);
        DoInsert(L);
    end;

    [Test]
    procedure GetTable_Normal_Delete()
    var
        L: Record "LKN Route Line";
        Ref: RecordRef;
    begin
        Initialize();
        GetRef(Ref);
        Ref.SetTable(L);
        DoDelete(L);
    end;

    [Test]
    procedure GetTable_Normal_Rename()
    var
        L: Record "LKN Route Line";
        Ref: RecordRef;
    begin
        Initialize();
        GetRef(Ref);
        Ref.SetTable(L);
        DoRename(L);
    end;

    [Test]
    procedure GetTable_Normal_CalcSums()
    var
        L: Record "LKN Route Line";
        Ref: RecordRef;
    begin
        Initialize();
        GetRef(Ref);
        Ref.SetTable(L);
        DoCalcSums(L, 5);
    end;
}
