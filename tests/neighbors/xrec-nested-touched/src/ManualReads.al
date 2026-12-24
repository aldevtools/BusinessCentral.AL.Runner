// Tables without an extension: the insert or delete runs as the plain call. A table procedure that a subscriber calls on
// Rec reads xRec as the fields at the call, as BC does (corpus PR 2483 matrix, manually bound subscribers).
table 50144 "XMR Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; K; Code[20]) { }
        field(2; Val; Text[30]) { }
    }
    keys { key(PK; K) { Clustered = true; } }

    trigger OnInsert()
    begin
        OnInsertCheck(Rec, xRec);
    end;

    trigger OnDelete()
    begin
        OnDeleteCheck(Rec, xRec);
    end;

    procedure ReadX()
    var
        Log: Codeunit "XMR Log";
    begin
        Log.Read(Rec, xRec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnInsertCheck(var Row: Record "XMR Row"; xRow: Record "XMR Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnDeleteCheck(var Row: Record "XMR Row"; xRow: Record "XMR Row")
    begin
    end;
}

codeunit 50145 "XMR Log"
{
    SingleInstance = true;

    var
        Line: Text;
        Point: Integer;
        Writes: Boolean;

    procedure Arm(NewPoint: Integer; NewWrites: Boolean)
    begin
        Point := NewPoint;
        Writes := NewWrites;
        Line := '';
    end;

    procedure Here(Place: Integer): Boolean
    begin
        exit(Place = Point);
    end;

    procedure Written(): Boolean
    begin
        exit(Writes);
    end;

    procedure Read(R: Record "XMR Row"; X: Record "XMR Row")
    begin
        Line += StrSubstNo('X=%1/%2 R=%3/%4;', X.K, X.Val, R.K, R.Val);
    end;

    procedure Dump(): Text
    begin
        exit(Line);
    end;
}

codeunit 50146 "XMR Manual Subs"
{
    EventSubscriberInstance = Manual;

    var
        Log: Codeunit "XMR Log";

    [EventSubscriber(ObjectType::Table, Database::"XMR Row", 'OnBeforeInsertEvent', '', false, false)]
    local procedure OnBeforeInsertEvent(var Rec: Record "XMR Row"; RunTrigger: Boolean)
    begin
        if not Log.Here(1) then
            exit;
        if Log.Written() then
            Rec.Val := 'mod';
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"XMR Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsertEvent(var Rec: Record "XMR Row"; RunTrigger: Boolean)
    begin
        if not Log.Here(3) then
            exit;
        if Log.Written() then
            Rec.Val := 'mod';
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"XMR Row", 'OnInsertCheck', '', false, false)]
    local procedure OnInsertCheck(var Row: Record "XMR Row"; xRow: Record "XMR Row")
    begin
        if not Log.Here(2) then
            exit;
        if Log.Written() then
            Row.Val := 'mod';
        Row.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"XMR Row", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure OnBeforeDeleteEvent(var Rec: Record "XMR Row"; RunTrigger: Boolean)
    begin
        if not Log.Here(1) then
            exit;
        if Log.Written() then
            Rec.Val := 'mod';
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"XMR Row", 'OnAfterDeleteEvent', '', false, false)]
    local procedure OnAfterDeleteEvent(var Rec: Record "XMR Row"; RunTrigger: Boolean)
    begin
        if not Log.Here(3) then
            exit;
        if Log.Written() then
            Rec.Val := 'mod';
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"XMR Row", 'OnDeleteCheck', '', false, false)]
    local procedure OnDeleteCheck(var Row: Record "XMR Row"; xRow: Record "XMR Row")
    begin
        if not Log.Here(2) then
            exit;
        if Log.Written() then
            Row.Val := 'mod';
        Row.ReadX();
    end;
}

