// The tests that never touch the Moved pair: flagged on main (the whole program was), clean on the head.
codeunit 50610 "MTM Clean Before"
{
    Subtype = Test;

    [Test]
    procedure PlainRecord_InsertGetCount()
    var
        Plain: Record "MTM Plain";
        Ref: RecordRef;
    begin
        Plain.Id := 7;
        Plain.Name := 'alpha';
        Plain.Insert();
        Plain.Get(7);
        Ref.Open(Database::"MTM Plain");
        if (Ref.Count() <> 1) or (Plain.Name <> 'alpha') then
            Error('plain');
    end;

    [Test]
    procedure ObjectRow_OfAnotherTable()
    var
        Obj: Record AllObj;
    begin
        Obj.Get(Obj."Object Type"::Table, Database::"MTM Plain");
        if Obj."Object Name" <> 'MTM Plain' then
            Error('object');
    end;

    [Test]
    procedure FieldRows_OfAnotherTable()
    var
        F: Record "Field";
    begin
        F.SetRange(TableNo, Database::"MTM Plain");
        F.SetRange("No.", 2);
        F.FindFirst();
        if F.FieldName <> 'Name' then
            Error('field');
    end;
}

// One test per way to use the pair: flagged on both sides.
codeunit 50611 "MTM Uses"
{
    Subtype = Test;

    [Test]
    procedure RecordVariable()
    var
        Row: Record "MTM Row";
    begin
        if not Row.IsEmpty() then
            Error('rows');
    end;

    [Test]
    procedure TemporaryRecord()
    var
        Row: Record "MTM Row" temporary;
    begin
        Row.Id := 1;
        Row.Insert();
        if Row.Count() <> 1 then
            Error('rows');
    end;

    [Test]
    procedure FieldAssignmentOnly()
    var
        Row: Record "MTM Row";
    begin
        Row.Name := 'x';
        if Row.Name <> 'x' then
            Error('name');
    end;

    [Test]
    procedure RecordRefOpenByNumber()
    var
        Ref: RecordRef;
    begin
        Ref.Open(50600);
        if Ref.Count() <> 0 then
            Error('rows');
    end;

    [Test]
    procedure PageOnThePair()
    var
        P: TestPage "MTM Page";
    begin
        P.OpenView();
        P.Close();
    end;

    [Test]
    procedure QueryOnThePair()
    var
        Q: Query "MTM Query";
    begin
        Q.Open();
        if Q.Read() then
            Error('rows');
        Q.Close();
    end;

    [Test]
    procedure ReportOnThePair()
    begin
        Report.Run(Report::"MTM Report", false);
    end;

    [Test]
    procedure RelationToThePair()
    var
        Reader: Record "MTM Reader";
    begin
        asserterror Reader.Validate("Row Id", 7);
    end;

    [Test]
    procedure FlowFieldOverThePair()
    var
        Reader: Record "MTM Reader";
    begin
        Reader.CalcFields(Rows);
        if Reader.Rows <> 0 then
            Error('rows');
    end;

    [Test]
    procedure FieldRowsOfThePair()
    var
        F: Record "Field";
    begin
        F.SetRange(TableNo, 50600);
        F.FindFirst();
    end;

    [Test]
    procedure ObjectRowOfThePair()
    var
        Obj: Record AllObj;
    begin
        Obj.Get(Obj."Object Type"::Table, 50600);
    end;
}

// A record the test codeunit's own global holds, and one a single instance holds: the later test reads it.
codeunit 50612 "MTM Held"
{
    Subtype = Test;

    var
        Row: Record "MTM Row";

    [Test]
    procedure Global_Fill()
    begin
        Row.Name := 'held';
    end;

    [Test]
    procedure Global_ReadByLaterTest()
    begin
        if Row.Name <> 'held' then
            Error('held');
    end;

    [Test]
    procedure SingleInstance_Fill()
    var
        S: Codeunit "MTM Single";
    begin
        S.Fill();
    end;

    [Test]
    procedure SingleInstance_ReadByLaterTest()
    var
        S: Codeunit "MTM Single";
    begin
        if S.Held() <> 'held' then
            Error('held');
    end;
}

// After the codeunits that used the pair: clean again.
codeunit 50613 "MTM Clean After"
{
    Subtype = Test;

    [Test]
    procedure PlainRecord_InsertGetCount()
    var
        Plain: Record "MTM Plain";
        Ref: RecordRef;
    begin
        Plain.Id := 7;
        Plain.Name := 'alpha';
        Plain.Insert();
        Plain.Get(7);
        Ref.Open(Database::"MTM Plain");
        if (Ref.Count() <> 1) or (Plain.Name <> 'alpha') then
            Error('plain');
    end;
}

// Each codeunit from here on holds one use only: a mark the session kept from an earlier test would hide a missing one.
codeunit 50614 "MTM Global Only"
{
    Subtype = Test;

    var
        Row: Record "MTM Row";

    [Test]
    procedure Global_ReadWithoutAnyRecordMade()
    begin
        if Row.Name <> '' then
            Error('name: %1', Row.Name);
    end;
}

