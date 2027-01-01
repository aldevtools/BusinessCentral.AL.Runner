// Writes of a table whose global database events are on, over the filter group 1 set of a login subscriber.
// The measured shapes are corpus-pr2953 codeunit "LT G1M Event Set Tests"; the other rows keep what main does or stay refused.
table 50110 "LGW Item"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Qty; Integer) { }
        field(3; Note; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

// Written first by the test that reads the ask order.
table 50111 "LGW Ask"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Qty; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

// GetGlobalTableTriggerMask answers 15: a normal table gets the global rename trigger and no other.
table 50112 "LGW Mask Rename"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Qty; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

// GetGlobalTableTriggerMask answers 4 and OnDatabaseDelete is the one database event on.
table 50113 "LGW Mask Delete"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Qty; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

// No global trigger at all.
table 50114 "LGW Off"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Qty; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

// All database events on, and no filter group 1 set.
table 50115 "LGW No Set"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Qty; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

// What install code logged, and the assertion.
table 50116 "LGW Log"
{
    fields
    {
        field(1; Entry; Text[30]) { }
        field(2; Detail; Text[250]) { }
    }
    keys { key(PK; Entry) { Clustered = true; } }
}

codeunit 50115 "LGW Helper"
{
    procedure Log(Entry: Text; Detail: Text)
    var
        R: Record "LGW Log";
    begin
        R.Entry := Entry;
        R.Detail := Detail;
        R.Insert();
    end;

    procedure Entry(Name: Text): Text
    var
        R: Record "LGW Log";
    begin
        if R.Get(Name) then
            exit(R.Detail);
        exit('(no entry)');
    end;

    procedure Same(Want: Text; Got: Text)
    begin
        if Want <> Got then
            Error('expected %1, got %2', Want, Got);
    end;
}

codeunit 50110 "LGW Events"
{
    SingleInstance = true;

    var
        T: Text;

    procedure Add(S: Text)
    begin
        T += S + '|';
    end;

    procedure Take(): Text
    var
        R: Text;
    begin
        R := T;
        T := '';
        exit(R);
    end;
}

codeunit 50111 "LGW Subscribers"
{
    var
        L: Codeunit "LGW Events";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure OnAfterLogin()
    var
        Item: Record "LGW Item";
        Ask: Record "LGW Ask";
        Ren: Record "LGW Mask Rename";
        Off: Record "LGW Off";
    begin
        Item.FilterGroup(1);
        Item.SetFilter(Qty, '>=3');
        Ask.FilterGroup(1);
        Ask.SetFilter(Qty, '>=3');
        Ren.FilterGroup(1);
        Ren.SetFilter(Qty, '>=3');
        Off.FilterGroup(1);
        Off.SetFilter(Qty, '>=3');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetGlobalTableTriggerMask', '', false, false)]
    local procedure Mask(TableId: Integer; var TableTriggerMask: Integer)
    begin
        if TableId = Database::"LGW Mask Rename" then
            TableTriggerMask := 15;
        if TableId = Database::"LGW Mask Delete" then
            TableTriggerMask := 4;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        case TableId of
            Database::"LGW Item", Database::"LGW Ask", Database::"LGW No Set", Database::"LGW Mask Rename":
                begin
                    if TableId = Database::"LGW Ask" then
                        L.Add('ask');
                    OnDatabaseInsert := true;
                    OnDatabaseModify := true;
                    OnDatabaseDelete := true;
                    OnDatabaseRename := true;
                end;
            Database::"LGW Mask Delete":
                OnDatabaseDelete := true;
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure OnIns(RecRef: RecordRef)
    begin
        See('ins', RecRef);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseModify', '', false, false)]
    local procedure OnMod(RecRef: RecordRef)
    begin
        See('mod', RecRef);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseDelete', '', false, false)]
    local procedure OnDel(RecRef: RecordRef)
    var
        Other: Record "LGW Ask";
    begin
        See('del', RecRef);
        // A delete of another row of the same table, through a variable with no filter, inside a DeleteAll.
        if RecRef.Number = Database::"LGW Ask" then
            if Format(RecRef.Field(1).Value) = 'E3' then
                if Other.Get('Z9') then
                    Other.Delete();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseRename', '', false, false)]
    local procedure OnRen(RecRef: RecordRef; xRecRef: RecordRef)
    begin
        See('ren', RecRef);
        See('xren', xRecRef);
    end;

    local procedure See(Kind: Text; var RecRef: RecordRef)
    var
        G: Integer;
        F0: Text;
        F1: Text;
    begin
        if not (RecRef.Number in [Database::"LGW Item", Database::"LGW Ask", Database::"LGW No Set"]) then
            exit;
        G := RecRef.FilterGroup();
        F0 := RecRef.GetFilters();
        RecRef.FilterGroup(1);
        F1 := RecRef.GetFilters();
        RecRef.FilterGroup(G);
        L.Add(StrSubstNo('%1 %2 [%3][%4] %5', Kind, RecRef.Field(1).Value, F0, F1, RecRef.Count()));
    end;
}

codeunit 50112 "LGW Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Item: Record "LGW Item";
        L: Codeunit "LGW Events";
        Helper: Codeunit "LGW Helper";
    begin
        L.Take();
        Item."No." := 'IN1';
        Item.Qty := 1;
        Item.Insert();
        Item.Note := 7;
        Item.Modify();
        Helper.Log('IN Writes', L.Take());
    end;
}

