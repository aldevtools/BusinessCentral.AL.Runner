table 71112 "Chk Uniq Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Uniq; Code[20]) { }
        field(3; Note; Text[30]) { }
        field(4; Data; Blob) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(UniqueKey; Uniq) { Enabled = false; Unique = true; }
    }
}

table 71113 "Chk Uniq No Blob"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Uniq; Code[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(UniqueKey; Uniq) { Enabled = false; Unique = true; }
    }
}

table 71114 "Chk Uniq Two"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Uniq; Code[20]) { }
        field(3; Other; Code[20]) { }
        field(4; Data; Blob) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(UniqueKey; Uniq, Other) { Enabled = false; Unique = true; }
    }
}

table 71115 "Chk Uniq Int"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Uniq; Integer) { }
        field(4; Data; Blob) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(UniqueKey; Uniq) { Enabled = false; Unique = true; }
    }
}

table 71117 "Chk Uniq Auto"
{
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; Uniq; Code[20]) { }
        field(4; Data; Blob) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(UniqueKey; Uniq) { Enabled = false; Unique = true; }
    }
}

table 71118 "Chk Uniq On"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Uniq; Code[20]) { }
        field(4; Data; Blob) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(UniqueKey; Uniq) { Unique = true; }
    }
}

// Each test seeds rows 1 (SAME) and 2 (OTHER), then writes a duplicate of row 1's Uniq.
codeunit 71112 "Chk Disabled Unique Writes"
{
    Subtype = Test;

    local procedure Seed(var Row: Record "Chk Uniq Row")
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Uniq := 'SAME';
        Row.Insert();
        Row.Init();
        Row.Id := 2;
        Row.Uniq := 'OTHER';
        Row.Insert();
    end;

    // Served: the duplicate is stored.
    [Test]
    procedure DisabledUnique_Insert_Stored_StoresDuplicate()
    var
        Row: Record "Chk Uniq Row";
    begin
        Seed(Row);
        Row.Init();
        Row.Id := 3;
        Row.Uniq := 'SAME';
        if not Row.Insert() then
            Error('insert refused');
        if Row.Count() <> 3 then
            Error('count %1', Row.Count());
    end;

    // Served: the statement form too.
    [Test]
    procedure DisabledUnique_Insert_Stored_Statement_StoresDuplicate()
    var
        Row: Record "Chk Uniq Row";
    begin
        Seed(Row);
        Row.Init();
        Row.Id := 3;
        Row.Uniq := 'SAME';
        Row.Insert();
        if Row.Count() <> 3 then
            Error('count %1', Row.Count());
    end;

    // Served.
    [Test]
    procedure DisabledUnique_Modify_Stored_StoresDuplicate()
    var
        Row: Record "Chk Uniq Row";
    begin
        Seed(Row);
        Row.Get(2);
        Row.Uniq := 'SAME';
        if not Row.Modify() then
            Error('modify refused');
        Row.Get(2);
        if Row.Uniq <> 'SAME' then
            Error('not stored');
    end;

    // Neighbor: a temporary record enforces the disabled key (corpus PR 2226 measures it; main is right).
    [Test]
    procedure DisabledUnique_Insert_Temporary_StillRefuses()
    var
        Row: Record "Chk Uniq Row" temporary;
    begin
        Seed(Row);
        Row.Init();
        Row.Id := 3;
        Row.Uniq := 'SAME';
        if Row.Insert() then
            Error('temporary insert accepted');
    end;

    // Neighbor: the temporary Modify.
    [Test]
    procedure DisabledUnique_Modify_Temporary_StillRefuses()
    var
        Row: Record "Chk Uniq Row" temporary;
    begin
        Seed(Row);
        Row.Get(2);
        Row.Uniq := 'SAME';
        if Row.Modify() then
            Error('temporary modify accepted');
    end;

    // Neighbor: Insert(true) is not measured: main's answer.
    [Test]
    procedure DisabledUnique_InsertTrue_MainsAnswer()
    var
        Row: Record "Chk Uniq Row";
    begin
        Seed(Row);
        Row.Init();
        Row.Id := 3;
        Row.Uniq := 'SAME';
        if Row.Insert(true) then
            Error('Insert(true) accepted (main refuses)');
    end;

    // Neighbor: Modify(true).
    [Test]
    procedure DisabledUnique_ModifyTrue_MainsAnswer()
    var
        Row: Record "Chk Uniq Row";
    begin
        Seed(Row);
        Row.Get(2);
        Row.Uniq := 'SAME';
        if Row.Modify(true) then
            Error('Modify(true) accepted (main refuses)');
    end;

    // Neighbor: Rename.
    [Test]
    procedure DisabledUnique_Rename_MainsAnswer()
    var
        Row: Record "Chk Uniq Row";
    begin
        Seed(Row);
        Row.Get(2);
        Row.Uniq := 'SAME';
        asserterror Row.Rename(5);
        if GetLastErrorText() = '' then
            Error('Rename accepted (main refuses)');
    end;

    // Neighbor: ModifyAll.
    [Test]
    procedure DisabledUnique_ModifyAll_MainsAnswer()
    var
        Row: Record "Chk Uniq Row";
    begin
        Seed(Row);
        Row.SetRange(Id, 2);
        asserterror Row.ModifyAll(Uniq, 'SAME');
        if GetLastErrorText() = '' then
            Error('ModifyAll accepted (main refuses)');
    end;

    // Neighbor: RecordRef.Insert.
    [Test]
    procedure DisabledUnique_RecordRefInsert_MainsAnswer()
    var
        Row: Record "Chk Uniq Row";
        RR: RecordRef;
    begin
        Seed(Row);
        RR.Open(Database::"Chk Uniq Row");
        RR.Field(1).Value := 3;
        RR.Field(2).Value := 'SAME';
        if RR.Insert() then
            Error('RecordRef.Insert accepted (main refuses)');
    end;

    // Neighbor: a blank value.
    [Test]
    procedure DisabledUnique_BlankValue_MainsAnswer()
    var
        Row: Record "Chk Uniq Row";
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        Row.Init();
        Row.Id := 2;
        if Row.Insert() then
            Error('blank duplicate accepted (main refuses)');
    end;

    // Neighbor: a table without a Blob field (a buffered Insert), the result used.
    [Test]
    procedure DisabledUnique_NoBlobTable_MainsAnswer()
    var
        Row: Record "Chk Uniq No Blob";
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Uniq := 'SAME';
        Row.Insert();
        Row.Init();
        Row.Id := 2;
        Row.Uniq := 'SAME';
        if Row.Insert() then
            Error('no-Blob duplicate accepted (main refuses)');
    end;

    // Neighbor: a key of two fields.
    [Test]
    procedure DisabledUnique_TwoFieldKey_MainsAnswer()
    var
        Row: Record "Chk Uniq Two";
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Uniq := 'SAME';
        Row.Other := 'X';
        Row.Insert();
        Row.Init();
        Row.Id := 2;
        Row.Uniq := 'SAME';
        Row.Other := 'X';
        if Row.Insert() then
            Error('two-field duplicate accepted (main refuses)');
    end;

    // Neighbor: an Integer key field.
    [Test]
    procedure DisabledUnique_IntegerKey_MainsAnswer()
    var
        Row: Record "Chk Uniq Int";
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Uniq := 7;
        Row.Insert();
        Row.Init();
        Row.Id := 2;
        Row.Uniq := 7;
        if Row.Insert() then
            Error('integer duplicate accepted (main refuses)');
    end;

    // Neighbor: a table with an AutoIncrement field.
    [Test]
    procedure DisabledUnique_AutoIncrementTable_MainsAnswer()
    var
        Row: Record "Chk Uniq Auto";
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Uniq := 'SAME';
        Row.Insert();
        Row.Init();
        Row.Uniq := 'SAME';
        if Row.Insert() then
            Error('auto-increment duplicate accepted (main refuses)');
    end;

    // Control: the enabled key refuses on stored rows.
    [Test]
    procedure EnabledUnique_Insert_Stored_Refuses()
    var
        Row: Record "Chk Uniq On";
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Uniq := 'SAME';
        Row.Insert();
        Row.Init();
        Row.Id := 2;
        Row.Uniq := 'SAME';
        if Row.Insert() then
            Error('enabled duplicate accepted');
    end;
}

