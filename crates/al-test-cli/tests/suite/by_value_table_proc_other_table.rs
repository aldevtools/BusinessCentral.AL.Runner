//! A record handed by value to a procedure of another table, `Buffer.Proc(Entry)` (al-runner issue 8385): the copy has the
//! view of a fresh record from the callers corpus:"BVT By Value Table Proc Tests" measures. The others are flagged by the
//! assumption that measures them, or refused.

use crate::record_copy_reports::{PASS, VIEW_REFUSED, check, run};

const OTHER_TABLE: &str = r##"
table 50170 "BO Entry"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Item Code"; Code[20]) { }
        field(3; "Location Code"; Code[10]) { }
        field(4; Quantity; Decimal) { }
        field(5; "Location Filter"; Code[10]) { FieldClass = FlowFilter; }
        field(6; "Item Qty"; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("BO Entry".Quantity where("Item Code" = field("Item Code"), "Location Code" = field("Location Filter")));
        }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByItem; "Item Code", "Location Code") { SumIndexFields = Quantity; }
    }

    procedure OwnToTry(): Boolean
    var
        Entry: Record "BO Entry";
    begin
        Entry.SetRange("Item Code", 'ITEM-A');
        exit(TryOwn(Entry));
    end;

    [TryFunction]
    local procedure TryOwn(E: Record "BO Entry")
    begin
        if E.GetFilters() <> '' then
            Error('filters');
    end;

    procedure ViaBuffer(): Text
    var
        Buffer: Record "BO Buffer";
    begin
        exit(Buffer.Describe(Rec));
    end;
}

table 50171 "BO Buffer"
{
    TableType = Temporary;
    fields { field(1; "Line No."; Integer) { } field(2; Info; Text[250]) { } }
    keys { key(PK; "Line No.") { Clustered = true; } }

    procedure Describe(E: Record "BO Entry"): Text
    begin
        exit('id=' + Format(E."Entry No.") + ' f={' + E.GetFilters() + '} n=' + Format(E.Count()) + ' key=' + E.CurrentKey()
            + ' asc=' + Format(E.Ascending()) + ' grp=' + Format(E.FilterGroup()));
    end;

    procedure RecRefOf(E: Record "BO Entry"): Text
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(E);
        exit('rid=' + Format(RecRef.RecordId) + ' f={' + RecRef.GetFilters() + '} n=' + Format(RecRef.Count()) + ' view=' + RecRef.GetView(false));
    end;

    procedure FromOwnCode(): Text
    var
        Entry: Record "BO Entry";
    begin
        Entry.SetRange("Item Code", 'ITEM-A');
        exit(Describe(Entry));
    end;

    [TryFunction]
    procedure TryDescribe(E: Record "BO Entry")
    begin
        if E.GetFilters() <> '' then
            Error('filters');
    end;
}

table 50172 "BO Holder"
{
    fields { field(1; "Line No."; Integer) { } field(2; Info; Text[250]) { } }
    keys { key(PK; "Line No.") { Clustered = true; } }

    trigger OnInsert()
    var
        Entry: Record "BO Entry";
        Buffer: Record "BO Buffer";
    begin
        Entry.SetRange("Item Code", 'ITEM-A');
        Info := CopyStr(Buffer.Describe(Entry), 1, MaxStrLen(Info));
    end;

    procedure Describe(E: Record "BO Entry"): Text
    begin
        exit('id=' + Format(E."Entry No.") + ' f={' + E.GetFilters() + '} n=' + Format(E.Count()) + ' key=' + E.CurrentKey());
    end;

    procedure FromOtherTable(): Text
    var
        Entry: Record "BO Entry";
        Buffer: Record "BO Buffer";
    begin
        Entry.SetCurrentKey("Item Code", "Location Code");
        Entry.SetRange("Item Code", 'ITEM-A');
        Entry.FindFirst();
        exit(Buffer.Describe(Entry));
    end;

    [Obsolete('A caller with an attribute.', '1.0')]
    procedure FromObsolete(): Text
    var
        Entry: Record "BO Entry";
        Buffer: Record "BO Buffer";
    begin
        Entry.SetRange("Item Code", 'ITEM-A');
        exit(Buffer.Describe(Entry));
    end;
}

tableextension 50173 "BO Holder Ext" extends "BO Holder"
{
    procedure ExtDescribe(E: Record "BO Entry"): Text
    begin
        exit('f={' + E.GetFilters() + '}');
    end;

    procedure FromExtension(): Text
    var
        Entry: Record "BO Entry";
        Buffer: Record "BO Buffer";
    begin
        Entry.SetRange("Item Code", 'ITEM-A');
        exit(Buffer.Describe(Entry));
    end;
}

