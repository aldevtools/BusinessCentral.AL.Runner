//! Writes under a filter group 1 set of several filters, or a set that a database event changes during a DeleteAll or
//! ModifyAll. The AL is the setup of the measurement apps (BC 28.5 and 29.0 give the same text): round A is the matrix
//! of sets that are there before the statement (standalone-g1m-multi-filter-matrix-32d26accfa32.json; the corpus form is
//! corpus-pr2953:"LT G1N Multi Filter Tests"), round B the matrix of sets that change in an event
//! (standalone-g1m-round-2-matrix-6df2867a6857.json). Every expected value is the text of one cell, named at its test.

use al_testkit::text;

/// The table and the event subscribers both rounds have. `{keys}` and the FlowField are round B's.
const COMMON: &str = r#"
table 50100 "G1P Item"
{
    fields
    {
        field(1; Grp; Code[10]) { }
        field(2; "No."; Code[20]) { }
        field(3; Qty; Integer) { }
        field(4; Amt; Integer) { }
        field(5; Note; Integer) { }
        field(6; Txt; Text[20]) { }
        field(7; Dec; Decimal) { }
        field(8; Flow; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("G1P Line".Val where(Grp = field(Grp), "No." = field("No.")));
        }
    }
    keys { key(PK; Grp, "No.") { Clustered = true; } {keys} }
}
table 50101 "G1P Line"
{
    fields { field(1; Grp; Code[10]) { } field(2; "No."; Code[20]) { } field(3; Val; Integer) { } }
    keys { key(PK; Grp, "No.") { Clustered = true; } }
}
codeunit 50200 "G1P Ctx"
{
    SingleInstance = true;
    var
        W: Record "G1P Item"; S: Record "G1P Item"; V: Record "G1P Item";
        T: Text; Shape: Text; Holder: Text; Adder: Text; First: Text; EventNo: Integer; Armed: Boolean;

    local procedure Add(X: Text) begin T += X + '|'; end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId <> Database::"G1P Item" then exit;
        OnDatabaseInsert := true;
        OnDatabaseModify := true;
        OnDatabaseDelete := true;
        OnDatabaseRename := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure OnIns(RecRef: RecordRef) begin Seen('i', RecRef); end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseModify', '', false, false)]
    local procedure OnMod(RecRef: RecordRef) begin Seen('m', RecRef); end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseDelete', '', false, false)]
    local procedure OnDel(RecRef: RecordRef) begin Seen('d', RecRef); end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseRename', '', false, false)]
    local procedure OnRen(RecRef: RecordRef; xRecRef: RecordRef)
    begin
        if Armed then See('x', xRecRef);
        Seen('r', RecRef);
    end;

    local procedure Seen(Ev: Text; var RecRef: RecordRef)
    begin
        if not Armed then exit;
        if RecRef.Number <> Database::"G1P Item" then exit;
        EventNo += 1;
        See(Ev, RecRef);
        if not Act() then exit;
        See('post ' + Ev, RecRef);
    end;

    local procedure Groups(var RecRef: RecordRef) X: Text
    var G: Integer; I: Integer; F: Text;
    begin
        G := RecRef.FilterGroup();
        for I := 0 to 3 do begin
            RecRef.FilterGroup(I);
            F := RecRef.GetFilters();
            if F <> '' then X += ' ' + Format(I) + '[' + F + ']';
        end;
        RecRef.FilterGroup(G);
    end;

    local procedure See(Ev: Text; var RecRef: RecordRef)
    var X: Text;
    begin
        X := Ev + Format(RecRef.Field(2).Value);
        if RecRef.FilterGroup() <> 0 then X += ' g' + Format(RecRef.FilterGroup());
        X += Groups(RecRef);
        X += ' n' + Format(RecRef.Count()) + ' k' + Format(RecRef.CurrentKeyIndex());
        if not RecRef.Ascending() then X += 'D';
        Add(X);
    end;

    local procedure WriterFilters() X: Text
    var G: Integer; I: Integer; F: Text;
    begin
        G := W.FilterGroup();
        for I := 0 to 2 do begin
            W.FilterGroup(I);
            F := W.GetFilters();
            if F <> '' then X += ' ' + Format(I) + '[' + F + ']';
        end;
        W.FilterGroup(G);
    end;

    local procedure SetNow(): Text
    var C: Record "G1P Item";
    begin
        C.FilterGroup(1);
        exit(C.GetFilters());
    end;

    local procedure ClearSet()
    var C: Record "G1P Item";
    begin
        C.FilterGroup(1);
        C.SetRange("No.");
        C.SetRange(Qty);
        C.SetRange(Amt);
        C.SetRange(Txt);
        C.SetRange(Dec);
        C.SetRange(Flow);
        C.FilterGroup(0);
    end;

    local procedure Seed()
    var R: Record "G1P Item"; L: Record "G1P Line"; I: Integer;
    begin
        R.DeleteAll();
        L.DeleteAll();
        for I := 1 to 6 do begin
            R.Init();
            R.Grp := 'A';
            R."No." := Format(I);
            R.Qty := I;
            R.Amt := I * 10;
            R.Txt := 't' + Format(I);
            R.Dec := I + 0.5;
            R.Insert();
            L.Init();
            L.Grp := 'A';
            L."No." := Format(I);
            L.Val := I * 10;
            L.Insert();
        end;
    end;

    local procedure WriterOwnFilters()
    begin
        W.SetRange(Grp, 'A');
        W.FilterGroup(2);
        W.SetFilter(Note, '<=999');
        W.FilterGroup(0);
    end;
"#;

/// Round A's cell: the set (`set` names its filters: Q, A, N) is there before the statement `stmt`.
const ROUND_A: &str = r#"
    local procedure Act(): Boolean begin exit(false); end;

    local procedure Rows() X: Text
    var R: Record "G1P Item";
    begin
        if R.FindSet() then
            repeat
                X += R."No." + ':' + Format(R.Qty) + ':' + Format(R.Amt) + ':' + Format(R.Note) + ' ';
            until R.Next() = 0;
    end;

    local procedure Apply(Ops: Text)
    var I: Integer;
    begin
        for I := 1 to StrLen(Ops) do begin
            S.FilterGroup(1);
            case CopyStr(Ops, I, 1) of
                'Q': S.SetFilter(Qty, '2..6');
                'A': S.SetFilter(Amt, '<>30');
                'N': S.SetFilter("No.", '<>5');
            end;
            S.FilterGroup(0);
        end;
    end;

    local procedure Statement(Stmt: Text)
    var I: Integer; No: Code[20];
    begin
        case Stmt of
            'DeleteAll': W.DeleteAll(true);
            'ModifyAll': W.ModifyAll(Note, 30, true);
            'Insert':
                for I := 1 to 3 do begin
                    W.Init();
                    W.Grp := 'A';
                    case I of
                        1: begin W."No." := '7'; W.Qty := 3; W.Amt := 30; end;
                        2: begin W."No." := '8'; W.Qty := 8; W.Amt := 80; end;
                        3: begin W."No." := '0'; W.Qty := 0; W.Amt := 0; end;
                    end;
                    W.Insert(true);
                end;
            else
                for I := 1 to 4 do begin
                    No := CopyStr(Format(I), 1, 20);
                    if not W.Get('A', No) then
                        Add('noget ' + No)
                    else
                        case Stmt of
                            'Modify': begin W.Note := 30; W.Modify(true); end;
                            'Rename': W.Rename('A', '1' + No);
                            'Delete': W.Delete(true);
                        end;
                end;
        end;
    end;

    procedure Cell(Stmt: Text; Set: Text): Text
    var Events: Text; After: Text; Writer: Text;
    begin
        Armed := false;
        Clear(W);
        Clear(S);
        ClearSet();
        Seed();
        Apply(Set);
        WriterOwnFilters();
        EventNo := 0;
        T := '';
        ClearLastError();
        Armed := true;
        Statement(Stmt);
        Armed := false;
        Events := T;
        Writer := WriterFilters();
        After := '[' + SetNow() + ']';
        ClearSet();
        exit('OBS ' + Events + ' w=' + Writer + ' set=' + After + ' err=[' + GetLastErrorText() + '] rows=' + Rows() + '#');
    end;
}
"#;

