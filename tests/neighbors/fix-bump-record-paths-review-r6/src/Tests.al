table 51300 "NR6 Item"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Kind; Integer) { }
        field(3; Amount; Decimal) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

// The function forms of SetLoadFields, AddLoadFields and SetBaseLoadFields answer from the list RecordRef.SetTable handed
// on (corpus PR 1951 SetTable_* :411-710 for the transfer, record/load-fields/Y67AddLoadFlow.al for the answers): a chain,
// so each pass carries load-fields-set-table-list.
codeunit 51302 "NR6 SetTable Function Forms"
{
    Subtype = Test;

    local procedure Check(Got: Boolean; Want: Boolean)
    begin
        if Got <> Want then
            Error('Check failed: got %1, want %2', Got, Want);
    end;

    [Test]
    procedure ST6_HandedOnNoList_AddLoadFieldsFunction()
    var
        Item: Record "NR6 Item";
        RecRef: RecordRef;
    begin
        // The RecordRef has no list: Item gets the full load, where AddLoadFields(fields) answers No.
        Item.SetLoadFields(Kind);
        RecRef.Open(Database::"NR6 Item");
        RecRef.SetTable(Item);
        Check(Item.AddLoadFields(Amount), false);
    end;

    [Test]
    procedure ST6_HandedOnKind_SetLoadFieldsFunction()
    var
        Item: Record "NR6 Item";
        RecRef: RecordRef;
    begin
        // Item had no list; the RecordRef hands on Kind, so Kind, Amount changes the list: Yes.
        RecRef.GetTable(Item);
        RecRef.SetLoadFields(2);
        RecRef.SetTable(Item);
        Check(Item.SetLoadFields(Kind, Amount), true);
    end;

    [Test]
    procedure ST6_HandedOnNoList_SetBaseLoadFieldsFunction()
    var
        Item: Record "NR6 Item";
        RecRef: RecordRef;
    begin
        // The RecordRef has no list: Item gets the full load, where SetBaseLoadFields answers false.
        Item.SetLoadFields(Kind);
        RecRef.Open(Database::"NR6 Item");
        RecRef.SetTable(Item);
        Check(Item.SetBaseLoadFields(), false);
    end;
}