codeunit 50113 "LGW Writer"
{
    procedure Insert(var Item: Record "LGW Item")
    begin
        Item.Insert();
    end;
}

codeunit 50114 "LGW Tests"
{
    Subtype = Test;

    var
        Helper: Codeunit "LGW Helper";
        L: Codeunit "LGW Events";

    // Rows P1..P4 with Qty 1..4; the inserts run through the events.
    local procedure Seed(Prefix: Text)
    var
        R: Record "LGW Item";
        I: Integer;
    begin
        for I := 1 to 4 do begin
            R."No." := Prefix + Format(I);
            R.Qty := I;
            R.Insert();
        end;
        L.Take();
    end;

    // The rows of a prefix, outside the set too: a count by key, which no filter narrows.
    local procedure Rows(Prefix: Text): Text
    var
        R: Record "LGW Item";
        T: Text;
        I: Integer;
    begin
        for I := 1 to 9 do
            if R.Get(Prefix + Format(I)) then
                T += R."No." + ':' + Format(R.Qty) + ':' + Format(R.Note) + ' ';
        exit(T);
    end;

    [Test]
    procedure AskOrder_SetupAskedBeforeTheEvent()
    var
        R: Record "LGW Ask";
    begin
        L.Take();
        R."No." := 'A1';
        R.Qty := 1;
        R.Insert();
        Helper.Same('ask|ins A1 [][Qty: >=3] 0|', L.Take());
    end;

    [Test]
    procedure InstallCode_WritesWithTheEventsOn()
    begin
        Helper.Same('ins IN1 [][Qty: >=3] 0|mod IN1 [][Qty: >=3] 0|', Helper.Entry('IN Writes'));
    end;

    [Test]
    procedure Record_InsertModifyRenameDelete()
    var
        R: Record "LGW Item";
    begin
        L.Take();
        R.SetFilter("No.", 'B*');
        R."No." := 'B1';
        R.Qty := 1;
        R.Insert();
        R.Note := 5;
        R.Modify();
        R.Rename('B2');
        R.Delete();
        Helper.Same('ins B1 [No.: B*][Qty: >=3] 0|mod B1 [No.: B*][Qty: >=3] 0|ren B2 [No.: B*][Qty: >=3] 0|xren B1 [No.: B*][Qty: >=3] 0|del B2 [No.: B*][Qty: >=3] 0|', L.Take());
    end;

    [Test]
    procedure Record_WriterHoldsTheSetItself()
    var
        R: Record "LGW Item";
    begin
        L.Take();
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
        R.SetFilter("No.", 'S*');
        R."No." := 'S1';
        R.Qty := 1;
        R.Insert();
        Helper.Same('ins S1 [No.: S*][Qty: >=3] 0|', L.Take());
    end;

    [Test]
    procedure CalledCodeunit_Insert()
    var
        R: Record "LGW Item";
        W: Codeunit "LGW Writer";
    begin
        L.Take();
        R.SetFilter("No.", 'W*');
        R."No." := 'W5';
        R.Qty := 5;
        W.Insert(R);
        Helper.Same('ins W5 [No.: W*][Qty: >=3] 0|', L.Take());
    end;

    [Test]
    procedure Record_ModifyAll_OwnFilter()
    var
        R: Record "LGW Item";
    begin
        Seed('M');
        R.SetFilter("No.", 'M*');
        R.ModifyAll(Note, 9);
        Helper.Same('mod M3 [No.: M*][Qty: >=3] 2|mod M4 [No.: M*][Qty: >=3] 2|M1:1:0 M2:2:0 M3:3:9 M4:4:9 ', L.Take() + Rows('M'));
    end;

    [Test]
    procedure Record_DeleteAll_OwnFilter()
    var
        R: Record "LGW Item";
    begin
        Seed('D');
        R.SetFilter("No.", 'D*');
        R.DeleteAll();
        Helper.Same('del D3 [No.: D*][Qty: >=3] 2|del D4 [No.: D*][Qty: >=3] 1|D1:1:0 D2:2:0 ', L.Take() + Rows('D'));
    end;

    [Test]
    procedure RecordRef_InsertModifyDelete()
    var
        Ref: RecordRef;
    begin
        L.Take();
        Ref.Open(Database::"LGW Item");
        Ref.Field(1).SetFilter('R*');
        Ref.Field(1).Value := 'R1';
        Ref.Field(2).Value := 1;
        Ref.Insert();
        Ref.Field(3).Value := 4;
        Ref.Modify();
        Ref.Delete();
        Helper.Same('ins R1 [No.: R*][Qty: >=3] 0|mod R1 [No.: R*][Qty: >=3] 0|del R1 [No.: R*][Qty: >=3] 0|', L.Take());
    end;

    // No cell calls a RecordRef write with an argument over another variable's set: main's answer.
    [Test]
    procedure RecordRef_InsertWithArgument()
    var
        Ref: RecordRef;
    begin
        L.Take();
        Ref.Open(Database::"LGW Item");
        Ref.Field(1).Value := 'V1';
        Ref.Field(2).Value := 1;
        Ref.Insert(true);
        Helper.Same('ins V1 [][Qty: >=3] 0|', L.Take());
    end;

    [Test]
    procedure RecordRef_Insert_EventsOff()
    var
        Ref: RecordRef;
        R: Record "LGW Off";
    begin
        Ref.Open(Database::"LGW Off");
        Ref.Field(1).Value := 'O1';
        Ref.Field(2).Value := 1;
        Ref.Insert();
        Helper.Same(Format(true), Format(R.Get('O1')));
    end;

    [Test]
    procedure TemporaryRecord_Insert_EventsOn()
    var
        T: Record "LGW Item" temporary;
    begin
        L.Take();
        T."No." := 'T1';
        T.Qty := 1;
        T.Insert();
        Helper.Same('', L.Take());
    end;

    [Test]
    procedure MaskRename_Insert()
    var
        R: Record "LGW Mask Rename";
    begin
        R."No." := 'N5';
        R.Qty := 5;
        R.Insert();
        Helper.Same(Format(true), Format(R.Get('N5')));
    end;

    [Test]
    procedure MaskRename_Rename()
    var
        R: Record "LGW Mask Rename";
    begin
        R."No." := 'N1';
        R.Qty := 5;
        R.Insert();
        R.Rename('N2');
        Helper.Same(Format(true), Format(R.Get('N2')));
    end;

    // The row goes in by the one insert a table with the delete mask runs, before another variable sets the filter.
    local procedure SeedMaskDelete(No: Code[20])
    var
        Ref: RecordRef;
        S: Record "LGW Mask Delete";
    begin
        Ref.Open(Database::"LGW Mask Delete");
        Ref.Field(1).Value := No;
        Ref.Field(2).Value := 5;
        Ref.Insert(false);
        S.FilterGroup(1);
        S.SetFilter(Qty, '>=3');
    end;

    [Test]
    procedure MaskDelete_Delete()
    var
        R: Record "LGW Mask Delete";
    begin
        SeedMaskDelete('K1');
        R."No." := 'K1';
        R.Delete();
        Helper.Same(Format(false), Format(R.Get('K1')));
    end;

    // The inner delete's RecordRef has the set and no filter of the outer statement.
    [Test]
    procedure DeleteAll_SubscriberDeletesAnotherRow()
    var
        R: Record "LGW Ask";
    begin
        R."No." := 'E3';
        R.Qty := 3;
        R.Insert();
        R."No." := 'Z9';
        R.Qty := 9;
        R.Insert();
        L.Take();
        R.SetFilter("No.", 'E*');
        R.DeleteAll();
        Helper.Same('del E3 [No.: E*][Qty: >=3] 1|del Z9 [][Qty: >=3] 2|', L.Take());
    end;

    // Without a set the event's RecordRef of a DeleteAll row shows the statement's own filters
    // (corpus-pr2953 "LT G1M Event Set Tests"/Count_DeleteAll, cell ABC_DeleteAll_Rec_none_f0_nothing; issue 12201).
    [Test]
    procedure NoSet_DeleteAll_OwnFilter()
    var
        R: Record "LGW No Set";
    begin
        R."No." := 'X1';
        R.Qty := 1;
        R.Insert();
        L.Take();
        R.SetFilter("No.", 'X*');
        R.DeleteAll();
        Helper.Same('del X1 [No.: X*][] 1|', L.Take());
    end;
}
