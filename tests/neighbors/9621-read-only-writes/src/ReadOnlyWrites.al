// Writes at a transaction type that does not write, in an app that subscribes to the global triggers: the shapes next to
// record/TxTypeSetAfterCall.al TxS16 to TxS34 (codeunit "TxS Set After Call") of the corpus.
table 77200 "NB RO Plain"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Note; Text[10])
        {
            trigger OnValidate()
            var
                Row: Record "NB RO Plain";
            begin
                if Note <> 'nested' then
                    exit;
                Row.Id := 3;
                Row.Insert();
            end;
        }
    }
    keys { key(PK; Id) { } }
}
table 77201 "NB RO Insert On"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Note; Text[10])
        {
            trigger OnValidate()
            var
                Row: Record "NB RO Plain";
            begin
                if Note <> 'nested' then
                    exit;
                Row.Id := 3;
                Row.Insert();
            end;
        }
    }
    keys { key(PK; Id) { } }
}
table 77202 "NB RO Modify On"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Note; Text[10])
        {
            trigger OnValidate()
            var
                Row: Record "NB RO Plain";
            begin
                if Note <> 'nested' then
                    exit;
                Row.Id := 3;
                Row.Insert();
            end;
        }
    }
    keys { key(PK; Id) { } }
}
table 77203 "NB RO Delete On"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Note; Text[10])
        {
            trigger OnValidate()
            var
                Row: Record "NB RO Plain";
            begin
                if Note <> 'nested' then
                    exit;
                Row.Id := 3;
                Row.Insert();
            end;
        }
    }
    keys { key(PK; Id) { } }
}
table 77204 "NB RO Rename On"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Note; Text[10])
        {
            trigger OnValidate()
            var
                Row: Record "NB RO Plain";
            begin
                if Note <> 'nested' then
                    exit;
                Row.Id := 3;
                Row.Insert();
            end;
        }
    }
    keys { key(PK; Id) { } }
}
table 77205 "NB RO Mask On"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Note; Text[10])
        {
            trigger OnValidate()
            var
                Row: Record "NB RO Plain";
            begin
                if Note <> 'nested' then
                    exit;
                Row.Id := 3;
                Row.Insert();
            end;
        }
    }
    keys { key(PK; Id) { } }
}
table 77206 "NB RO Listened"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Note; Text[10])
        {
            trigger OnValidate()
            var
                Row: Record "NB RO Plain";
            begin
                if Note <> 'nested' then
                    exit;
                Row.Id := 3;
                Row.Insert();
            end;
        }
    }
    keys { key(PK; Id) { } }
}
table 77208 "NB RO Never Asked"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Note; Text[10])
        {
            trigger OnValidate()
            var
                Row: Record "NB RO Plain";
            begin
                if Note <> 'nested' then
                    exit;
                Row.Id := 3;
                Row.Insert();
            end;
        }
    }
    keys { key(PK; Id) { } }
}
table 77209 "NB RO Asked Inside"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Note; Text[10])
        {
            trigger OnValidate()
            var
                Row: Record "NB RO Plain";
            begin
                if Note <> 'nested' then
                    exit;
                Row.Id := 3;
                Row.Insert();
            end;
        }
    }
    keys { key(PK; Id) { } }
}
table 77210 "NB RO Ask Raises"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Note; Text[10])
        {
            trigger OnValidate()
            var
                Row: Record "NB RO Plain";
            begin
                if Note <> 'nested' then
                    exit;
                Row.Id := 3;
                Row.Insert();
            end;
        }
    }
    keys { key(PK; Id) { } }
}
table 77207 "NB RO Numbered"
{
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; Note; Text[10])
        {
            trigger OnValidate()
            var
                Row: Record "NB RO Plain";
            begin
                if Note <> 'nested' then
                    exit;
                Row.Id := 3;
                Row.Insert();
            end;
        }
    }
    keys { key(PK; Id) { } }
}
codeunit 77211 "NB RO Global Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetGlobalTableTriggerMask', '', false, false)]
    local procedure Mask(TableId: Integer; var TableTriggerMask: Integer)
    begin
        if TableId = Database::"NB RO Mask On" then
            TableTriggerMask := 15;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Inside: Record "NB RO Asked Inside";
    begin
        case TableId of
            Database::"NB RO Insert On":
                OnDatabaseInsert := true;
            Database::"NB RO Modify On":
                OnDatabaseModify := true;
            Database::"NB RO Delete On":
                OnDatabaseDelete := true;
            Database::"NB RO Rename On":
                OnDatabaseRename := true;
            Database::"NB RO Ask Raises":
                Error('no answer');
            Database::"NB RO Asked Inside":
                begin
                    Commit();
                    CurrentTransactionType(TransactionType::Snapshot);
                    Inside.Id := 5;
                    Inside.Insert();
                end;
        end;
    end;
}
codeunit 77212 "NB RO Table Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"NB RO Listened", 'OnBeforeInsertEvent', '', false, false)]
    local procedure BeforeInsert(var Rec: Record "NB RO Listened")
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB RO Helper", 'OnRaisedIsolated', '', false, false)]
    local procedure RaisedIsolated()
    var
        Row: Record "NB RO Plain";
    begin
        Commit();
        Row.Id := 9;
        Row.Insert();
        Error('undone');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB RO Helper", 'OnRaised', '', false, false)]
    local procedure Raised()
    var
        Helper: Codeunit "NB RO Helper";
    begin
        Helper.InsertPlain(2);
    end;
}
codeunit 77213 "NB RO Helper"
{
    trigger OnRun()
    begin
        InsertPlain(2);
    end;

    procedure InsertPlain(Id: Integer)
    var
        Row: Record "NB RO Plain";
    begin
        Row.Id := Id;
        Row.Insert();
    end;

    procedure RaiseIsolated()
    begin
        OnRaisedIsolated();
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnRaisedIsolated()
    begin
    end;

    procedure Raise()
    begin
        OnRaised();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaised()
    begin
    end;
}
page 77214 "NB RO Page"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            field(Entry; Entry)
            {
                ApplicationArea = All;
                trigger OnValidate()
                var
                    Helper: Codeunit "NB RO Helper";
                begin
                    Helper.InsertPlain(2);
                end;
            }
        }
    }
    var
        Entry: Text;
}
table 77217 "NB RO Related"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; "Plain Id"; Integer) { TableRelation = "NB RO Plain"; }
        field(3; "Plain Rows"; Integer) { FieldClass = FlowField; CalcFormula = count("NB RO Plain"); }
    }
    keys { key(PK; Id) { } }
}
table 77218 "NB RO Extended"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}
tableextension 77219 "NB RO Extension" extends "NB RO Extended"
{
    fields { field(77219; "NB RO Added"; Integer) { } }
}
query 77216 "NB RO Rows"
{
    elements
    {
        dataitem(Plain; "NB RO Plain")
        {
            column(Id; Id) { }
        }
    }
}
codeunit 77215 "NB RO Tests"
{
    Subtype = Test;

    [Test]
    procedure SetAfterUpdateInsert()
    var
        Row: Record "NB RO Plain";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Update);
        Row.Id := 2;
        Row.Insert();
        CurrentTransactionType(TransactionType::Browse);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetNoLocksAfterUpdateInsert()
    var
        Row: Record "NB RO Plain";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Update);
        Row.Id := 2;
        Row.Insert();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetSameAfterBrowseRead()
    var
        Row: Record "NB RO Plain";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Browse);
        Row.FindFirst();
        CurrentTransactionType(TransactionType::Browse);
        if CurrentTransactionType() <> TransactionType::Browse then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateModify()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Update);
        Row.Note := 'x';
        Row.Modify();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateDelete()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Update);
        Row.Delete();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateDeleteAll()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Update);
        Row.DeleteAll();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateDeleteAllNoRows()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Update);
        Row.SetRange(Id, -1);
        Row.DeleteAll();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateModifyAll()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Update);
        Row.ModifyAll(Note, 'x');
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateRename()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Update);
        Row.Rename(2);
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateTruncate()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Update);
        Row.Truncate();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateInsertAsCondition()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Update);
        Row.Id := 2;
        if Row.Insert() then;
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateInsertRunTrigger()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Update);
        Row.Id := 2;
        Row.Insert(true);
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateRecordRefInsert()
    var
        Row: Record "NB RO Plain";
        RowRef: RecordRef;
    begin
        StartAt(Row, TransactionType::Update);
        RowRef.GetTable(Row);
        RowRef.Field(1).Value := 2;
        RowRef.Insert();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateGetThenInsert()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Update);
        Row.Get(1);
        Row.Id := 2;
        Row.Insert();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateIsolatedStorageSet()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Update);
        IsolatedStorage.Set('NB', 'x');
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetSameAfterReportGet()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Report);
        Row.Get(1);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Report then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetSameAfterReportGetBySystemId()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Report);
        Row.GetBySystemId(Row.SystemId);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Report then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetSameAfterReportFind()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Report);
        Row.Find('-');
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Report then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetSameAfterReportFindLast()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Report);
        Row.FindLast();
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Report then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetSameAfterReportFindSet()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Report);
        Row.FindSet();
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Report then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetSameAfterReportFindSetNext()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Report);
        Row.FindSet();
        if Row.Next() = 0 then;
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Report then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetSameAfterReportCount()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Report);
        if Row.Count() = 0 then;
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Report then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetSameAfterReportIsEmpty()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Report);
        if Row.IsEmpty() then;
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Report then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetSameAfterReportFindFirstAsCondition()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Report);
        if Row.FindFirst() then;
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Report then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetSameAfterReportRecordRefFindFirst()
    var
        Row: Record "NB RO Plain";
        RowRef: RecordRef;
    begin
        StartAt(Row, TransactionType::Report);
        RowRef.GetTable(Row);
        RowRef.FindFirst();
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Report then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateTwoInserts()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Update);
        Row.Id := 2;
        Row.Insert();
        Row.Id := 3;
        Row.Insert();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateFindFirstThenInsert()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Update);
        Row.FindFirst();
        Row.Id := 2;
        Row.Insert();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateLockTableThenInsert()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Update);
        Row.LockTable();
        Row.Id := 2;
        Row.Insert();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateInsertThenLockTable()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Update);
        Row.Id := 2;
        Row.Insert();
        Row.LockTable();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateIsolatedStorageContainsThenInsert()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Update);
        if IsolatedStorage.Contains('NB') then;
        Row.Id := 2;
        Row.Insert();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateQueryThenInsert()
    var
        Row: Record "NB RO Plain";
        Rows: Query "NB RO Rows";
    begin
        StartAt(Row, TransactionType::Update);
        Rows.Open();
        Rows.Read();
        Rows.Close();
        Row.Id := 2;
        Row.Insert();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    // The isolated subscriber commits, inserts and raises. Its Insert is undone, and the caller's phase, of a Get, comes back.
    [Test]
    procedure SetSameAfterUpdateGetThenIsolatedSubscriber()
    var
        Row: Record "NB RO Plain";
        Helper: Codeunit "NB RO Helper";
    begin
        StartAt(Row, TransactionType::Update);
        Row.Get(1);
        Helper.RaiseIsolated();
        CurrentTransactionType(TransactionType::Update);
        Done();
    end;

    // The TableRelation check of the Validate reads the related table.
    [Test]
    procedure SetsAfterUpdateInsertThenValidateRelation()
    var
        Row: Record "NB RO Plain";
        Related: Record "NB RO Related";
    begin
        StartAt(Row, TransactionType::Update);
        Row.Id := 2;
        Row.Insert();
        Related.Validate("Plain Id", 1);
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateValidateRelationThenInsert()
    var
        Row: Record "NB RO Plain";
        Related: Record "NB RO Related";
    begin
        StartAt(Row, TransactionType::Update);
        Related.Validate("Plain Id", 1);
        Row.Id := 2;
        Row.Insert();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateInsertThenCalcFields()
    var
        Row: Record "NB RO Plain";
        Related: Record "NB RO Related";
    begin
        StartAt(Row, TransactionType::Update);
        Row.Id := 2;
        Row.Insert();
        Related.CalcFields("Plain Rows");
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateNumberSequenceThenInsert()
    var
        Row: Record "NB RO Plain";
    begin
        if not NumberSequence.Exists('NBROSequence') then
            NumberSequence.Insert('NBROSequence');
        StartAt(Row, TransactionType::Update);
        Row.Id := NumberSequence.Next('NBROSequence') + 2;
        Row.Insert();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateInsertThenNumberSequence()
    var
        Row: Record "NB RO Plain";
    begin
        if not NumberSequence.Exists('NBROSequence') then
            NumberSequence.Insert('NBROSequence');
        StartAt(Row, TransactionType::Update);
        Row.Id := 2;
        Row.Insert();
        Row.Id := NumberSequence.Next('NBROSequence');
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetsAfterUpdateInsertOfExtendedTable()
    var
        Row: Record "NB RO Plain";
        Extended: Record "NB RO Extended";
    begin
        // Two writes first, so that the subscribers of the global triggers are not asked inside the measured Insert.
        StartAt(Row, TransactionType::UpdateNoLocks);
        Extended.Id := 1;
        if Extended.Insert() then;
        Extended.Delete();
        Commit();
        CurrentTransactionType(TransactionType::Update);
        Extended.Id := 1;
        Extended.Insert();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    // The Insert stores no row. Its error comes with the next statement that needs the table, here the Commit.
    [Test]
    procedure SetsAfterUpdateInsertOfDuplicateKey()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Update);
        Row.Id := 1;
        Row.Insert();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        asserterror Commit();
        Done();
    end;

    // The table has an AutoIncrement field.
    [Test]
    procedure SetsAfterUpdateNumberedInsert()
    var
        Row: Record "NB RO Plain";
        Numbered: Record "NB RO Numbered";
    begin
        StartAt(Row, TransactionType::Update);
        Numbered.Insert();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        CurrentTransactionType(TransactionType::Browse);
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Update then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetSameAfterReportFindFirstWithAutoCalcFields()
    var
        Row: Record "NB RO Plain";
        Related: Record "NB RO Related";
    begin
        StartAt(Row, TransactionType::UpdateNoLocks);
        if Related.IsEmpty() then
            Related.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Report);
        Related.SetAutoCalcFields("Plain Rows");
        Related.FindFirst();
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Report then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    // The table of the tests below, with nothing set on the record: the pinned read.
    [Test]
    procedure SetSameAfterReportFindFirstOfRelated()
    var
        Row: Record "NB RO Plain";
        Related: Record "NB RO Related";
    begin
        StartAt(Row, TransactionType::UpdateNoLocks);
        if Related.IsEmpty() then
            Related.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Report);
        Related.FindFirst();
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Report then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetSameAfterReportFindFirstFilteredOnFlowField()
    var
        Row: Record "NB RO Plain";
        Related: Record "NB RO Related";
    begin
        StartAt(Row, TransactionType::UpdateNoLocks);
        if Related.IsEmpty() then
            Related.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Report);
        Related.SetRange("Plain Rows", 1);
        Related.FindFirst();
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Report then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetSameAfterReportFindFirstFilteredOnFlowFieldInGroup()
    var
        Row: Record "NB RO Plain";
        Related: Record "NB RO Related";
    begin
        StartAt(Row, TransactionType::UpdateNoLocks);
        if Related.IsEmpty() then
            Related.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Report);
        Related.FilterGroup(2);
        Related.SetFilter("Plain Rows", '>0');
        Related.FilterGroup(0);
        Related.FindFirst();
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Report then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetSameAfterReportFindFirstFilteredOnField()
    var
        Row: Record "NB RO Plain";
        Related: Record "NB RO Related";
    begin
        StartAt(Row, TransactionType::UpdateNoLocks);
        if Related.IsEmpty() then
            Related.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Report);
        Related.SetRange("Plain Id", 0);
        Related.FindFirst();
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Report then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetSameAfterReportFindFirstDescending()
    var
        Row: Record "NB RO Plain";
        Related: Record "NB RO Related";
    begin
        StartAt(Row, TransactionType::UpdateNoLocks);
        if Related.IsEmpty() then
            Related.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Report);
        Related.Ascending(false);
        Related.FindFirst();
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Report then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetSameAfterReportFindFirstWithLoadFields()
    var
        Row: Record "NB RO Plain";
        Related: Record "NB RO Related";
    begin
        StartAt(Row, TransactionType::UpdateNoLocks);
        if Related.IsEmpty() then
            Related.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Report);
        Related.SetLoadFields("Plain Id");
        Related.FindFirst();
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Report then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    // The FindSet(true) before the Commit leaves the variable at ReadIsolation UpdLock.
    [Test]
    procedure SetSameAfterReportFindFirstAfterFindSetForUpdate()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::UpdateNoLocks);
        Row.FindSet(true);
        Commit();
        CurrentTransactionType(TransactionType::Report);
        Row.FindFirst();
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Report then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetSameAfterReportFindFirstOfVirtualTable()
    var
        Row: Record "NB RO Plain";
        Number: Record Integer;
    begin
        StartAt(Row, TransactionType::Report);
        Number.SetRange(Number, 1, 3);
        Number.FindFirst();
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Report then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure SetSameAfterReportFindFirstOfAllObj()
    var
        Row: Record "NB RO Plain";
        Object: Record AllObj;
    begin
        StartAt(Row, TransactionType::Report);
        Object.FindFirst();
        CurrentTransactionType(TransactionType::Report);
        if CurrentTransactionType() <> TransactionType::Report then
            Error('the type is %1', CurrentTransactionType());
        Done();
    end;

    [Test]
    procedure Snapshot_Insert()
    var
        Row: Record "NB RO Plain";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        Row.Id := 2;
        asserterror Row.Insert();
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure Browse_Modify()
    var
        Row: Record "NB RO Plain";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Browse);
        Row.Get(1);
        Row.Note := 'x';
        asserterror Row.Modify();
        Refused(Format(TransactionType::Browse));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure Report_Delete()
    var
        Row: Record "NB RO Plain";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Report);
        Row.Get(1);
        asserterror Row.Delete();
        Refused(Format(TransactionType::Report));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure Snapshot_DeleteAll()
    var
        Row: Record "NB RO Plain";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        asserterror Row.DeleteAll();
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure Browse_ModifyAll()
    var
        Row: Record "NB RO Plain";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Browse);
        Row.Get(1);
        asserterror Row.ModifyAll(Note, 'x');
        Refused(Format(TransactionType::Browse));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure Report_DeleteAllNoRows()
    var
        Row: Record "NB RO Plain";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Report);
        Row.Get(1);
        Row.SetRange(Id, 99);
        asserterror Row.DeleteAll();
        Row.Reset();
        Refused(Format(TransactionType::Report));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure HelperProcedure()
    var
        Row: Record "NB RO Plain";
        Helper: Codeunit "NB RO Helper";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        asserterror Helper.InsertPlain(2);
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure Browse_DeleteAllNoRows()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Browse);
        Row.SetRange(Id, -1);
        asserterror Row.DeleteAll();
        Refused('Browse');
        Done();
    end;

    [Test]
    procedure Snapshot_DeleteAllNoRows()
    var
        Row: Record "NB RO Plain";
    begin
        StartAt(Row, TransactionType::Snapshot);
        Row.SetRange(Id, -1);
        asserterror Row.DeleteAll();
        Refused('Snapshot');
        Done();
    end;

    [Test]
    procedure InsertTriggerOn_Insert()
    var
        Row: Record "NB RO Insert On";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        Row.Id := 2;
        asserterror Row.Insert();
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure InsertTriggerOn_Modify()
    var
        Row: Record "NB RO Insert On";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        Row.Note := 'x';
        asserterror Row.Modify();
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure ModifyTriggerOn_Modify()
    var
        Row: Record "NB RO Modify On";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        Row.Note := 'x';
        asserterror Row.Modify();
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure ModifyTriggerOn_ModifyAll()
    var
        Row: Record "NB RO Modify On";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        asserterror Row.ModifyAll(Note, 'x');
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure DeleteTriggerOn_Delete()
    var
        Row: Record "NB RO Delete On";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        asserterror Row.Delete();
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure DeleteTriggerOn_DeleteAll()
    var
        Row: Record "NB RO Delete On";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        asserterror Row.DeleteAll();
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure RenameTriggerOn_Insert()
    var
        Row: Record "NB RO Rename On";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        Row.Id := 2;
        asserterror Row.Insert();
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure MaskOn_Insert()
    var
        Row: Record "NB RO Mask On";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        Row.Id := 2;
        asserterror Row.Insert();
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure TableEventSubscriber()
    var
        Row: Record "NB RO Listened";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        Row.Id := 2;
        asserterror Row.Insert();
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure AutoIncrement()
    var
        Row: Record "NB RO Numbered";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        Row.Id := 2;
        asserterror Row.Insert();
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure RunTrigger()
    var
        Row: Record "NB RO Plain";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        Row.Id := 2;
        asserterror Row.Insert(true);
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure DuplicateKey()
    var
        Row: Record "NB RO Plain";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        asserterror Row.Insert();
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure ModifyUnchanged()
    var
        Row: Record "NB RO Plain";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        asserterror Row.Modify();
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure ModifyAllNoRows()
    var
        Row: Record "NB RO Plain";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        Row.SetRange(Id, 99);
        asserterror Row.ModifyAll(Note, 'x');
        Row.Reset();
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure RenameRow()
    var
        Row: Record "NB RO Plain";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        asserterror Row.Rename(2);
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure ResultUsed()
    var
        Row: Record "NB RO Plain";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        Row.Id := 2;
        asserterror if Row.Insert() then;
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure ThroughRecordRef()
    var
        Row: Record "NB RO Plain";
        Ref: RecordRef;
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        Row.Id := 2;
        Ref.GetTable(Row);
        asserterror Ref.Insert();
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure InTryFunction()
    var
        Row: Record "NB RO Plain";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        asserterror TryInsert();
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure InCodeunitRun()
    var
        Row: Record "NB RO Plain";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        asserterror Codeunit.Run(Codeunit::"NB RO Helper");
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure InSubscriber()
    var
        Row: Record "NB RO Plain";
        Helper: Codeunit "NB RO Helper";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        asserterror Helper.Raise();
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure InFieldTrigger()
    var
        Row: Record "NB RO Plain";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        asserterror Row.Validate(Note, 'nested');
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    [Test]
    procedure InPageTrigger()
    var
        Row: Record "NB RO Plain";
        Card: TestPage "NB RO Page";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Get(1);
        Card.OpenEdit();
        asserterror Card.Entry.SetValue('x');
        Refused(Format(TransactionType::Snapshot));
        if (Row.Count() <> 1) or not Row.Get(1) or (Row.Note <> '') then
            Error('the rows changed');
        Done();
    end;

    // The first write of the table in the session is the one at Snapshot: nothing has asked for its setup.
    [Test]
    procedure NeverAsked()
    var
        Row: Record "NB RO Never Asked";
    begin
        Commit();
        CurrentTransactionType(TransactionType::Snapshot);
        Row.Id := 1;
        asserterror Row.Insert();
        Refused('Snapshot');
        Done();
    end;

    // The subscriber writes the table it is asked about, before it has answered.
    [Test]
    procedure AskedInside()
    var
        Row: Record "NB RO Asked Inside";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.Id := 1;
        asserterror Row.Insert();
        Refused('Snapshot');
        Done();
    end;

    // The ask of the earlier write raised, so there is no answer.
    [Test]
    procedure AskRaised()
    var
        Row: Record "NB RO Ask Raises";
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.Id := 1;
        asserterror Row.Insert();
        CurrentTransactionType(TransactionType::Snapshot);
        asserterror Row.Insert();
        Refused('Snapshot');
        Done();
    end;

    // A temporary record writes, and an UpdateNoLocks transaction writes.
    [Test]
    procedure TemporaryAndNoLocksWrite()
    var
        Row: Record "NB RO Plain";
        TempRow: Record "NB RO Plain" temporary;
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(TransactionType::Browse);
        TempRow.Id := 1;
        TempRow.Insert();
        if (TempRow.Count() <> 1) or (Row.Count() <> 1) then
            Error('the rows');
        Done();
    end;

    // The table's setup was asked for by the writes in this company only. The last test, so that no test runs after its refusal.
    [Test]
    procedure OtherCompany_Insert()
    var
        Row: Record "NB RO Plain";
        Company: Record Company;
    begin
        Company.Name := 'NB Other Co';
        Company.Insert();
        StartAt(Row, TransactionType::Snapshot);
        Row.ChangeCompany('NB Other Co');
        Row.Id := 2;
        asserterror Row.Insert();
        Refused('Snapshot');
        Done();
    end;

    // One committed row, and the type set before any database call.
    local procedure StartAt(var Row: Record "NB RO Plain"; Type: TransactionType)
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        CurrentTransactionType(Type);
    end;

    local procedure Refused(Type: Text)
    begin
        if GetLastErrorCode() <> 'DB:TransActionIsReadOnly' then
            Error('%1: %2', GetLastErrorCode(), GetLastErrorText());
        if Format(CurrentTransactionType()) <> Type then
            Error('the type is %1', CurrentTransactionType());
    end;

    local procedure Done()
    begin
        Commit();
        CurrentTransactionType(TransactionType::UpdateNoLocks);
    end;

    [TryFunction]
    local procedure TryInsert()
    var
        Row: Record "NB RO Plain";
    begin
        Row.Id := 2;
        Row.Insert();
    end;
}
