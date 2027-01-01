// Rows next to the login-subscriber shapes of ../login-group1-writes: what a database event of "Global Triggers" sees, and
// which rows a DeleteAll or ModifyAll goes on with, when a subscriber works on the filter group 1 set. The expected texts
// are those of corpus-pr2953 codeunit "LT G1M Event Set Tests" (cells measured on BC 27.5, 28.5 and 29.0) without the key
// part of each line. A separate app, because the subscribers of the other folder call RecordRef.Number in every event.
table 50100 "LGR Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Qty; Integer) { }
        field(3; Note; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

// Written first by a RecordRef.
table 50101 "LGR First"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Qty; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 50100 "LGR Log"
{
    SingleInstance = true;

    var
        Text: Text;
        Act: Text;
        Holder: Record "LGR Row";

    procedure Hold()
    begin
        Holder.FilterGroup(1);
        Holder.SetFilter(Qty, '2..6');
        Holder.FilterGroup(0);
    end;

    procedure AddGroup2()
    begin
        Holder.FilterGroup(2);
        Holder.SetRange(Note, 0);
        Holder.FilterGroup(0);
    end;

    procedure DeleteHeld(No: Code[20])
    begin
        Holder.Get(No);
        Holder.Delete();
    end;

    procedure RenameHeld(No: Code[20]; NewNo: Code[20])
    begin
        Holder.Get(No);
        Holder.Rename(NewNo);
    end;

    procedure Add(Line: Text)
    begin
        Text += Line + '|';
    end;

    procedure Take() Result: Text
    begin
        Result := Text;
        Text := '';
    end;

    procedure Arm(NewAct: Text)
    begin
        Act := NewAct;
    end;

    procedure First() Result: Text
    begin
        Result := Act;
        Act := '';
    end;
}

codeunit 50101 "LGR Subscribers"
{
    var
        Log: Codeunit "LGR Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"LGR First" then
            OnDatabaseInsert := true;
        if TableId <> Database::"LGR Row" then
            exit;
        OnDatabaseModify := true;
        OnDatabaseDelete := true;
        OnDatabaseRename := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseRename', '', false, false)]
    local procedure OnRen(RecRef: RecordRef; xRecRef: RecordRef)
    begin
        See('r', RecRef);
        Act(RecRef);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseModify', '', false, false)]
    local procedure OnMod(RecRef: RecordRef)
    begin
        See('m', RecRef);
        Act(RecRef);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseDelete', '', false, false)]
    local procedure OnDel(RecRef: RecordRef)
    begin
        See('d', RecRef);
        Act(RecRef);
    end;

    local procedure See(Ev: Text; var RecRef: RecordRef)
    var
        G: Integer;
        Line: Text;
    begin
        Line := Ev + Format(RecRef.Field(1).Value);
        for G := 0 to 2 do begin
            RecRef.FilterGroup(G);
            if RecRef.GetFilters() <> '' then
                Line += ' ' + Format(G) + '[' + RecRef.GetFilters() + ']';
        end;
        RecRef.FilterGroup(0);
        Log.Add(Line + ' n' + Format(RecRef.Count()));
    end;

    local procedure Act(var RecRef: RecordRef)
    var
        O: Record "LGR Row";
        N: Record "LGR Row";
    begin
        case Log.First() of
            'replace':
                begin
                    O.FilterGroup(1);
                    O.SetRange(Qty, 4, 9);
                    See('post ', RecRef);
                end;
            'takeback':
                begin
                    O.FilterGroup(1);
                    O.SetRange(Qty);
                    See('post ', RecRef);
                end;
            'group2':
                begin
                    Log.AddGroup2();
                    See('post ', RecRef);
                end;
            'nest':
                begin
                    N.Get('9');
                    N.Delete();
                    See('post ', RecRef);
                end;
        end;
    end;
}

codeunit 50102 "LGR Rows"
{
    var
        Log: Codeunit "LGR Log";

    // Rows 1..6 and 9, Qty = the number. A test codeunit keeps the set from one test to the next: each case starts without one.
    procedure Seed()
    var
        R: Record "LGR Row";
        I: Integer;
    begin
        R.FilterGroup(1);
        R.SetRange(Qty);
        R.FilterGroup(0);
        R.DeleteAll();
        Log.Take();
        Log.Arm('');
        for I := 1 to 6 do
            Add(I);
        Add(9);
    end;

    local procedure Add(I: Integer)
    var
        R: Record "LGR Row";
    begin
        R."No." := Format(I);
        R.Qty := I;
        R.Insert();
    end;

    // The log, then every row left, outside any set.
    procedure Result() X: Text
    var
        R: Record "LGR Row";
    begin
        X := Log.Take() + ' rows=';
        R.FilterGroup(1);
        R.SetRange(Qty);
        R.FilterGroup(0);
        if R.FindSet() then
            repeat
                X += R."No." + ':' + Format(R.Note) + ' ';
            until R.Next() = 0;
    end;

    procedure Same(Want: Text; Got: Text)
    begin
        if Want <> Got then
            Error('expected %1, got %2', Want, Got);
    end;
}

codeunit 50110 "LGR Set Replaced Tests"
{
    Subtype = Test;

    var
        Rows: Codeunit "LGR Rows";
        Log: Codeunit "LGR Log";

    [Test]
    procedure SetReplaced_DeleteAll()
    var
        S: Record "LGR Row";
        W: Record "LGR Row";
    begin
        Rows.Seed();
        S.FilterGroup(1);
        S.SetFilter(Qty, '2..6');
        Log.Arm('replace');
        W.DeleteAll();
        Rows.Same('d2 1[Qty: 2..6] n5|post 2 1[Qty: 4..9] n4|d4 1[Qty: 4..9] n4|d5 1[Qty: 4..9] n3|d6 1[Qty: 4..9] n2|d9 1[Qty: 4..9] n1| rows=1:0 3:0 ', Rows.Result());
    end;

    [Test]
    procedure SetReplaced_ModifyAll()
    var
        S: Record "LGR Row";
        W: Record "LGR Row";
    begin
        Rows.Seed();
        S.FilterGroup(1);
        S.SetFilter(Qty, '2..6');
        Log.Arm('replace');
        W.ModifyAll(Note, 5);
        Rows.Same('m2 1[Qty: 2..6] n5|post 2 1[Qty: 4..9] n4|m4 1[Qty: 4..9] n4|m5 1[Qty: 4..9] n4|m6 1[Qty: 4..9] n4|m9 1[Qty: 4..9] n4| rows=1:0 2:5 3:0 4:5 5:5 6:5 9:5 ', Rows.Result());
    end;
}

codeunit 50111 "LGR Set Taken Back Tests"
{
    Subtype = Test;

    var
        Rows: Codeunit "LGR Rows";
        Log: Codeunit "LGR Log";

    [Test]
    procedure SetTakenBack_DeleteAll()
    var
        S: Record "LGR Row";
        W: Record "LGR Row";
    begin
        Rows.Seed();
        S.FilterGroup(1);
        S.SetFilter(Qty, '2..6');
        Log.Arm('takeback');
        W.DeleteAll();
        Rows.Same('d2 1[Qty: 2..6] n5|post 2 n7|d3 n6|d4 n5|d5 n4|d6 n3|d9 n2| rows=1:0 ', Rows.Result());
    end;
}

codeunit 50112 "LGR Nested Delete Tests"
{
    Subtype = Test;

    var
        Rows: Codeunit "LGR Rows";
        Log: Codeunit "LGR Log";

    [Test]
    procedure NestedDelete_DeleteAll()
    var
        W: Record "LGR Row";
    begin
        Rows.Seed();
        W.SetFilter(Qty, '<=5');
        Log.Arm('nest');
        W.DeleteAll();
        Rows.Same('d1 0[Qty: <=5] n5|d9 n7|post 1 0[Qty: <=5] n5|d2 0[Qty: <=5] n4|d3 0[Qty: <=5] n3|d4 0[Qty: <=5] n2|d5 0[Qty: <=5] n1| rows=6:0 ', Rows.Result());
    end;

    [Test]
    procedure NestedDelete_ModifyAll_PassesOverRow()
    var
        W: Record "LGR Row";
    begin
        Rows.Seed();
        Log.Arm('nest');
        W.ModifyAll(Note, 5);
        Rows.Same('m1 n7|d9 n7|post 1 n6|m2 n6|m3 n6|m4 n6|m5 n6|m6 n6| rows=1:5 2:5 3:5 4:5 5:5 6:5 ', Rows.Result());
    end;
}

codeunit 50113 "LGR Holder Delete Tests"
{
    Subtype = Test;

    var
        Rows: Codeunit "LGR Rows";
        Log: Codeunit "LGR Log";

    [Test]
    procedure HolderGroup2_Delete()
    begin
        Rows.Seed();
        Log.Hold();
        Log.Arm('group2');
        Log.DeleteHeld('2');
        Log.DeleteHeld('3');
        Rows.Same('d2 1[Qty: 2..6] n5|post 2 1[Qty: 2..6] 2[Note: 0] n5|d3 1[Qty: 2..6] 2[Note: 0] n4|', Log.Take());
    end;
}

codeunit 50114 "LGR Holder Rename Tests"
{
    Subtype = Test;

    var
        Rows: Codeunit "LGR Rows";
        Log: Codeunit "LGR Log";

    [Test]
    procedure HolderGroup2_Rename()
    begin
        Rows.Seed();
        Log.Hold();
        Log.Arm('group2');
        Log.RenameHeld('2', '12');
        Log.RenameHeld('3', '13');
        Rows.Same('r12 1[Qty: 2..6] n5|post 12 1[Qty: 2..6] 2[Note: 0] n5|r13 1[Qty: 2..6] n5|', Log.Take());
    end;
}

codeunit 50115 "LGR Renamed Mark Tests"
{
    Subtype = Test;

    var
        Rows: Codeunit "LGR Rows";
        Log: Codeunit "LGR Log";

    [Test]
    procedure RenamedMarkedRow()
    var
        W: Record "LGR Row";
        I: Integer;
    begin
        Rows.Seed();
        for I := 2 to 5 do begin
            W.Get(Format(I));
            W.Mark(true);
        end;
        W.MarkedOnly(true);
        W.Get('2');
        W.Rename('12');
        W.Get('3');
        W.Rename('13');
        Rows.Same('r12 0[Marked: Yes] 1[Marked: Yes] 2[Marked: Yes] n4|r13 0[Marked: Yes] 1[Marked: Yes] 2[Marked: Yes] n4|', Log.Take());
    end;

    [Test]
    procedure RenamedRow_MarkRead()
    var
        W: Record "LGR Row";
    begin
        Rows.Seed();
        W.Get('2');
        W.Mark(true);
        W.Rename('12');
        Rows.Same(Format(true), Format(W.Mark()));
    end;
}

// DeleteAll by the variable that holds the set, without an own filter, with one, and with one in a further group
// (cells ABC_DeleteAll_Rec_holder_{plain,f0,f02}_nothing).
codeunit 50117 "LGR Holder DeleteAll Tests"
{
    Subtype = Test;

    var
        Rows: Codeunit "LGR Rows";

    [Test]
    procedure Holder_DeleteAll()
    var
        S: Record "LGR Row";
    begin
        Rows.Seed();
        S.FilterGroup(1);
        S.SetFilter(Qty, '2..6');
        S.FilterGroup(0);
        S.DeleteAll();
        Rows.Same('d2 1[Qty: 2..6] n5|d3 1[Qty: 2..6] n4|d4 1[Qty: 2..6] n3|d5 1[Qty: 2..6] n2|d6 1[Qty: 2..6] n1| rows=1:0 9:0 ', Rows.Result());
    end;

    [Test]
    procedure Holder_DeleteAll_OwnFilter()
    var
        S: Record "LGR Row";
    begin
        Rows.Seed();
        S.FilterGroup(1);
        S.SetFilter(Qty, '2..6');
        S.FilterGroup(0);
        S.SetFilter(Qty, '<=5');
        S.DeleteAll();
        Rows.Same('d2 0[Qty: <=5] 1[Qty: 2..6] n4|d3 0[Qty: <=5] 1[Qty: 2..6] n3|d4 0[Qty: <=5] 1[Qty: 2..6] n2|d5 0[Qty: <=5] 1[Qty: 2..6] n1| rows=1:0 6:0 9:0 ', Rows.Result());
    end;

    [Test]
    procedure Holder_DeleteAll_FurtherGroup()
    var
        S: Record "LGR Row";
    begin
        Rows.Seed();
        S.FilterGroup(1);
        S.SetFilter(Qty, '2..6');
        S.FilterGroup(0);
        S.SetFilter(Qty, '<=5');
        S.FilterGroup(2);
        S.SetFilter("No.", '<>5');
        S.FilterGroup(0);
        S.DeleteAll();
        Rows.Same('d2 0[Qty: <=5] 1[Qty: 2..6] 2[No.: <>5] n3|d3 0[Qty: <=5] 1[Qty: 2..6] 2[No.: <>5] n2|d4 0[Qty: <=5] 1[Qty: 2..6] 2[No.: <>5] n1| rows=1:0 5:0 6:0 9:0 ', Rows.Result());
    end;
}

// The session's first write of a table by a RecordRef, over another variable's set: stays refused, as on main.
codeunit 50116 "LGR Ref First Write Tests"
{
    Subtype = Test;

    [Test]
    procedure RefFirstWrite_SetByAnotherVariable()
    var
        S: Record "LGR First";
        W: RecordRef;
    begin
        S.FilterGroup(1);
        S.SetFilter(Qty, '2..6');
        W.Open(Database::"LGR First");
        W.Field(1).Value := '1';
        W.Insert();
    end;
}
