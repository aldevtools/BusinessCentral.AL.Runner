// The write triggers of a TableType = CRM table (al-runner issue 7837). Act chooses what the trigger does; it is a global of the table,
// so the variable hands it to its trigger, as TriggerLog does in corpus:"SES CRM Triggered Tests"/Crm_DeleteTrue_RunsOnDelete.
table 50900 "NCT Row"
{
    TableType = CRM;
    fields
    {
        field(1; K; Guid) { }
        field(2; Name; Text[50]) { trigger OnValidate() begin if Act = 'validate' then Note := xRec.Name; end; }
        field(3; Note; Text[100]) { }
    }
    keys { key(PK; K) { Clustered = true; } }

    trigger OnInsert() begin Perform('insert'); end;
    trigger OnModify() begin Perform('modify'); end;
    trigger OnDelete() begin Perform('delete'); end;
    trigger OnRename() begin Perform('rename'); end;

    var
        Act: Text;
        Log: Text;

    procedure SetAct(NewAct: Text) begin Act := NewAct; end;
    procedure GetLog(): Text begin exit(Log); end;
    procedure XRecName(): Text begin exit(xRec.Name); end;

    local procedure Perform(Which: Text)
    var
        Other: Record "NCT Row";
        Plain: Record "NCT Plain";
        Sql: Record "NCT Ordinary";
        Ref: RecordRef;
    begin
        Log += Which + ';';
        case Act of
            '': Note := CopyStr(Which + ' trigger', 1, 100);
            'read name': Note := CopyStr('<' + Name + '>', 1, 100);
            'read key': Note := Format(IsNullGuid(K));
            'key by RecordId': Note := CopyStr(Format(RecordId()), 1, 100);
            'key by RecordRef': begin Ref.GetTable(Rec); Note := CopyStr(Format(Ref.Field(1).Value()), 1, 100); end;
            'write key': K := CreateGuid();
            'read xRec': Note := xRec.Name;
            'read xRec in procedure': Note := CopyStr(Rec.XRecName(), 1, 100);
            'read SystemId': Note := Format(IsNullGuid(SystemId));
            'count rows': Note := Format(Other.Count());
            'ordinary table': begin Sql.DeleteAll(); Sql.Insert(); Note := Format(Sql.Count()); end;
            'other CRM table': begin Plain.K := CreateGuid(); Plain.Insert(); Note := Format(Plain.Count()); end;
            'validate': Validate(Name, 'c');
            'write SystemId': SystemId := CreateGuid();
            'raise': Error('raised');
            'unregister': UnregisterTableConnection(TableConnectionType::CRM, 'NCT');
        end;
    end;
}

table 50901 "NCT Plain"
{
    TableType = CRM;
    fields { field(1; K; Guid) { } field(2; Name; Text[50]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 50906 "NCT Ordinary"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

// Its trigger is one of a table extension.
table 50902 "NCT Extended"
{
    TableType = CRM;
    fields { field(1; K; Guid) { } field(2; Name; Text[50]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

tableextension 50903 "NCT Extension" extends "NCT Extended"
{
    trigger OnBeforeInsert() begin Name := 'extension'; end;
}

// A subscriber listens to its insert event.
table 50904 "NCT Listened"
{
    TableType = CRM;
    fields { field(1; K; Guid) { } field(2; Name; Text[50]) { } }
    keys { key(PK; K) { Clustered = true; } }
    trigger OnInsert() begin Name := 'trigger'; end;
}

codeunit 50905 "NCT Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"NCT Listened", 'OnAfterInsertEvent', '', false, false)]
    local procedure AfterInsert(var Rec: Record "NCT Listened"; RunTrigger: Boolean) begin end;
}

// Tables whose first write asks the setup of the database events: the subscriber logs for the first two, of which the second logs in its
// trigger too, raises for the third, whose key is not a Guid, and leaves nothing behind for every other table.
table 50907 "NCT Asked"
{
    TableType = CRM;
    fields { field(1; K; Guid) { } }
    keys { key(PK; K) { Clustered = true; } }
    trigger OnInsert() begin end;
}

table 50912 "NCT Asked And Logs"
{
    TableType = CRM;
    fields { field(1; K; Guid) { } }
    keys { key(PK; K) { Clustered = true; } }
    trigger OnInsert() var Log: Codeunit "NCT Setup Log"; begin Log.Add('trigger;'); end;
}

table 50908 "NCT Integer Key"
{
    TableType = CRM;
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
    trigger OnInsert() begin end;
}

codeunit 50909 "NCT Setup Log"
{
    SingleInstance = true;

    var
        Log: Text;

    procedure Add(What: Text) begin Log += What; end;
    procedure Take() Taken: Text begin Taken := Log; Log := ''; end;
}

codeunit 50911 "NCT Setup Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Log: Codeunit "NCT Setup Log";
    begin
        case TableId of
            Database::"NCT Asked", Database::"NCT Asked And Logs": Log.Add('setup;');
            Database::"NCT Integer Key": Error('raised');
        end;
    end;
}
