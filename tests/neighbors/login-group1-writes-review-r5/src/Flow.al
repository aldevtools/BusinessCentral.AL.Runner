// A FlowFilter that code inside a ModifyAll or DeleteAll gives to filter group 1, and the FlowFields read after it. Cells FT_*
// of standalone-lg6-round-5-cells-e6f6acbc480b.json, named at each test.
// Rows 1, 2, 3, 9 with Qty 2, 4, 6, 9; the entries of row 1, 2 and 3 have Day 20, 30 and 40 and the amount of their Day.
table 50100 "LG5N Item"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Qty; Integer) { }
        field(3; Note; Integer) { }
        field(4; "Day Filter"; Integer) { FieldClass = FlowFilter; }
        field(5; Total; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("LG5N Entry".Amount where("Item No." = field("No."), Day = field("Day Filter")));
        }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 50101 "LG5N Trg Item"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Qty; Integer) { }
        field(3; Note; Integer) { }
        field(4; "Day Filter"; Integer) { FieldClass = FlowFilter; }
        field(5; Total; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("LG5N Entry".Amount where("Item No." = field("No."), Day = field("Day Filter")));
        }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnModify()
    var
        Events: Codeunit "LG5N Events";
    begin
        Events.InTrigger(Rec);
    end;
}

table 50102 "LG5N Off Item"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Qty; Integer) { }
        field(3; Note; Integer) { }
        field(4; "Day Filter"; Integer) { FieldClass = FlowFilter; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnModify()
    var
        Events: Codeunit "LG5N Events";
    begin
        Events.InOffTrigger("No.");
    end;
}

table 50103 "LG5N Entry"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Item No."; Code[20]) { }
        field(3; Day; Integer) { }
        field(4; Amount; Integer) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

codeunit 50101 "LG5N Events"
{
    SingleInstance = true;

    var
        Log: Text;
        Mode: Text;

    // EVENT: the first database event gives the FlowFilter; TRIGGER: the first OnModify does; TRIGGERREF: the same, and a
    // RecordRef of the trigger reads the FlowField; OTHERREF: as EVENT, and a second RecordRef reads the FlowField.
    procedure Arm(NewMode: Text)
    begin
        Log := '';
        Mode := NewMode;
    end;

    procedure Read() Result: Text
    begin
        Result := Log;
        Arm('');
    end;

    procedure InTrigger(var Rec: Record "LG5N Trg Item")
    var
        Setter: Record "LG5N Trg Item";
        RecRef: RecordRef;
    begin
        if not (Mode in ['TRIGGER', 'TRIGGERREF']) then
            exit;
        Setter.FilterGroup(1);
        Setter.SetRange("Day Filter", 30, 50);
        if Mode = 'TRIGGERREF' then begin
            RecRef.GetTable(Rec);
            Log += 't' + Total(RecRef) + ' ';
        end;
        Mode := '';
    end;

    procedure InOffTrigger(No: Code[20])
    var
        Setter: Record "LG5N Off Item";
    begin
        Log += 't' + No + ' ';
        Setter.FilterGroup(1);
        Setter.SetRange("Day Filter", 30, 50);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean)
    begin
        if not (TableId in [Database::"LG5N Item", Database::"LG5N Trg Item"]) then
            exit;
        OnDatabaseModify := true;
        OnDatabaseDelete := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseModify', '', false, false)]
    local procedure OnMod(RecRef: RecordRef)
    begin
        Seen(RecRef);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseDelete', '', false, false)]
    local procedure OnDel(RecRef: RecordRef)
    begin
        Seen(RecRef);
    end;

    local procedure Seen(var RecRef: RecordRef)
    var
        Setter: Record "LG5N Item";
        Other: RecordRef;
    begin
        Log += Format(RecRef.Field(1).Value) + ':';
        if Mode = 'OTHERREF' then begin
            Other.Open(Database::"LG5N Item");
            Other.Field(1).Value := RecRef.Field(1).Value;
        end;
        if Mode in ['EVENT', 'OTHERREF'] then begin
            Log += Total(RecRef) + '>';
            Setter.FilterGroup(1);
            Setter.SetRange("Day Filter", 30, 50);
        end;
        if Mode = 'OTHERREF' then
            Log += Total(Other)
        else
            Log += Total(RecRef);
        Log += ' ';
        Mode := '';
    end;

    local procedure Total(var RecRef: RecordRef): Text
    begin
        RecRef.Field(5).CalcField();
        exit(Format(RecRef.Field(5).Value));
    end;
}

