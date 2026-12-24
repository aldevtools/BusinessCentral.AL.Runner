// What a trigger does to Rec before Modify inside a running Insert decides the SystemId error (BC 28.5,
// standalone probe 2026-12-23): it stays while Rec holds the SystemId the Insert gave it. And Delete of a buffer that names another
// row, or was never read, under a delete event subscriber.
table 50108 "XMA Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; K; Code[20]) { }
        field(2; Val; Text[30]) { }
    }
    keys { key(PK; K) { Clustered = true; } }

    trigger OnInsert()
    var
        State: Codeunit "XMA State";
    begin
        case State.Act() of
            'none':
                exit;
            'getex':
                Rec.Get('EX');
            'getmissing':
                if Rec.Get('ZZ') then;
            'init':
                Rec.Init();
            'key':
                Rec.K := 'EX';
            'sidnew':
                Rec.SystemId := CreateGuid();
            'sidclear':
                Clear(Rec.SystemId);
            'getexsidnew':
                begin
                    Rec.Get('EX');
                    Rec.SystemId := CreateGuid();
                end;
            'initsidnew':
                begin
                    Rec.Init();
                    Rec.SystemId := CreateGuid();
                end;
            'getout':
                Rec.Get('OUT');
            'integr', 'integrsidnew':
                begin
                    OnInsertCheck(Rec);
                    exit;
                end;
        end;
        Rec.Modify();
        State.Note('modified ' + Rec.K);
    end;

    procedure ReadX()
    var
        State: Codeunit "XMA State";
    begin
        State.Note('X=' + xRec.K + '/' + xRec.Val);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnInsertCheck(var Row: Record "XMA Row")
    begin
    end;
}

codeunit 50109 "XMA State"
{
    SingleInstance = true;

    var
        CurrentAct: Text;
        Lines: Text;

    procedure Arm(NewAct: Text)
    begin
        CurrentAct := NewAct;
        Lines := '';
    end;

    procedure Act(): Text
    begin
        exit(CurrentAct);
    end;

    procedure Note(Line: Text)
    begin
        Lines += Line + ';';
    end;

    procedure Dump(): Text
    begin
        exit(Lines);
    end;
}

codeunit 50111 "XMA Manual Subs"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"XMA Row", 'OnBeforeInsertEvent', '', false, false)]
    local procedure Before(var Rec: Record "XMA Row"; RunTrigger: Boolean)
    var
        State: Codeunit "XMA State";
    begin
        if State.Act() = 'none' then
            Rec.Modify();
    end;

    [EventSubscriber(ObjectType::Table, Database::"XMA Row", 'OnInsertCheck', '', false, false)]
    local procedure Integr(var Row: Record "XMA Row")
    var
        State: Codeunit "XMA State";
    begin
        if State.Act() = 'integrsidnew' then
            Row.SystemId := CreateGuid();
        Row.Modify();
    end;
}

codeunit 50113 "XMA Delete Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"XMA Row", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure Before(var Rec: Record "XMA Row"; RunTrigger: Boolean)
    begin
        Rec.ReadX();
    end;
}

// Inserts the held row under a new key while OnInsert modifies Rec: which error the Modify raises.
codeunit 50114 "XMA Held"
{
    SingleInstance = true;

    var
        State: Codeunit "XMA State";
        NewId: Boolean;
        WithId: Boolean;
        Expected: Text;

    procedure Arm(SetNewId: Boolean; SetWithId: Boolean; SetExpected: Text)
    begin
        NewId := SetNewId;
        WithId := SetWithId;
        Expected := SetExpected;
    end;

    procedure InsertRow(var Row: Record "XMA Row")
    var
        Other: Record "XMA Row";
    begin
        Row.K := 'NEW';
        Row.Val := 'buf';
        if NewId then
            Row.SystemId := CreateGuid();
        State.Arm('modify');
        asserterror
        begin
            if WithId then
                Row.Insert(true, true)
            else
                Row.Insert(true);
            if Other.Count() = 0 then;
        end;
        CheckError();
    end;

    procedure InsertRef(var Ref: RecordRef)
    var
        Other: Record "XMA Row";
    begin
        Ref.Field(1).Value := 'NEW';
        Ref.Field(2).Value := 'buf';
        if NewId then
            Ref.Field(Ref.SystemIdNo).Value := CreateGuid();
        State.Arm('modify');
        asserterror
        begin
            if WithId then
                Ref.Insert(true, true)
            else
                Ref.Insert(true);
            if Other.Count() = 0 then;
        end;
        CheckError();
    end;

    local procedure CheckError()
    begin
        if StrPos(GetLastErrorText(), Expected) = 0 then
            Error('OBS error %1', GetLastErrorText());
    end;
}

