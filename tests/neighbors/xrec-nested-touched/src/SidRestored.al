// A table trigger or an OnBefore event subscriber puts the SystemId of the row back before the write, by assignment or by
// reading the row again (BC 28.5, handoffs of review round 13). The head equals Business Central on the Modify() that runs no
// trigger. It keeps main's answer where main differs from BC: a stale buffer with the id assigned (BC: DB:RecordChanged) and a
// Rename after the row was read again (BC: the SystemId error).
table 50170 "R13 Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; K; Code[20]) { }
        field(2; Val; Text[30]) { }
    }
    keys { key(PK; K) { Clustered = true; } }

    trigger OnModify()
    var
        Arm: Codeunit "R13 Arm";
    begin
        Arm.Hit('T', Rec);
    end;

    trigger OnRename()
    var
        Arm: Codeunit "R13 Arm";
    begin
        Arm.Hit('T', Rec);
    end;
}

codeunit 50170 "R13 Arm"
{
    SingleInstance = true;

    var
        HookAt: Text;
        How: Text;
        Saved: Guid;
        Trace: Text;
        Active: Boolean;

    procedure Set(NewAt: Text; NewHow: Text; Id: Guid)
    begin
        HookAt := NewAt;
        How := NewHow;
        Saved := Id;
        Trace := '';
        Active := true;
    end;

    procedure Stop()
    begin
        Active := false;
    end;

    procedure Ran(): Text
    begin
        exit(Trace);
    end;

    procedure Hit(From: Text; var Rec: Record "R13 Row")
    var
        NewKey: Code[20];
        NewVal: Text[30];
    begin
        if not Active then
            exit;
        Trace += From;
        if From <> HookAt then
            exit;
        case How of
            'assign':
                Rec.SystemId := Saved;
            'reread':
                begin
                    NewKey := Rec.K;
                    NewVal := Rec.Val;
                    if NewKey = 'B' then
                        Rec.Get('A')
                    else
                        Rec.Get(NewKey);
                    Rec.K := NewKey;
                    Rec.Val := NewVal;
                end;
        end;
    end;

    [EventSubscriber(ObjectType::Table, Database::"R13 Row", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(var Rec: Record "R13 Row")
    begin
        Hit('S', Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"R13 Row", 'OnBeforeRenameEvent', '', false, false)]
    local procedure BeforeRename(var Rec: Record "R13 Row")
    begin
        Hit('S', Rec);
    end;
}

codeunit 50171 "R13 Worker"
{
    var
        Op: Text;
        HookAt: Text;
        How: Text;
        Stale: Boolean;

    procedure Prepare(NewOp: Text; NewStale: Boolean; NewAt: Text; NewHow: Text)
    begin
        Op := NewOp;
        Stale := NewStale;
        HookAt := NewAt;
        How := NewHow;
    end;

    trigger OnRun()
    var
        Row: Record "R13 Row";
        Other: Record "R13 Row";
        Arm: Codeunit "R13 Arm";
    begin
        Row.Get('A');
        if Stale then begin
            Other.Get('A');
            Other.Val := 'other';
            Other.Modify();
        end;
        Arm.Set(HookAt, How, Row.SystemId);
        Row.SystemId := CreateGuid();
        Row.Val := 'mine';
        case Op of
            'Modify':
                Row.Modify();
            'ModifyTrue':
                Row.Modify(true);
            'Rename':
                Row.Rename('B');
        end;
    end;
}

codeunit 50172 "R13 Tests"
{
    Subtype = Test;

    local procedure Cell(Op: Text; Stale: Boolean; HookAt: Text; How: Text)
    var
        Row: Record "R13 Row";
        Arm: Codeunit "R13 Arm";
        Worker: Codeunit "R13 Worker";
        Outcome: Text;
        Rows: Text;
        Id: Guid;
    begin
        Arm.Stop();
        Row.DeleteAll();
        Row.Init();
        Row.K := 'A';
        Row.Val := 'v0';
        Row.Insert();
        Id := Row.SystemId;
        Commit();
        Worker.Prepare(Op, Stale, HookAt, How);
        ClearLastError();
        if Worker.Run() then
            Outcome := 'ok'
        else
            Outcome := GetLastErrorCode() + ' ' + GetLastErrorText();
        Arm.Stop();
        if Row.FindSet() then
            repeat
                Rows += StrSubstNo('[%1 %2 sameid=%3]', Row.K, Row.Val, Row.SystemId = Id);
            until Row.Next() = 0;
        Error('OBS ran=%1 rows=%2 out=%3', Arm.Ran(), Rows, Outcome);
    end;

    [Test]
    procedure Modify_Cur_Trigger_assign()
    begin
        Cell('Modify', false, 'T', 'assign');
    end;

    [Test]
    procedure Modify_Cur_Sub_assign()
    begin
        Cell('Modify', false, 'S', 'assign');
    end;

    [Test]
    procedure Modify_Cur_Sub_reread()
    begin
        Cell('Modify', false, 'S', 'reread');
    end;

    [Test]
    procedure Modify_Stale_Sub_assign()
    begin
        Cell('Modify', true, 'S', 'assign');
    end;

    [Test]
    procedure Modify_Stale_Sub_reread()
    begin
        Cell('Modify', true, 'S', 'reread');
    end;

    [Test]
    procedure ModifyTrue_Cur_Trigger_assign()
    begin
        Cell('ModifyTrue', false, 'T', 'assign');
    end;

    [Test]
    procedure ModifyTrue_Cur_Trigger_reread()
    begin
        Cell('ModifyTrue', false, 'T', 'reread');
    end;

    [Test]
    procedure ModifyTrue_Cur_Sub_assign()
    begin
        Cell('ModifyTrue', false, 'S', 'assign');
    end;

    [Test]
    procedure ModifyTrue_Cur_Sub_reread()
    begin
        Cell('ModifyTrue', false, 'S', 'reread');
    end;

    [Test]
    procedure ModifyTrue_Stale_Trigger_assign()
    begin
        Cell('ModifyTrue', true, 'T', 'assign');
    end;

    [Test]
    procedure ModifyTrue_Stale_Trigger_reread()
    begin
        Cell('ModifyTrue', true, 'T', 'reread');
    end;

    [Test]
    procedure ModifyTrue_Stale_Sub_assign()
    begin
        Cell('ModifyTrue', true, 'S', 'assign');
    end;

    [Test]
    procedure ModifyTrue_Stale_Sub_reread()
    begin
        Cell('ModifyTrue', true, 'S', 'reread');
    end;

    [Test]
    procedure Rename_Cur_Trigger_assign()
    begin
        Cell('Rename', false, 'T', 'assign');
    end;

    [Test]
    procedure Rename_Cur_Trigger_reread()
    begin
        Cell('Rename', false, 'T', 'reread');
    end;

    [Test]
    procedure Rename_Cur_Sub_assign()
    begin
        Cell('Rename', false, 'S', 'assign');
    end;

    [Test]
    procedure Rename_Cur_Sub_reread()
    begin
        Cell('Rename', false, 'S', 'reread');
    end;

    [Test]
    procedure Rename_Stale_Trigger_assign()
    begin
        Cell('Rename', true, 'T', 'assign');
    end;

    [Test]
    procedure Rename_Stale_Trigger_reread()
    begin
        Cell('Rename', true, 'T', 'reread');
    end;

    [Test]
    procedure Rename_Stale_Sub_assign()
    begin
        Cell('Rename', true, 'S', 'assign');
    end;

    [Test]
    procedure Rename_Stale_Sub_reread()
    begin
        Cell('Rename', true, 'S', 'reread');
    end;
}