/// Round B's cell: the event of row 1 (`appear2`: of row 2) changes the set during the statement `stmt`.
const ROUND_B: &str = r#"
    local procedure Rows() X: Text
    var R: Record "G1P Item";
    begin
        if R.FindSet() then
            repeat
                X += R."No." + ':' + Format(R.Qty) + ':' + Format(R.Note) + ' ';
            until R.Next() = 0;
    end;

    local procedure Act(): Boolean
    var G: Integer;
    begin
        if Shape = 'appear2' then begin
            if EventNo <> 2 then exit(false);
        end else
            if EventNo <> 1 then exit(false);
        case Shape of
            'appear1', 'appear2', 'equalends':
                begin
                    S.FilterGroup(1);
                    if Shape = 'equalends' then S.SetRange(Qty, 4) else S.SetRange(Qty, 4, 6);
                    S.FilterGroup(0);
                end;
            'add':
                if Adder = 'holder' then begin
                    G := W.FilterGroup();
                    W.FilterGroup(1);
                    W.SetFilter(Amt, '<>30');
                    W.FilterGroup(G);
                end else begin
                    V.FilterGroup(1);
                    V.SetFilter(Amt, '<>30');
                    V.FilterGroup(0);
                end;
            else begin
                S.FilterGroup(1);
                S.SetRange(Qty);
                case Shape of
                    'TxtRange': S.SetRange(Txt, 't3', 't5');
                    'DecRange': S.SetRange(Dec, 3.5, 5.5);
                    'KeyRange': S.SetRange("No.", '3', '5');
                    'FlowRange': S.SetRange(Flow, 30, 50);
                end;
                S.FilterGroup(0);
            end;
        end;
        exit(true);
    end;

    procedure Cell(NewShape: Text; NewHolder: Text; NewAdder: Text; Stmt: Text): Text
    var Events: Text; After: Text; Writer: Text;
    begin
        Armed := false;
        Clear(W);
        Clear(S);
        Clear(V);
        ClearSet();
        Seed();
        Holder := NewHolder;
        Adder := NewAdder;
        case Holder of
            'writer':
                begin
                    W.FilterGroup(1);
                    W.SetFilter(Qty, '2..6');
                    W.FilterGroup(0);
                end;
            'other':
                begin
                    S.FilterGroup(1);
                    S.SetFilter(Qty, '2..6');
                    S.FilterGroup(0);
                end;
        end;
        WriterOwnFilters();
        Shape := NewShape;
        EventNo := 0;
        T := '';
        Armed := true;
        if Stmt = 'DeleteAll' then
            W.DeleteAll(true)
        else
            W.ModifyAll(Note, 30, true);
        Armed := false;
        Events := T;
        Writer := WriterFilters();
        After := '[' + SetNow() + ']';
        ClearSet();
        exit('OBS ' + Events + ' w=' + Writer + ' set=' + After + ' rows=' + Rows() + '#');
    end;
}
"#;