codeunit 50174 "BO Availability"
{
    // The reporter's shape (issue 8385): Base Application's codeunit 5530 "Calc. Item Availability".TryGetQtyOnInventory
    // hands a filtered Item Ledger Entry to table 5530 "Inventory Event Buffer".TransferInventoryQty.
    procedure Collect(ItemCode: Code[20]; var Buffer: Record "BO Buffer"): Text
    var
        Entry: Record "BO Entry";
    begin
        Entry.SetCurrentKey("Item Code", "Location Code");
        Entry.SetRange("Item Code", ItemCode);
        Entry.FindFirst();
        Entry.SetRange("Location Code", Entry."Location Code");
        Entry.CalcSums(Quantity);
        exit(Buffer.RecRefOf(Entry));
    end;
}

codeunit 50175 "BO Test"
{
    Subtype = Test;

    local procedure Seed()
    var
        Entry: Record "BO Entry";
        Holder: Record "BO Holder";
    begin
        Entry.DeleteAll();
        Holder.DeleteAll();
        Add(1, 'ITEM-A', 'BLUE');
        Add(2, 'ITEM-A', 'BLUE');
        Add(3, 'ITEM-A', 'RED');
        Add(4, 'ITEM-B', 'BLUE');
    end;

    local procedure Add(No: Integer; Item: Code[20]; Location: Code[10])
    var
        Entry: Record "BO Entry";
    begin
        Entry."Entry No." := No;
        Entry."Item Code" := Item;
        Entry."Location Code" := Location;
        Entry.Quantity := No;
        Entry.Insert();
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure Reporter_FromCodeunit_Fresh()
    var
        Buffer: Record "BO Buffer";
        Availability: Codeunit "BO Availability";
    begin
        Seed();
        Expect(Availability.Collect('ITEM-A', Buffer), 'rid=BO Entry: 1 f={} n=4 view=VERSION(1) SORTING(Field1)');
    end;

    [Test]
    procedure RichView_FromTestCodeunit_Fresh()
    var
        Entry: Record "BO Entry";
        Buffer: Record "BO Buffer";
    begin
        Seed();
        Entry.SetCurrentKey("Item Code", "Location Code");
        Entry.Ascending(false);
        Entry.SetRange("Item Code", 'ITEM-A');
        Entry.FilterGroup(2);
        Entry.SetRange("Location Code", 'BLUE');
        Entry.FilterGroup(0);
        Entry.FindFirst();
        Entry.Mark(true);
        Expect(Buffer.Describe(Entry), 'id=2 f={} n=4 key=Entry No. asc=Yes grp=0');
    end;

    [Test]
    procedure SecondaryKey_NoFilter_Fresh()
    var
        Entry: Record "BO Entry";
        Buffer: Record "BO Buffer";
    begin
        Seed();
        Entry.SetCurrentKey("Item Code", "Location Code");
        Expect(Buffer.Describe(Entry), 'id=0 f={} n=4 key=Entry No. asc=Yes grp=0');
    end;

    [Test]
    procedure NormalTable_TemporaryVariable_Fresh()
    var
        Entry: Record "BO Entry";
        Holder: Record "BO Holder" temporary;
    begin
        Seed();
        Entry.SetRange("Item Code", 'ITEM-B');
        Expect(Holder.Describe(Entry), 'id=0 f={} n=4 key=Entry No.');
    end;

    [Test]
    procedure FromOtherTableProcedure_Fresh()
    var
        Holder: Record "BO Holder";
    begin
        Seed();
        Expect(Holder.FromOtherTable(), 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
    end;

    [Test]
    procedure FromOtherTableTrigger_Fresh()
    var
        Holder: Record "BO Holder";
    begin
        Seed();
        Holder."Line No." := 1;
        Holder.Insert(true);
        Expect(Holder.Info, 'id=0 f={} n=4 key=Entry No. asc=Yes grp=0');
    end;

    [Test]
    procedure NoFilter_KeepsMain()
    var
        Entry: Record "BO Entry";
        Buffer: Record "BO Buffer";
    begin
        Seed();
        Entry.Get(3);
        Expect(Buffer.Describe(Entry), 'id=3 f={} n=4 key=Entry No. asc=Yes grp=0');
    end;

    [Test]
    procedure FlowFieldFilter_Fresh()
    var
        Entry: Record "BO Entry";
        Buffer: Record "BO Buffer";
    begin
        Seed();
        Entry.SetRange("Location Filter", 'BLUE');
        Entry.SetFilter("Item Qty", '>%1', 3);
        Expect(Buffer.Describe(Entry), 'id=0 f={} n=4 key=Entry No. asc=Yes grp=0');
    end;

    // Measured by corpus PR 3293 (ByValueFacts_OtherTable_ReadIsolation_SecondKeyNoFilter), not pinned yet: the primary key.
    [Test]
    procedure ReadIsolation_SecondaryKey_NoFilter_Flagged()
    var
        Entry: Record "BO Entry";
        Buffer: Record "BO Buffer";
    begin
        Seed();
        Entry.SetCurrentKey("Item Code", "Location Code");
        Entry.ReadIsolation := IsolationLevel::ReadCommitted;
        Expect(Buffer.Describe(Entry), 'id=0 f={} n=4 key=Entry No. asc=Yes grp=0');
    end;

    // No cell has a level on a descending primary key: refused as before.
    [Test]
    procedure ReadIsolation_PrimaryKeyDescending_Refused()
    var
        Entry: Record "BO Entry";
        Buffer: Record "BO Buffer";
    begin
        Seed();
        Entry.Ascending(false);
        Entry.ReadIsolation := IsolationLevel::ReadCommitted;
        Expect(Buffer.Describe(Entry), '');
    end;

    // No cell has a SetLoadFields, or the default level, on a descending secondary key: refused as before.
    [Test]
    procedure SetLoadFields_SecondaryKeyDescending_Refused()
    var
        Entry: Record "BO Entry";
        Buffer: Record "BO Buffer";
    begin
        Seed();
        Entry.SetCurrentKey("Item Code", "Location Code");
        Entry.Ascending(false);
        Entry.SetLoadFields(Quantity);
        Entry.FindFirst();
        Entry.ReadIsolation := IsolationLevel::ReadCommitted;
        Expect(Buffer.Describe(Entry), '');
    end;

    // No cell changes the row after its read: main's view, the caller's key.
    [Test]
    procedure SetLoadFields_SecondaryKey_InitAfterRead_KeepsMain()
    var
        Entry: Record "BO Entry";
        Buffer: Record "BO Buffer";
    begin
        Seed();
        Entry.SetCurrentKey("Item Code", "Location Code");
        Entry.SetLoadFields(Quantity);
        Entry.FindFirst();
        Entry.Init();
        Entry.ReadIsolation := IsolationLevel::ReadCommitted;
        Expect(Buffer.Describe(Entry), 'id=1 f={} n=4 key=Item Code,Location Code asc=Yes grp=0');
    end;

    [Test]
    procedure SetLoadFields_SecondaryKey_AssignedUnloadedField_KeepsMain()
    var
        Entry: Record "BO Entry";
        Buffer: Record "BO Buffer";
    begin
        Seed();
        Entry.SetCurrentKey("Item Code", "Location Code");
        Entry.SetLoadFields("Item Code");
        Entry.FindFirst();
        Entry.Quantity := 7;
        Expect(Buffer.Describe(Entry), 'id=1 f={} n=4 key=Item Code,Location Code asc=Yes grp=0');
    end;

    // Served: cells `TableRecCaller_UpdLock` and `TableCallee_Loaded` of tests/neighbors/by-value-isolation-6924-callees.
    [Test]
    procedure FromParameterTableCode_Flagged()
    var
        Entry: Record "BO Entry";
    begin
        Seed();
        Entry.SetRange("Item Code", 'ITEM-A');
        Entry.FindFirst();
        Expect(Entry.ViaBuffer(), 'id=1 f={} n=4 key=Entry No. asc=Yes grp=0');
    end;

    [Test]
    procedure FromOwnTableCode_Flagged()
    var
        Buffer: Record "BO Buffer";
    begin
        Seed();
        Expect(Buffer.FromOwnCode(), 'id=0 f={} n=4 key=Entry No. asc=Yes grp=0');
    end;

    // Served: cells `TableExtCaller_UpdLock` and `TableCallee_Loaded` of tests/neighbors/by-value-isolation-6924-callees.
    [Test]
    procedure FromTableExtension_Flagged()
    var
        Holder: Record "BO Holder";
    begin
        Seed();
        Expect(Holder.FromExtension(), 'id=0 f={} n=4 key=Entry No. asc=Yes grp=0');
    end;

    [Test]
    procedure TableExtensionProcedure_Refused()
    var
        Entry: Record "BO Entry";
        Holder: Record "BO Holder";
    begin
        Seed();
        Entry.SetRange("Item Code", 'ITEM-A');
        Expect(Holder.ExtDescribe(Entry), '');
    end;

    [Test]
    procedure Group3Filter_Refused()
    var
        Entry: Record "BO Entry";
        Buffer: Record "BO Buffer";
    begin
        Seed();
        Entry.FilterGroup(3);
        Entry.SetRange("Item Code", 'ITEM-A');
        Entry.FilterGroup(0);
        Expect(Buffer.Describe(Entry), '');
    end;

    [Test]
    procedure FieldDescending_Refused()
    var
        Entry: Record "BO Entry";
        Buffer: Record "BO Buffer";
    begin
        Seed();
        Entry.SetCurrentKey("Item Code", "Location Code");
        Entry.SetAscending("Location Code", false);
        Entry.SetRange("Item Code", 'ITEM-A');
        Expect(Buffer.Describe(Entry), '');
    end;

    // Last: a filter in filter group 1 is seen by every record of the table in the session.
    [Test]
    procedure Group1Filter_Refused()
    var
        Entry: Record "BO Entry";
        Buffer: Record "BO Buffer";
    begin
        Seed();
        Entry.FilterGroup(1);
        Entry.SetRange("Item Code", 'ITEM-A');
        Entry.FilterGroup(0);
        Expect(Buffer.Describe(Entry), '');
    end;
}

codeunit 50176 "BO N1"
{
    Subtype = Test;

    [Test]
    procedure CalleeTryFunction_Flagged()
    var
        Entry: Record "BO Entry";
        Buffer: Record "BO Buffer";
    begin
        Entry.SetRange("Item Code", 'ITEM-A');
        Buffer.TryDescribe(Entry);
    end;
}

codeunit 50177 "BO N2"
{
    Subtype = Test;

    [Test]
    procedure ThirdTableProcedureWithAttribute_Flagged()
    var
        Holder: Record "BO Holder";
    begin
        Holder.FromObsolete();
    end;
}

codeunit 50178 "BO N3"
{
    Subtype = Test;

    [Test]
    procedure ReadIsolationWithFilter_Flagged()
    var
        Entry: Record "BO Entry";
        Buffer: Record "BO Buffer";
    begin
        Entry.ReadIsolation := IsolationLevel::ReadCommitted;
        Entry.SetCurrentKey("Item Code", "Location Code");
        Entry.SetRange("Item Code", 'ITEM-A');
        Buffer.Describe(Entry);
    end;
}

codeunit 50179 "BO N4"
{
    Subtype = Test;

    [Test]
    procedure OwnTableCalleeTryFunction_Flagged()
    var
        Entry: Record "BO Entry";
    begin
        Entry.OwnToTry();
    end;
}
"##;

#[test]
fn by_value_record_of_another_table_gets_a_fresh_view_from_measured_callers() {
    let o = run(OTHER_TABLE, "BO Test");
    let want = [
        ("Reporter_FromCodeunit_Fresh", PASS, false),
        ("RichView_FromTestCodeunit_Fresh", PASS, false),
        // Main kept the declared secondary key here (no filter, plain view); BC gives the primary key
        // (corpus:"BVT By Value Table Proc Tests"/ByValueTableProc_OtherTable_SecondaryKey_NoFilter).
        ("SecondaryKey_NoFilter_Fresh", PASS, false),
        ("NormalTable_TemporaryVariable_Fresh", PASS, false),
        ("FromOtherTableProcedure_Fresh", PASS, false),
        ("FromOtherTableTrigger_Fresh", PASS, false),
        ("NoFilter_KeepsMain", PASS, false),
        ("FlowFieldFilter_Fresh", PASS, false),
        ("ReadIsolation_SecondaryKey_NoFilter_Flagged", PASS, true),
        ("ReadIsolation_PrimaryKeyDescending_Refused", VIEW_REFUSED, false),
        ("SetLoadFields_SecondaryKeyDescending_Refused", VIEW_REFUSED, false),
        ("SetLoadFields_SecondaryKey_InitAfterRead_KeepsMain", PASS, false),
        (
            "SetLoadFields_SecondaryKey_AssignedUnloadedField_KeepsMain",
            PASS,
            false,
        ),
        ("FromParameterTableCode_Flagged", PASS, true),
        // A local of another table handed within its own table: a fresh view (corpus PR 1604, open,
        // record/filters/ByValueHandOnView.al E_OwnProcedure_Proc_Group0Init; assumption by-value-hand-on-view).
        ("FromOwnTableCode_Flagged", PASS, true),
        ("FromTableExtension_Flagged", PASS, true),
        ("TableExtensionProcedure_Refused", VIEW_REFUSED, false),
        ("Group1Filter_Refused", VIEW_REFUSED, false),
        ("Group3Filter_Refused", VIEW_REFUSED, false),
        ("FieldDescending_Refused", VIEW_REFUSED, false),
    ];
    check(&o, &want);
}

/// Shapes beside the pinned cells that corpus PR 2875 measures: the pinned view, flagged
/// (assumption `by-value-beside-pinned-cells`).
#[test]
fn a_by_value_record_in_a_shape_beside_the_pinned_cells_is_flagged() {
    let neighbors = [
        ("BO N1", "CalleeTryFunction_Flagged"),
        ("BO N2", "ThirdTableProcedureWithAttribute_Flagged"),
        ("BO N3", "ReadIsolationWithFilter_Flagged"),
        ("BO N4", "OwnTableCalleeTryFunction_Flagged"),
    ];
    for (codeunit, test) in neighbors {
        check(&run(OTHER_TABLE, codeunit), &[(test, PASS, true)]);
    }
}
