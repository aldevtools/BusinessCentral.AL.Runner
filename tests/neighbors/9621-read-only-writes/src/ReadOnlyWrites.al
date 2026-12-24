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
