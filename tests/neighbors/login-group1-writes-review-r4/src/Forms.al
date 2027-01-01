// Filter forms of the group 1 set of another variable, and where the first ModifyAll or DeleteAll of a table asks for its
// database trigger setup. Cells of standalone-lg4-round-3-cells-3aca46f5acd6.json (corpus PR 2953), named at each test.
table 50100 "LG4N Item"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Cd; Code[20]) { }
        field(3; Qty; Integer) { }
        field(4; Note; Integer) { }
        field(5; "Flt"; Integer) { FieldClass = FlowFilter; }
        field(6; Dec; Decimal) { }
        field(7; Dt; Date) { }
        field(8; Txt; Text[20]) { }
        field(9; Big; BigInteger) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 50101 "LG4N Trg"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(3; Qty; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnDelete()
    var
        Events: Codeunit "LG4N Events";
    begin
        Events.Note('trg ');
    end;
}

table 50102 "LG4N Ask"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(4; Note; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 50103 "LG4N Order"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(4; Note; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 50104 "LG4N Trg Ask"
{
    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnDelete()
    var
        Events: Codeunit "LG4N Events";
    begin
        Events.Note('trg ');
    end;
}

table 50105 "LG4N Trg Empty"
{
    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnDelete()
    var
        Events: Codeunit "LG4N Events";
    begin
        Events.Note('trg ');
    end;
}

codeunit 50100 "LG4N Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        T: Record "LG4N Trg";
        O: Record "LG4N Order";
        A: Record "LG4N Trg Ask";
    begin
        T."No." := '1';
        T.Qty := 1;
        T.Insert();
        T."No." := '2';
        T.Qty := 5;
        T.Insert();
        O."No." := '1';
        O.Insert();
        A."No." := '1';
        A.Insert();
    end;
}

codeunit 50101 "LG4N Events"
{
    SingleInstance = true;

    var
        Log: Text;
        ChangeTo: Integer;

    // 0: the events leave the set; 1: the first event sets A* on Cd; 2: the first event sets the FlowFilter.
    procedure Arm(Change: Integer)
    begin
        Log := '';
        ChangeTo := Change;
    end;

    procedure Note(Text: Text)
    begin
        Log += Text;
    end;

    procedure Read(): Text
    begin
        ChangeTo := 0;
        exit(Log);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean)
    begin
        if not (TableId in [Database::"LG4N Item" .. Database::"LG4N Trg Empty"]) then
            exit;
        Log += 'ask ';
        OnDatabaseModify := true;
        OnDatabaseDelete := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseModify', '', false, false)]
    local procedure OnMod(RecRef: RecordRef)
    begin
        Seen('m', RecRef);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseDelete', '', false, false)]
    local procedure OnDel(RecRef: RecordRef)
    begin
        Seen('d', RecRef);
    end;

    local procedure Seen(Ev: Text; var RecRef: RecordRef)
    var
        Setter: Record "LG4N Item";
    begin
        Log += Ev +Format(RecRef.Field(1).Value) + ' ';
        if (RecRef.Number <> Database::"LG4N Item") or (ChangeTo = 0) then
            exit;
        Setter.FilterGroup(1);
        if ChangeTo = 1 then begin
            Setter.SetRange(Qty);
            Setter.SetFilter(Cd, 'A*');
        end else
            Setter.SetFilter("Flt", '1..5');
        ChangeTo := 0;
    end;
}