/// The source that runs one cell of `round`; `keys` are the table's secondary keys.
fn source(round: &str, keys: &str, args: &str) -> String {
    format!(
        "{}{round}
codeunit 50300 Run {{ procedure Go(): Text var C: Codeunit \"G1P Ctx\"; begin exit(C.Cell({args})); end; }}",
        COMMON.replace("{keys}", keys)
    )
}

fn cell(round: &str, keys: &str, args: &str) -> String {
    text(al_testkit::run_in(&source(round, keys, args), "Run", "Go"))
}

const K2: &str = "key(K2; Qty) { }";

fn round_a(stmt: &str, set: &str) -> String {
    cell(ROUND_A, "", &format!("'{stmt}', '{set}'"))
}

fn round_b(shape: &str, holder: &str, adder: &str, stmt: &str) -> String {
    let args = format!("'{shape}', '{holder}', '{adder}', '{stmt}'");
    cell(ROUND_B, K2, &args)
}

/// The lines of the events, each with the writer's two own filters around `set`.
fn lines(set: &str, events: &[(&str, u32)]) -> String {
    (events.iter())
        .map(|(row, n)| format!("{row} 0[Grp: A]{set} 2[Note: <=999] n{n} k1|"))
        .collect()
}

/// A round A cell's text: the events, then the writer and the set, which keep `set`, then the rows.
fn text_a(set: &str, events: &[(&str, u32)], rows: &str) -> String {
    format!(
        "OBS {} w= 0[Grp: A] 1[{set}] 2[Note: <=999] set=[{set}] err=[] rows={rows} #",
        lines(&format!(" 1[{set}]"), events)
    )
}

/// A round B cell's text: the lines up to the change, the lines after it, the writer, the set and the rows.
fn text_b(before: &str, set: &str, after: &[(&str, u32)], rows: &str) -> String {
    format!(
        "OBS {before}{} w= 0[Grp: A] 1[{set}] 2[Note: <=999] set=[{set}] rows={rows} #",
        lines(&format!(" 1[{set}]"), after)
    )
}

const TWO: &str = "Qty: 2..6, Amt: <>30";
const THREE: &str = "No.: <>5, Qty: 2..6, Amt: <>30";

// Cell DeleteAll_two_before_Rec: a set of two filters, the writer has its own filters in groups 0 and 2.
#[test]
fn delete_all_goes_by_two_filters() {
    let events = [("d2", 4), ("d4", 3), ("d5", 2), ("d6", 1)];
    assert_eq!(round_a("DeleteAll", "QA"), text_a(TWO, &events, "1:1:10:0 3:3:30:0"));
}

// Cell ModifyAll_two_before_Rec.
#[test]
fn modify_all_goes_by_two_filters() {
    let events = [("m2", 4), ("m4", 4), ("m5", 4), ("m6", 4)];
    let rows = "1:1:10:0 2:2:20:30 3:3:30:0 4:4:40:30 5:5:50:30 6:6:60:30";
    assert_eq!(round_a("ModifyAll", "QA"), text_a(TWO, &events, rows));
}

// Cell DeleteAll_three_before_Rec.
#[test]
fn delete_all_goes_by_three_filters() {
    let events = [("d2", 3), ("d4", 2), ("d6", 1)];
    let rows = "1:1:10:0 3:3:30:0 5:5:50:0";
    assert_eq!(round_a("DeleteAll", "QAN"), text_a(THREE, &events, rows));
}

// Cell ModifyAll_three_before_Rec.
#[test]
fn modify_all_goes_by_three_filters() {
    let events = [("m2", 3), ("m4", 3), ("m6", 3)];
    let rows = "1:1:10:0 2:2:20:30 3:3:30:0 4:4:40:30 5:5:50:0 6:6:60:30";
    assert_eq!(round_a("ModifyAll", "QAN"), text_a(THREE, &events, rows));
}

// Cell Delete_two_before_Rec: Get with two key values, with the writer's own group 2 filter.
#[test]
fn get_and_delete_go_on_under_two_filters() {
    let events = [("d1", 4), ("d2", 4), ("d3", 3), ("d4", 3)];
    assert_eq!(round_a("Delete", "QA"), text_a(TWO, &events, "5:5:50:0 6:6:60:0"));
}

// Cell Modify_two_before_Rec.
#[test]
fn get_and_modify_go_on_under_two_filters() {
    let events = [("m1", 4), ("m2", 4), ("m3", 4), ("m4", 4)];
    let rows = "1:1:10:30 2:2:20:30 3:3:30:30 4:4:40:30 5:5:50:0 6:6:60:0";
    assert_eq!(round_a("Modify", "QA"), text_a(TWO, &events, rows));
}

// Cell Insert_two_before_Rec: Init on a record with its own group 2 filter.
#[test]
fn init_and_insert_go_on_under_two_filters() {
    let events = [("i7", 4), ("i8", 4), ("i0", 4)];
    let rows = "0:0:0:0 1:1:10:0 2:2:20:0 3:3:30:0 4:4:40:0 5:5:50:0 6:6:60:0 7:3:30:0 8:8:80:0";
    assert_eq!(round_a("Insert", "QA"), text_a(TWO, &events, rows));
}

// Cell Rename_two_before_Rec: Rename with two key values; `x` is the xRecRef.
#[test]
fn rename_with_two_key_values_goes_on_under_two_filters() {
    let events = ["x1", "r11", "x2", "r12", "x3", "r13", "x4", "r14"].map(|row| (row, 4));
    let rows = "11:1:10:0 12:2:20:0 13:3:30:0 14:4:40:0 5:5:50:0 6:6:60:0";
    assert_eq!(round_a("Rename", "QA"), text_a(TWO, &events, rows));
}

// Cell Add_writerHolds_bySecond_DeleteAll_Rec.
#[test]
fn delete_all_goes_on_with_both_filters_when_a_second_variable_adds_one() {
    let before = format!("{}post ", lines(" 1[Qty: 2..6]", &[("d2", 5)]));
    let after = [("d2", 4), ("d4", 3), ("d5", 2), ("d6", 1)];
    assert_eq!(
        round_b("add", "writer", "second", "DeleteAll"),
        text_b(&before, TWO, &after, "1:1:0 3:3:0")
    );
}

// Cell Add_writerHolds_bySecond_ModifyAll_Rec.
#[test]
fn modify_all_goes_on_with_both_filters_when_a_second_variable_adds_one() {
    let before = format!("{}post ", lines(" 1[Qty: 2..6]", &[("m2", 5)]));
    let after = [("m2", 4), ("m4", 4), ("m5", 4), ("m6", 4)];
    let rows = "1:1:0 2:2:30 3:3:0 4:4:30 5:5:30 6:6:30";
    assert_eq!(
        round_b("add", "writer", "second", "ModifyAll"),
        text_b(&before, TWO, &after, rows)
    );
}

// Cell Appear1_DeleteAll_Rec.
#[test]
fn delete_all_goes_on_with_a_set_that_appears_in_the_first_event() {
    let before = format!("{}post ", lines("", &[("d1", 6)]));
    let after = [("d1", 3), ("d4", 3), ("d5", 2), ("d6", 1)];
    assert_eq!(
        round_b("appear1", "none", "none", "DeleteAll"),
        text_b(&before, "Qty: 4..6", &after, "2:2:0 3:3:0")
    );
}

// Cell Appear1_ModifyAll_Rec.
#[test]
fn modify_all_goes_on_with_a_set_that_appears_in_the_first_event() {
    let before = format!("{}post ", lines("", &[("m1", 6)]));
    let after = [("m1", 3), ("m4", 3), ("m5", 3), ("m6", 3)];
    let rows = "1:1:30 2:2:0 3:3:0 4:4:30 5:5:30 6:6:30";
    assert_eq!(
        round_b("appear1", "none", "none", "ModifyAll"),
        text_b(&before, "Qty: 4..6", &after, rows)
    );
}

// Cell Appear2_DeleteAll_Rec.
#[test]
fn delete_all_goes_on_with_a_set_that_appears_in_the_second_event() {
    let before = format!("{}post ", lines("", &[("d1", 6), ("d2", 5)]));
    let after = [("d2", 3), ("d4", 3), ("d5", 2), ("d6", 1)];
    assert_eq!(
        round_b("appear2", "none", "none", "DeleteAll"),
        text_b(&before, "Qty: 4..6", &after, "3:3:0")
    );
}

// Cell ReplaceTxtRange_ModifyAll_Rec.
#[test]
fn modify_all_goes_on_with_a_set_changed_to_a_text_range() {
    let before = format!("{}post ", lines(" 1[Qty: 2..6]", &[("m2", 5)]));
    let after = [("m2", 3), ("m3", 3), ("m4", 3), ("m5", 3)];
    let rows = "1:1:0 2:2:30 3:3:30 4:4:30 5:5:30 6:6:0";
    assert_eq!(
        round_b("TxtRange", "other", "none", "ModifyAll"),
        text_b(&before, "Txt: t3..t5", &after, rows)
    );
}

// Cell ReplaceDecRange_DeleteAll_Rec.
#[test]
fn delete_all_goes_on_with_a_set_changed_to_a_decimal_range() {
    let before = format!("{}post ", lines(" 1[Qty: 2..6]", &[("d2", 5)]));
    let after = [("d2", 3), ("d3", 3), ("d4", 2), ("d5", 1)];
    assert_eq!(
        round_b("DecRange", "other", "none", "DeleteAll"),
        text_b(&before, "Dec: 3.5..5.5", &after, "1:1:0 6:6:0")
    );
}

// Cell ReplaceKeyRange_DeleteAll_Rec.
#[test]
fn delete_all_goes_on_with_a_set_changed_to_a_code_key_range() {
    let before = format!("{}post ", lines(" 1[Qty: 2..6]", &[("d2", 5)]));
    let after = [("d2", 3), ("d3", 3), ("d4", 2), ("d5", 1)];
    assert_eq!(
        round_b("KeyRange", "other", "none", "DeleteAll"),
        text_b(&before, "No.: 3..5", &after, "1:1:0 6:6:0")
    );
}

// Cell ReplaceFlowRange_ModifyAll_Rec.
#[test]
fn modify_all_goes_on_with_a_set_changed_to_a_flowfield_range() {
    let before = format!("{}post ", lines(" 1[Qty: 2..6]", &[("m2", 5)]));
    let after = [("m2", 3), ("m3", 3), ("m4", 3), ("m5", 3)];
    let rows = "1:1:0 2:2:30 3:3:30 4:4:30 5:5:30 6:6:0";
    assert_eq!(
        round_b("FlowRange", "other", "none", "ModifyAll"),
        text_b(&before, "Flow: 30..50", &after, rows)
    );
}

/// Cell B3_EqInt_DeleteAll_gain_other: the first event gives the set `Qty = 4` by a range with equal ends. Of the later rows only
/// row 4 goes.
#[test]
fn delete_all_goes_on_with_a_range_with_equal_ends_that_appears() {
    let text = round_b("equalends", "none", "none", "DeleteAll");
    assert!(
        text.contains("| w=") && text.contains("|d4 0[Grp: A] 1[Qty: 4] "),
        "{text}"
    );
    assert!(text.contains(" rows=2:2:0 3:3:0 5:5:0 6:6:0 "), "{text}");
}