codeunit 50615 "MTM Global OnRun"
{
    Subtype = Test;

    var
        Row: Record "MTM Row";

    trigger OnRun()
    begin
    end;

    [Test]
    procedure Global_ReadAfterOnRun()
    begin
        if Row.Name <> '' then
            Error('name: %1', Row.Name);
    end;
}

codeunit 50616 "MTM Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"MTM Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsert()
    begin
    end;
}

codeunit 50617 "MTM Subscription Rows"
{
    Subtype = Test;

    [Test]
    procedure SubscriptionRowOfThePair()
    var
        Subscription: Record "Event Subscription";
    begin
        Subscription.SetRange("Subscriber Codeunit ID", Codeunit::"MTM Subscriber");
        if not Subscription.FindFirst() then
            Error('no row');
    end;
}

permissionset 50618 "MTM Set"
{
    Assignable = true;
    Permissions = tabledata "MTM Row" = R;
}

codeunit 50619 "MTM Permission Rows"
{
    Subtype = Test;

    [Test]
    procedure MetadataPermissionRowOfThePair()
    var
        Permission: Record "Metadata Permission";
    begin
        Permission.SetRange("Role ID", 'MTM SET');
        if not Permission.FindFirst() then
            Error('no row');
    end;
}

codeunit 50620 "MTM Leaves Rows"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Disabled_LeavesACountOfThePair()
    var
        Row: Record "MTM Row";
        Plain: Record "MTM Plain";
    begin
        Plain.Id := 77 + Row.Count();
        Plain.Insert();
    end;
}

codeunit 50621 "MTM Reads Rows"
{
    Subtype = Test;

    [Test]
    procedure Disabled_LaterCodeunitReadsTheRow()
    var
        Plain: Record "MTM Plain";
    begin
        if Plain.IsEmpty() then
            Error('no row');
    end;
}

codeunit 50600 "MTM Same Number"
{
}

codeunit 50622 "MTM Value Single"
{
    SingleInstance = true;

    var
        Kept: Text;

    procedure Keep(Value: Text)
    begin
        Kept := Value;
    end;

    procedure Get(): Text
    begin
        exit(Kept);
    end;
}

codeunit 50623 "MTM Value In Global"
{
    Subtype = Test;

    var
        Kept: Text;

    [Test]
    procedure Global_BeforeTheValueIsRead()
    begin
        if Kept <> '' then
            Error('kept %1', Kept);
    end;

    [Test]
    procedure Global_ReadsAValueOfTheMarkedRow()
    var
        Obj: Record AllObj;
    begin
        Obj.Get(Obj."Object Type"::Table, 50600);
        Kept := Obj."Object Name";
    end;

    [Test]
    procedure Global_LaterTestUsesTheValue()
    begin
        if Kept <> 'MTM Row' then
            Error('kept %1', Kept);
    end;
}

codeunit 50624 "MTM Value In Single"
{
    Subtype = Test;

    [Test]
    procedure Single_KeepsAValueOfTheMarkedRow()
    var
        Obj: Record AllObj;
        Single: Codeunit "MTM Value Single";
    begin
        Obj.Get(Obj."Object Type"::Table, 50600);
        Single.Keep(Obj."Object Name");
    end;

    [Test]
    procedure Single_LaterTestUsesTheValue()
    var
        Single: Codeunit "MTM Value Single";
    begin
        if Single.Get() <> 'MTM Row' then
            Error('kept %1', Single.Get());
    end;
}

codeunit 50626 "MTM Other Kind"
{
    Subtype = Test;

    [Test]
    procedure CodeunitRow_WithTheNumberOfThePair()
    var
        Obj: Record AllObj;
    begin
        if not Obj.Get(Obj."Object Type"::Codeunit, 50600) then
            Error('no codeunit');
    end;
}

// Disabled codeunits keep the name in isolated storage and the number in a committed number sequence; a later codeunit
// reads them.
codeunit 50627 "MTM Keeps Storage"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Storage_KeepsAValueOfTheMarkedRow()
    var
        Obj: Record AllObj;
    begin
        Obj.Get(Obj."Object Type"::Table, 50600);
        IsolatedStorage.Set('mtm', Obj."Object Name", DataScope::Module);
    end;
}

codeunit 50628 "MTM Reads Storage"
{
    Subtype = Test;

    [Test]
    procedure Storage_LaterCodeunitReadsTheValue()
    var
        Kept: Text;
    begin
        if not IsolatedStorage.Get('mtm', DataScope::Module, Kept) then
            Error('no value');
    end;
}

codeunit 50629 "MTM Keeps Sequence"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Sequence_KeepsANumberOfTheMarkedRow()
    var
        Obj: Record AllObj;
    begin
        Obj.Get(Obj."Object Type"::Table, 50600);
        NumberSequence.Insert('MTM Kept', Obj."Object ID");
        Commit();
    end;
}

codeunit 50630 "MTM Reads Sequence"
{
    Subtype = Test;

    [Test]
    procedure Sequence_LaterCodeunitReadsTheNumber()
    begin
        if NumberSequence.Current('MTM Kept') <> 50600 then
            Error('number');
    end;
}