codeunit 50102 "LG4N Form Tests"
{
    Subtype = Test;

    var
        Events: Codeunit "LG4N Events";

    local procedure Seed()
    var
        R: Record "LG4N Item";
        S: Record "LG4N Item";
    begin
        S.FilterGroup(1);
        S.SetRange(Cd);
        S.SetRange(Qty);
        S.SetRange("Flt");
        S.SetRange("No.");
        S.SetRange(Dec);
        S.SetRange(Dt);
        S.SetRange(Txt);
        S.SetRange(Big);
        R.DeleteAll();
        Add('1', 'A1', 1);
        Add('2', 'B1', 2);
        Add('3', 'A2', 3);
        Add('4', 'B2', 4);
    end;

    local procedure Add(No: Code[20]; Cd: Code[20]; Qty: Integer)
    var
        R: Record "LG4N Item";
    begin
        R."No." := No;
        R.Cd := Cd;
        R.Qty := Qty;
        R.Dec := Qty + 0.5;
        R.Dt := DMY2Date(Qty, 2, 2026);
        R.Txt := 'x' + No;
        R.Big := Qty;
        R.Insert();
    end;

    local procedure Rows(): Text
    var
        S: Record "LG4N Item";
        Got: Text;
    begin
        S.FilterGroup(1);
        S.SetRange(Cd);
        S.SetRange(Qty);
        S.SetRange("Flt");
        S.SetRange("No.");
        S.SetRange(Dec);
        S.SetRange(Dt);
        S.SetRange(Txt);
        S.SetRange(Big);
        S.FilterGroup(0);
        if S.FindSet() then
            repeat
                Got += S."No." + ':' + Format(S.Note) + ' ';
            until S.Next() = 0;
        exit(Got);
    end;

    local procedure Check(Expected: Text; Got: Text)
    begin
        if Got <> Expected then
            Error('expected %1, got %2', Expected, Got);
    end;

    // B1_CodeWild_DeleteAll_other
    [Test]
    procedure CodeWildcard_DeleteAll()
    var
        S: Record "LG4N Item";
        W: Record "LG4N Item";
        Got: Text;
    begin
        Seed();
        S.FilterGroup(1);
        S.SetFilter(Cd, 'A*');
        Events.Arm(0);
        W.DeleteAll(true);
        Got := Events.Read();
        Check('d1 d3 |2:0 4:0 ', Got + '|' + Rows());
    end;

    // B3_CodeWild_DeleteAll_replace_other
    [Test]
    procedure ChangesToCodeWildcard_ModifyAll()
    var
        S: Record "LG4N Item";
        W: Record "LG4N Item";
        Got: Text;
    begin
        Seed();
        S.FilterGroup(1);
        S.SetFilter(Qty, '1..4');
        Events.Arm(1);
        W.ModifyAll(Note, 7, true);
        Got := Events.Read();
        Check('m1 m3 |1:7 2:0 3:7 4:0 ', Got + '|' + Rows());
    end;

    // B1_EqInt_DeleteAll_other
    [Test]
    procedure EqualEnds_DeleteAll()
    var
        S: Record "LG4N Item";
        W: Record "LG4N Item";
        Got: Text;
    begin
        Seed();
        S.FilterGroup(1);
        S.SetRange(Qty, 2, 2);
        Events.Arm(0);
        W.DeleteAll(true);
        Got := Events.Read();
        Check('d2 |1:0 3:0 4:0 ', Got + '|' + Rows());
    end;

    // Ranges with one end: cells O1_<type><op>_DeleteAll_other of standalone-lg5-open-range-cells-6330eb921365.json.
    // O1_IntGe_DeleteAll_other
    [Test]
    procedure OpenInteger_DeleteAll()
    var
        S: Record "LG4N Item";
        W: Record "LG4N Item";
        Got: Text;
    begin
        Seed();
        S.FilterGroup(1);
        S.SetFilter(Qty, '>=3');
        Events.Arm(0);
        W.DeleteAll(true);
        Got := Events.Read();
        Check('d3 d4 |1:0 2:0 ', Got + '|' + Rows());
    end;

    // O1_DecLe_DeleteAll_other
    [Test]
    procedure OpenDecimal_DeleteAll()
    var
        S: Record "LG4N Item";
        W: Record "LG4N Item";
        Got: Text;
    begin
        Seed();
        S.FilterGroup(1);
        S.SetFilter(Dec, '<=%1', 2.5);
        Events.Arm(0);
        W.DeleteAll(true);
        Got := Events.Read();
        Check('d1 d2 |3:0 4:0 ', Got + '|' + Rows());
    end;

    // O1_DateGt_DeleteAll_other
    [Test]
    procedure OpenDate_DeleteAll()
    var
        S: Record "LG4N Item";
        W: Record "LG4N Item";
        Got: Text;
    begin
        Seed();
        S.FilterGroup(1);
        S.SetFilter(Dt, '>%1', DMY2Date(3, 2, 2026));
        Events.Arm(0);
        W.DeleteAll(true);
        Got := Events.Read();
        Check('d4 |1:0 2:0 3:0 ', Got + '|' + Rows());
    end;

    // O1_TxtLt_DeleteAll_other
    [Test]
    procedure OpenText_DeleteAll()
    var
        S: Record "LG4N Item";
        W: Record "LG4N Item";
        Got: Text;
    begin
        Seed();
        S.FilterGroup(1);
        S.SetFilter(Txt, '<%1', 'x3');
        Events.Arm(0);
        W.DeleteAll(true);
        Got := Events.Read();
        Check('d1 d2 |3:0 4:0 ', Got + '|' + Rows());
    end;

    // O1_CodFrom_DeleteAll_other
    [Test]
    procedure OpenCode_DeleteAll()
    var
        S: Record "LG4N Item";
        W: Record "LG4N Item";
        Got: Text;
    begin
        Seed();
        S.FilterGroup(1);
        S.SetFilter(Cd, '%1..', 'B1');
        Events.Arm(0);
        W.DeleteAll(true);
        Got := Events.Read();
        Check('d2 d4 |1:0 3:0 ', Got + '|' + Rows());
    end;

    // O1_KeyTo_DeleteAll_other
    [Test]
    procedure OpenCodeKey_DeleteAll()
    var
        S: Record "LG4N Item";
        W: Record "LG4N Item";
        Got: Text;
    begin
        Seed();
        S.FilterGroup(1);
        S.SetFilter("No.", '..%1', '2');
        Events.Arm(0);
        W.DeleteAll(true);
        Got := Events.Read();
        Check('d1 d2 |3:0 4:0 ', Got + '|' + Rows());
    end;

    // B3_FlowFlt_DeleteAll_gain_other: nothing reads a FlowField here; login-group1-writes-review-r5 has the values.
    [Test]
    procedure FlowFilterInEvent_DeleteAll()
    var
        S: Record "LG4N Item";
        W: Record "LG4N Item";
        Got: Text;
    begin
        Seed();
        S.FilterGroup(1);
        S.SetFilter(Qty, '1..4');
        Events.Arm(2);
        W.DeleteAll(true);
        Got := Events.Read();
        // The log only: Rows() sets filters over the set the event changed, which the runner refuses.
        Check('d1 d2 d3 d4 ', Got);
    end;

    // No cell has a range with one end on a BigInteger: refused.
    [Test]
    procedure OpenBigInteger_DeleteAll()
    var
        S: Record "LG4N Item";
        W: Record "LG4N Item";
        Got: Text;
    begin
        Seed();
        S.FilterGroup(1);
        S.SetFilter(Big, '>=3');
        Events.Arm(0);
        W.DeleteAll(true);
        Got := Events.Read();
        Check('d3 d4 |1:0 2:0 ', Got + '|' + Rows());
    end;
}

