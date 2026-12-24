// Neighbor rows of rounds 1 and 2 of PR 11114: a table procedure on Rec called from the subscriber of an integration event
// that a trigger raised with Rec is served only under an Insert of a normal record with a static subscriber that calls it
// itself, the other shapes keep main's answer. A Modify before the row is written raises the SystemId error wherever it
// stands (xrec-copy-at-call, corpus PR 2555 SidMatrix_*). Mode: 1 = the static subscriber calls ReadX, 2 = it calls its
// own procedure that calls ReadX, 3 = the manually bound subscriber calls ReadX, 4 = the table's OnInsert calls a table
// procedure that modifies.
table 50130 "XNK Row"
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
        Log: Codeunit "XNK Log";
    begin
        OnTrg(Rec);
        if Log.Mode() = 4 then
            ModifyHere();
    end;

    trigger OnModify()
    begin
        OnTrg(Rec);
    end;

    trigger OnDelete()
    begin
        OnTrg(Rec);
    end;

    trigger OnRename()
    begin
        OnTrg(Rec);
    end;

    procedure ReadX(Tag: Text)
    var
        Log: Codeunit "XNK Log";
    begin
        Log.Note(StrSubstNo('%1 X=%2/%3 R=%4/%5', Tag, xRec.K, xRec.Val, Rec.K, Rec.Val));
    end;

    procedure ModifyHere()
    var
        Log: Codeunit "XNK Log";
    begin
        Rec.Modify();
        Log.Note('modified');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnTrg(var Row: Record "XNK Row")
    begin
    end;
}

codeunit 50131 "XNK Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        AMode: Integer;

    procedure Arm(NewMode: Integer)
    begin
        Lines := '';
        AMode := NewMode;
    end;

    procedure Mode(): Integer
    begin
        exit(AMode);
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

codeunit 50132 "XNK Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"XNK Row", 'OnTrg', '', false, false)]
    local procedure OnTrg(var Row: Record "XNK Row")
    var
        Log: Codeunit "XNK Log";
    begin
        case Log.Mode() of
            1:
                Row.ReadX('I');
            2:
                Helper(Row);
        end;
    end;

    local procedure Helper(var Row: Record "XNK Row")
    begin
        Row.ReadX('H');
    end;
}

codeunit 50133 "XNK Manual Subs"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"XNK Row", 'OnTrg', '', false, false)]
    local procedure OnTrg(var Row: Record "XNK Row")
    var
        Log: Codeunit "XNK Log";
    begin
        if Log.Mode() = 3 then
            Row.ReadX('M');
    end;
}

codeunit 50134 "XNK Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "XNK Log";

    local procedure Stored(var Row: Record "XNK Row")
    begin
        Log.Arm(0);
        Row.DeleteAll();
        Row.K := 'A';
        Row.Val := 'stored';
        Row.Insert();
        Row.Val := 'buf';
    end;

    local procedure Fresh(var Row: Record "XNK Row")
    begin
        Log.Arm(0);
        Row.DeleteAll();
        Row.K := 'FIRST';
        Row.Val := 'first';
        Row.Insert();
        Row.Init();
        Row.K := 'NEW';
        Row.Val := 'buf';
    end;

    [Test]
    procedure Keep_TableProc_Modify()
    var
        Row: Record "XNK Row";
    begin
        Fresh(Row);
        Log.Arm(4);
        Row.Insert(true);
        Error('OBS %1', Log.Dump());
    end;

    [Test]
    procedure IntegrSub_Delete_Proc()
    var
        Row: Record "XNK Row";
    begin
        Stored(Row);
        Log.Arm(1);
        Row.Delete(true);
        Error('OBS %1', Log.Dump());
    end;

    [Test]
    procedure Keep_IntegrSub_Modify_Proc()
    var
        Row: Record "XNK Row";
    begin
        Stored(Row);
        Log.Arm(1);
        Row.Modify(true);
        Error('OBS %1', Log.Dump());
    end;

    [Test]
    procedure Keep_IntegrSub_Rename_Proc()
    var
        Row: Record "XNK Row";
    begin
        Stored(Row);
        Log.Arm(1);
        Row.Rename('B');
        Error('OBS %1', Log.Dump());
    end;

    [Test]
    procedure Keep_IntegrSub_Temporary_Proc()
    var
        Row: Record "XNK Row" temporary;
    begin
        Log.Arm(0);
        Row.K := 'NEW';
        Row.Val := 'buf';
        Log.Arm(1);
        Row.Insert(true);
        Error('OBS %1', Log.Dump());
    end;

    [Test]
    procedure IntegrSub_ManualBinding_Proc()
    var
        Row: Record "XNK Row";
        Manual: Codeunit "XNK Manual Subs";
    begin
        Fresh(Row);
        BindSubscription(Manual);
        Log.Arm(3);
        Row.Insert(true);
        Error('OBS %1', Log.Dump());
    end;

    [Test]
    procedure Keep_IntegrSub_CalledProc_Proc()
    var
        Row: Record "XNK Row";
    begin
        Fresh(Row);
        Log.Arm(2);
        Row.Insert(true);
        Error('OBS %1', Log.Dump());
    end;
}
