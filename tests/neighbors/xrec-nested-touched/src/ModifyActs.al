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
            'integr':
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
    begin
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

codeunit 50112 "XMA Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        State: Codeunit "XMA State";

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
    procedure DeleteMovedKeyAfterGet()
    var
        Row: Record "XMA Row";
    begin
        Prepare(Row);
        Store('NEW');
        DeleteReads(Row, 'X=NEW/buf;');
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

    // On BC the asserterror does not catch this statement Insert's queued error: the test FAILS with "An error was
    // expected inside an ASSERTERROR statement." (assumption asserterror-end-queued-insert-error, issue 11188). Main
    // passes it. Last, so that its flag stays off the other tests.
    [Test]
    procedure GetEx_ModifiesThatRow()
    var
        Row: Record "XMA Row";
    begin
        Prepare(Row);
        State.Arm('getex');
        asserterror Row.Insert(true);
        if State.Dump() <> 'modified EX;' then
            Error('OBS %1 %2', State.Dump(), GetLastErrorText());
    end;
}