codeunit 50103 "LG4N Ask Set Tests"
{
    Subtype = Test;

    var
        Events: Codeunit "LG4N Events";

    // DeleteAll(true) with OnDelete as the first write, over another variable's set: the runner refuses.
    [Test]
    procedure OwnOnDelete_FirstWrite_OtherSet()
    var
        S: Record "LG4N Trg";
        W: Record "LG4N Trg";
    begin
        S.FilterGroup(1);
        S.SetFilter(Qty, '1..3');
        Events.Arm(0);
        W.DeleteAll(true);
    end;
}

codeunit 50104 "LG4N Ask Tests"
{
    Subtype = Test;

    var
        Events: Codeunit "LG4N Events";

    local procedure Check(Expected: Text)
    var
        Got: Text;
    begin
        Got := Events.Read();
        if Got <> Expected then
            Error('expected %1, got %2', Expected, Got);
    end;

    // B4_ModifyAll_t_none_none_r0
    [Test]
    procedure NoSet_ModifyAll_NoRow_Asks()
    var
        W: Record "LG4N Ask";
    begin
        Events.Arm(0);
        W.ModifyAll(Note, 1);
        Check('ask ');
    end;

    // B4_ModifyAll_t_sub_none_r1
    [Test]
    procedure NoSet_ModifyAll_AsksBeforeTheRows()
    var
        W: Record "LG4N Order";
    begin
        Events.Arm(0);
        W.ModifyAll(Note, 1, true);
        Check('ask m1 ');
    end;

    // B4_DeleteAll_t_trg_none_r1: the runner asks before the trigger, as main does (al-runner issue 12808).
    [Test]
    procedure NoSet_DeleteAll_OwnOnDelete_Order()
    var
        W: Record "LG4N Trg Ask";
    begin
        Events.Arm(0);
        W.DeleteAll(true);
        Check('trg ask d1 ');
    end;

    // B4_DeleteAll_t_trg_none_r0: BC does not ask; the runner does, as main does (al-runner issue 12808).
    [Test]
    procedure NoSet_DeleteAll_OwnOnDelete_NoRow()
    var
        W: Record "LG4N Trg Empty";
    begin
        Events.Arm(0);
        W.DeleteAll(true);
        Check('');
    end;
}