codeunit 50147 "XMR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "XMR Log";

    local procedure RunInsert(Point: Integer; Writes: Boolean; RunTrigger: Boolean; Expected: Text)
    var
        Row: Record "XMR Row";
        Subs: Codeunit "XMR Manual Subs";
    begin
        Log.Arm(0, false);
        Row.DeleteAll();
        Row.K := 'OUT';
        Row.Val := 'out';
        Row.Insert();
        Row.Get('OUT');
        Row.K := 'NEW';
        Row.Val := 'buf';
        BindSubscription(Subs);
        Log.Arm(Point, Writes);
        Row.Insert(RunTrigger);
        if Log.Dump() <> Expected then
            Error(Log.Dump());
    end;

    local procedure RunDelete(Point: Integer; Writes: Boolean; RunTrigger: Boolean; Expected: Text)
    var
        Row: Record "XMR Row";
        Subs: Codeunit "XMR Manual Subs";
    begin
        Log.Arm(0, false);
        Row.DeleteAll();
        Row.K := 'NEW';
        Row.Val := 'stored';
        Row.Insert();
        Row.Get('NEW');
        Row.Val := 'buf';
        BindSubscription(Subs);
        Log.Arm(Point, Writes);
        Row.Delete(RunTrigger);
        if Log.Dump() <> Expected then
            Error(Log.Dump());
    end;

    [Test]
    procedure InsertTrue_ManualBefore_Written()
    begin
        RunInsert(1, true, true, 'X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure InsertTrue_ManualBefore_Unwritten()
    begin
        RunInsert(1, false, true, 'X=NEW/buf R=NEW/buf;');
    end;

    [Test]
    procedure InsertFalse_ManualBefore_Written()
    begin
        RunInsert(1, true, false, 'X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure InsertFalse_ManualBefore_Unwritten()
    begin
        RunInsert(1, false, false, 'X=NEW/buf R=NEW/buf;');
    end;

    [Test]
    procedure InsertTrue_ManualIntegration_Written()
    begin
        RunInsert(2, true, true, 'X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure InsertTrue_ManualIntegration_Unwritten()
    begin
        RunInsert(2, false, true, 'X=NEW/buf R=NEW/buf;');
    end;

    [Test]
    procedure InsertTrue_ManualAfter_Written()
    begin
        RunInsert(3, true, true, 'X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure InsertTrue_ManualAfter_Unwritten()
    begin
        RunInsert(3, false, true, 'X=NEW/buf R=NEW/buf;');
    end;

    [Test]
    procedure InsertFalse_ManualAfter_Written()
    begin
        RunInsert(3, true, false, 'X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure InsertFalse_ManualAfter_Unwritten()
    begin
        RunInsert(3, false, false, 'X=NEW/buf R=NEW/buf;');
    end;

    [Test]
    procedure DeleteTrue_ManualBefore_Written()
    begin
        RunDelete(1, true, true, 'X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure DeleteTrue_ManualBefore_Unwritten()
    begin
        RunDelete(1, false, true, 'X=NEW/buf R=NEW/buf;');
    end;

    [Test]
    procedure DeleteFalse_ManualBefore_Written()
    begin
        RunDelete(1, true, false, 'X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure DeleteFalse_ManualBefore_Unwritten()
    begin
        RunDelete(1, false, false, 'X=NEW/buf R=NEW/buf;');
    end;

    [Test]
    procedure DeleteTrue_ManualIntegration_Written()
    begin
        RunDelete(2, true, true, 'X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure DeleteTrue_ManualIntegration_Unwritten()
    begin
        RunDelete(2, false, true, 'X=NEW/buf R=NEW/buf;');
    end;

    [Test]
    procedure DeleteTrue_ManualAfter_Written()
    begin
        RunDelete(3, true, true, 'X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure DeleteTrue_ManualAfter_Unwritten()
    begin
        RunDelete(3, false, true, 'X=NEW/buf R=NEW/buf;');
    end;

    [Test]
    procedure DeleteFalse_ManualAfter_Written()
    begin
        RunDelete(3, true, false, 'X=NEW/buf R=NEW/mod;');
    end;

    [Test]
    procedure DeleteFalse_ManualAfter_Unwritten()
    begin
        RunDelete(3, false, false, 'X=NEW/buf R=NEW/buf;');
    end;

    // Delete of a buffer moved to another row: BC raises "cannot be saved" after the trigger, the runner does not yet,
    // so the integration subscriber's table procedure keeps main's answer.
    [Test]
    procedure Keep_DeleteTrue_MovedKey_IntegrSub()
    var
        Row: Record "XMR Row";
        Subs: Codeunit "XMR Manual Subs";
    begin
        Log.Arm(0, false);
        Row.DeleteAll();
        Row.K := 'OUT';
        Row.Insert();
        Row.K := 'NEW';
        Row.Insert();
        Row.Get('OUT');
        Row.K := 'NEW';
        BindSubscription(Subs);
        Log.Arm(2, false);
        Row.Delete(true);
    end;
}