table 71116 "Chk Uniq Trig"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Uniq; Code[10]) { }
        field(3; Other; Integer) { }
        field(4; Data; Blob) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(UniqueKey; Uniq) { Enabled = false; Unique = true; }
    }

    trigger OnInsert()
    begin
        Other += 100;
    end;

    trigger OnModify()
    begin
        Other += 1000;
    end;
}

codeunit 71115 "Chk Uniq Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"Chk Uniq Trig", 'OnBeforeInsertEvent', '', false, false)]
    local procedure BeforeInsert(var Rec: Record "Chk Uniq Trig")
    begin
    end;

    [EventSubscriber(ObjectType::Table, Database::"Chk Uniq Trig", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(var Rec: Record "Chk Uniq Trig")
    begin
    end;
}

codeunit 71114 "Chk Uniq Repeated Writes"
{
    Subtype = Test;

    // A row whose key value already repeats another one: more writes of it, on a table with triggers and subscribers.
    [Test]
    procedure RepeatedKeyRow_WritesAgain()
    var
        Row: Record "Chk Uniq Trig";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Uniq := 'A';
        Row.Insert();
        Row.Id := 2;
        if not Row.Insert() then
            Error('duplicate insert refused');
        Row.Other := 5;
        if not Row.Modify() then
            Error('modify of another field refused');
        Row.Other := 6;
        if not Row.Modify() then
            Error('second modify refused');
        Row.Uniq := 'B';
        if not Row.Modify() then
            Error('modify to a new value refused');
        Row.Uniq := 'A';
        if not Row.Modify() then
            Error('modify back refused');
        if Row.Count() <> 2 then
            Error('count %1', Row.Count());
    end;
}