codeunit 50102 "LG5N Flow Tests"
{
    Subtype = Test;

    var
        Events: Codeunit "LG5N Events";
        Armed: Boolean;

    // FT_M_EV_offfalse_false_ptrue
    [Test]
    procedure EventGives_ModifyAll_NoOtherSet()
    var
        W: Record "LG5N Item";
    begin
        Seed();
        Events.Arm('EVENT');
        W.ModifyAll(Note, 1);
        Check('1:20>0 2:30 3:40 9:0 ');
    end;

    // FT_M_EV_offfalse_true_ptrue
    [Test]
    procedure EventGives_ModifyAll_OtherSet()
    var
        S: Record "LG5N Item";
        W: Record "LG5N Item";
    begin
        Seed();
        S.FilterGroup(1);
        S.SetRange(Qty, 2, 6);
        Events.Arm('EVENT');
        W.ModifyAll(Note, 1);
        Check('1:20>0 2:30 3:40 ');
    end;

    // FT_D_EV_offfalse_false_ptrue
    [Test]
    procedure EventGives_DeleteAll_NoOtherSet()
    var
        W: Record "LG5N Item";
    begin
        Seed();
        Events.Arm('EVENT');
        W.DeleteAll();
        Check('1:20>0 2:30 3:40 9:0 ');
    end;

    // FT_D_EV_offfalse_true_ptrue
    [Test]
    procedure EventGives_DeleteAll_OtherSet()
    var
        S: Record "LG5N Item";
        W: Record "LG5N Item";
    begin
        Seed();
        S.FilterGroup(1);
        S.SetRange(Qty, 2, 6);
        Events.Arm('EVENT');
        W.DeleteAll();
        Check('1:20>0 2:30 3:40 ');
    end;

    // FT_M_TRG_offfalse_true_pfalse: the first statement on the table asks for the setup after OnModify of row 1.
    [Test]
    procedure TriggerGives_ModifyAll_OtherSet()
    var
        S: Record "LG5N Trg Item";
        W: Record "LG5N Trg Item";
    begin
        Seed();
        S.FilterGroup(1);
        S.SetRange(Qty, 2, 6);
        Events.Arm('TRIGGER');
        W.ModifyAll(Note, 1, true);
        Check('1:0 2:30 3:40 ');
    end;

    // No cell: a RecordRef of OnModify reads the FlowField before the setup is asked. Refused, as on main.
    [Test]
    procedure TriggerRefReads_ModifyAll_OtherSet()
    var
        S: Record "LG5N Trg Item";
        W: Record "LG5N Trg Item";
    begin
        Seed();
        S.FilterGroup(1);
        S.SetRange(Qty, 2, 6);
        Events.Arm('TRIGGERREF');
        W.ModifyAll(Note, 1, true);
    end;

    // No cell: a second RecordRef reads the FlowField in the event. Refused, as on main.
    [Test]
    procedure OtherRefReads_ModifyAll_OtherSet()
    var
        S: Record "LG5N Item";
        W: Record "LG5N Item";
    begin
        Seed();
        S.FilterGroup(1);
        S.SetRange(Qty, 2, 6);
        Events.Arm('OTHERREF');
        W.ModifyAll(Note, 1);
    end;

    // No cell, and main answers: the second RecordRef keeps the filters it has. The assertion is on the rows only.
    [Test]
    procedure OtherRefReads_ModifyAll_NoOtherSet()
    var
        W: Record "LG5N Item";
    begin
        Seed();
        Events.Arm('OTHERREF');
        W.ModifyAll(Note, 1);
        if StrPos(Events.Read(), ' 2:30 3:40 9:0') = 0 then
            Error('The rows after the first one');
    end;

    // FT_M_TRG_offtrue_true_ptrue without its CalcFields: the event is off, so nothing reads the FlowFilter.
    [Test]
    procedure EventOff_TriggerGives_ModifyAll_OtherSet()
    var
        S: Record "LG5N Off Item";
        W: Record "LG5N Off Item";
    begin
        S.FilterGroup(1);
        S.SetRange(Qty, 2, 6);
        Events.Arm('');
        W.ModifyAll(Note, 1, true);
        Check('t1 t2 t3 ');
    end;

    local procedure Check(Expected: Text)
    var
        Got: Text;
    begin
        Got := Events.Read();
        if Got <> Expected then
            Error('Expected %1, got %2', Expected, Got);
    end;

    local procedure Seed()
    var
        Item: Record "LG5N Item";
        Trg: Record "LG5N Trg Item";
        Seeder:Codeunit "LG5N Install";
    begin
        // The set lives as long as the session: an earlier test of this codeunit can have left one.
        if Armed then begin
            Item.FilterGroup(1);
            Item.SetRange(Qty);
            Item.SetRange("Day Filter");
            Item.FilterGroup(0);
            Trg.FilterGroup(1);
            Trg.SetRange(Qty);
            Trg.SetRange("Day Filter");
            Trg.FilterGroup(0);
        end;
        Armed := true;
        Seeder.SeedItems();
    end;
}

codeunit 50100 "LG5N Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        SeedItems();
        SeedOne('1', 2, 20);
        SeedOne('2', 4, 30);
        SeedOne('3', 6, 40);
        SeedOne('9', 9, 0);
    end;

    procedure SeedItems()
    var
        Item: Record "LG5N Item";
        No: Text;
    begin
        foreach No in '1,2,3,9'.Split(',') do begin
            Item."No." := CopyStr(No, 1, 20);
            Evaluate(Item.Qty, No);
            if Item.Qty <> 9 then
                Item.Qty *= 2;
            if Item.Insert() then;
        end;
    end;

    local procedure SeedOne(No: Code[20]; Qty: Integer; Day: Integer)
    var
        Trg: Record "LG5N Trg Item";
        Off: Record "LG5N Off Item";
        Entry: Record "LG5N Entry";
    begin
        Trg."No." := No;
        Trg.Qty := Qty;
        Trg.Insert();
        Off."No." := No;
        Off.Qty := Qty;
        Off.Insert();
        if Day = 0 then
            exit;
        Entry."Entry No." := Day;
        Entry."Item No." := No;
        Entry.Day := Day;
        Entry.Amount := Day;
        Entry.Insert();
    end;
}