interface "XMA IGo"
{
    procedure Go(Row: Record "XMA Row");
}

codeunit 50115 "XMA Impl" implements "XMA IGo"
{
    procedure Go(Row: Record "XMA Row")
    var
        Held: Codeunit "XMA Held";
    begin
        Held.InsertRow(Row);
    end;
}

codeunit 50116 "XMA Pub"
{
    [IntegrationEvent(false, false)]
    procedure OnByValue(Row: Record "XMA Row")
    begin
    end;
}

codeunit 50117 "XMA Pub Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"XMA Pub", 'OnByValue', '', false, false)]
    local procedure OnByValue(Row: Record "XMA Row")
    var
        Held: Codeunit "XMA Held";
    begin
        Held.InsertRow(Row);
    end;
}

codeunit 50112 "XMA Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        State: Codeunit "XMA State";
        Held: Codeunit "XMA Held";

    local procedure Store(NewKey: Code[20])
    var
        Row: Record "XMA Row";
    begin
        Row.K := NewKey;
        Row.Val := 'stored';
        Row.Insert();
    end;

    local procedure Prepare(var Row: Record "XMA Row")
    var
        Other: Record "XMA Row";
    begin
        State.Arm('');
        Other.DeleteAll();
        State.Arm('');
        Store('EX');
        Store('OUT');
        Row.Get('OUT');
        Row.K := 'NEW';
        Row.Val := 'buf';
    end;

    local procedure InsertFails(Act: Text; Expected: Text; Log: Text)
    var
        Row: Record "XMA Row";
    begin
        Prepare(Row);
        State.Arm(Act);
        asserterror Row.Insert(true);
        if StrPos(GetLastErrorText(), Expected) = 0 then
            Error('OBS error %1', GetLastErrorText());
        if State.Dump() <> Log then
            Error('OBS log %1', State.Dump());
    end;

    [Test]
    procedure Init_DoesNotExist()
    begin
        InsertFails('init', 'does not exist', '');
    end;

    [Test]
    procedure GetMissing_SystemId()
    begin
        InsertFails('getmissing', 'SystemId', '');
    end;

    [Test]
    procedure KeyOnly_SystemId()
    begin
        InsertFails('key', 'SystemId', '');
    end;

    [Test]
    procedure ManualBeforeSubscriber_SystemId()
    var
        Subs: Codeunit "XMA Manual Subs";
    begin
        BindSubscription(Subs);
        InsertFails('none', 'SystemId', '');
    end;

    [Test]
    procedure ManualIntegrationSubscriber_SystemId()
    var
        Subs: Codeunit "XMA Manual Subs";
    begin
        BindSubscription(Subs);
        InsertFails('integr', 'SystemId', '');
    end;

    local procedure DeleteReads(var Row: Record "XMA Row"; Expected: Text)
    begin
        State.Arm('');
        if Row.Delete(true) then;
        if State.Dump() <> Expected then
            Error('OBS %1', State.Dump());
    end;

    [Test]
    procedure DeleteMovedKeyAfterInsert()
    var
        Row: Record "XMA Row";
    begin
        Prepare(Row);
        Store('NEW');
        Clear(Row);
        Row.K := 'FIRST';
        State.Arm('none');
        Row.Insert();
        Row.K := 'NEW';
        Row.Val := 'buf';
        DeleteReads(Row, 'X=NEW/buf;');
    end;

    [Test]
    procedure DeleteNeverRead()
    var
        Row: Record "XMA Row";
    begin
        Prepare(Row);
        Store('NEW');
        Clear(Row);
        Row.K := 'NEW';
        Row.Val := 'buf';
        DeleteReads(Row, 'X=NEW/buf;');
    end;

    local procedure OwnInsertThen(Act: Text; Expected: Text)
    var
        Row: Record "XMA Row";
    begin
        State.Arm('');
        Row.DeleteAll();
        State.Arm('');
        Store('EX');
        Row.K := 'FIRST';
        Row.Insert();
        Row.Init();
        Row.K := 'NEW';
        State.Arm(Act);
        asserterror Row.Insert(true);
        if StrPos(GetLastErrorText(), Expected) = 0 then
            Error('OBS error %1', GetLastErrorText());
    end;

    local procedure PresetInsert(Id: Text; Act: Text; Expected: Text)
    var
        Row: Record "XMA Row";
        Other: Record "XMA Row";
    begin
        Prepare(Row);
        case Id of
            'free':
                Row.SystemId := CreateGuid();
            'taken':
                begin
                    Other.Get('EX');
                    Row.SystemId := Other.SystemId;
                end;
        end;
        State.Arm(Act);
        // The count reads the table, so a deferred duplicate-key error is raised inside the asserterror.
        asserterror
        begin
            Row.Insert(true, true);
            if Other.Count() = 0 then;
        end;
        if StrPos(GetLastErrorText(), Expected) = 0 then
            Error('OBS error %1', GetLastErrorText());
    end;

    [Test]
    procedure SidNew_SystemId()
    begin
        InsertFails('sidnew', 'SystemId', '');
    end;

    [Test]
    procedure SidNewOwnInsert_SystemId()
    begin
        OwnInsertThen('sidnew', 'SystemId');
    end;

    [Test]
    procedure SidClear_DoesNotExist()
    begin
        InsertFails('sidclear', 'does not exist', '');
    end;

    [Test]
    procedure SidClearOwnInsert_DoesNotExist()
    begin
        OwnInsertThen('sidclear', 'does not exist');
    end;

    [Test]
    procedure GetExSidNew_SystemId()
    begin
        InsertFails('getexsidnew', 'SystemId', '');
    end;

    [Test]
    procedure InitSidNew_SystemId()
    begin
        InsertFails('initsidnew', 'SystemId', '');
    end;

    [Test]
    procedure IntegrationSidNew_SystemId()
    var
        Subs: Codeunit "XMA Manual Subs";
    begin
        BindSubscription(Subs);
        InsertFails('integrsidnew', 'SystemId', '');
    end;

    [Test]
    procedure PresetOwnId_DoesNotExist()
    begin
        PresetInsert('keep', 'modify', 'does not exist');
    end;

    [Test]
    procedure PresetFreeId_SystemId()
    begin
        PresetInsert('free', 'modify', 'SystemId');
    end;

    [Test]
    procedure PresetTakenId_SystemId()
    begin
        PresetInsert('taken', 'modify', 'SystemId');
    end;

    [Test]
    procedure PresetOwnIdAfterGet_AlreadyExists()
    begin
        PresetInsert('keep', 'getout', 'already exists');
    end;

    [Test]
    procedure PresetTakenIdAfterGet_AlreadyExists()
    begin
        PresetInsert('taken', 'getex', 'already exists');
    end;

    // The row version the record holds can come from any source (SidActs corpus cells, al-runner issue 6924).
    local procedure SourceInsert(Source: Text; NewId: Boolean; WithId: Boolean; Expected: Text)
    var
        Row: Record "XMA Row";
        Src: Record "XMA Row";
        Other: Record "XMA Row";
        Pub: Codeunit "XMA Pub";
        Impl: Codeunit "XMA Impl";
        Go: Interface "XMA IGo";
        Ref: RecordRef;
    begin
        State.Arm('');
        Other.DeleteAll();
        State.Arm('');
        Store('EX');
        Store('OUT');
        case Source of
            'byvalue', 'subvalue', 'ifcvalue':
                Row.Get('OUT');
            'bysystemid':
                begin
                    Src.Get('OUT');
                    Row.GetBySystemId(Src.SystemId);
                end;
            'settable':
                begin
                    Src.Get('OUT');
                    Ref.GetTable(Src);
                    Ref.SetTable(Row);
                end;
            'failedinsert':
                begin
                    Row.Get('OUT');
                    Row.K := 'EX';
                    if Row.Insert() then;
                end;
            'refread':
                begin
                    Ref.Open(Database::"XMA Row");
                    Ref.FindLast();
                end;
            'owninsert':
                begin
                    Row.K := 'FIRST';
                    Row.Insert();
                end;
            'ownmodify':
                begin
                    Row.Get('OUT');
                    Row.Modify();
                end;
            'ownrename':
                begin
                    Row.Get('OUT');
                    Row.Rename('REN');
                end;
            'getclear':
                begin
                    Row.Get('OUT');
                    Clear(Row);
                end;
            'find':
                begin
                    Row.SetRange(K, 'OUT');
                    Row.FindFirst();
                    Row.Reset();
                end;
            'assign':
                begin
                    Src.Get('OUT');
                    Row := Src;
                end;
        end;
        Held.Arm(NewId, WithId, Expected);
        case Source of
            'byvalue':
                ByValue(Row);
            'subvalue':
                Pub.OnByValue(Row);
            'ifcvalue':
                begin
                    Go := Impl;
                    Go.Go(Row);
                end;
            'refread':
                Held.InsertRef(Ref);
            else
                Held.InsertRow(Row);
        end;
    end;

    local procedure ByValue(Row: Record "XMA Row")
    begin
        Held.InsertRow(Row);
    end;

    [Test]
    procedure SourceOwnInsertKeptId_DoesNotExist()
    begin
        SourceInsert('owninsert', false, true, 'does not exist');
    end;

    [Test]
    procedure SourceOwnInsertReplacedId_SystemId()
    begin
        SourceInsert('owninsert', false, false, 'SystemId');
    end;

    [Test]
    procedure SourceOwnModifyNewId_SystemId()
    begin
        SourceInsert('ownmodify', true, true, 'SystemId');
    end;

    [Test]
    procedure SourceOwnRenameReplacedId_SystemId()
    begin
        SourceInsert('ownrename', false, false, 'SystemId');
    end;

    [Test]
    procedure SourceFindNewId_SystemId()
    begin
        SourceInsert('find', true, true, 'SystemId');
    end;

    [Test]
    procedure SourceAssignReplacedId_SystemId()
    begin
        SourceInsert('assign', false, false, 'SystemId');
    end;

    // `Clear` of the record drops the version the `Get` gave it.
    [Test]
    procedure SourceGetClear_DoesNotExist()
    begin
        SourceInsert('getclear', false, false, 'does not exist');
    end;

    [Test]
    procedure SourceAssignKeptId_DoesNotExist()
    begin
        SourceInsert('assign', false, true, 'does not exist');
    end;

    // The held row through a by-value parameter, SetTable, GetBySystemId and a RecordRef read (corpus PR 2555).
    [Test]
    procedure SourceByValueNewId_SystemId()
    begin
        SourceInsert('byvalue', true, true, 'SystemId');
    end;

    [Test]
    procedure SourceByValueKeptId_DoesNotExist()
    begin
        SourceInsert('byvalue', false, true, 'does not exist');
    end;

    [Test]
    procedure SourceSubscriberValueNewId_SystemId()
    begin
        SourceInsert('subvalue', true, true, 'SystemId');
    end;

    [Test]
    procedure SourceSubscriberValueKeptId_DoesNotExist()
    begin
        SourceInsert('subvalue', false, true, 'does not exist');
    end;

    [Test]
    procedure SourceInterfaceValueNewId_SystemId()
    begin
        SourceInsert('ifcvalue', true, true, 'SystemId');
    end;

    [Test]
    procedure SourceInterfaceValueKeptId_DoesNotExist()
    begin
        SourceInsert('ifcvalue', false, true, 'does not exist');
    end;

    [Test]
    procedure SourceSetTableNewId_SystemId()
    begin
        SourceInsert('settable', true, true, 'SystemId');
    end;

    [Test]
    procedure SourceSetTableKeptId_DoesNotExist()
    begin
        SourceInsert('settable', false, true, 'does not exist');
    end;

    [Test]
    procedure SourceGetBySystemIdNewId_SystemId()
    begin
        SourceInsert('bysystemid', true, true, 'SystemId');
    end;

    [Test]
    procedure SourceGetBySystemIdKeptId_DoesNotExist()
    begin
        SourceInsert('bysystemid', false, true, 'does not exist');
    end;

    // Business Central keeps the id of OUT through the failed Insert (corpus PR 2555 SidHeld_FailIns).
    [Test]
    procedure SourceFailedInsertKeptId_DoesNotExist()
    begin
        SourceInsert('failedinsert', false, true, 'does not exist');
    end;

    [Test]
    procedure SourceRecordRefReadNewId_SystemId()
    begin
        SourceInsert('refread', true, true, 'SystemId');
    end;

    [Test]
    procedure SourceRecordRefReadKeptId_DoesNotExist()
    begin
        SourceInsert('refread', false, true, 'does not exist');
    end;
}
