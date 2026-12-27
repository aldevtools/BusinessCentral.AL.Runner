//! The RecordRef a database event of `Global Triggers` gets while filter group 1 of the table holds a set, and the rows a
//! DeleteAll or ModifyAll goes on with when a subscriber changes the set (corpus PR 2953, "LT G1T Writes Tests"; BC 27.5,
//! 28.5 and 29.0 give the same text). A line of the log is one event: the row, the filters per group and Count().

use al_testkit::text;

const SRC: &str = r#"
table 50100 "G1V Item"
{
    fields { field(1; "No."; Code[20]) { } field(2; Qty; Integer) { } field(3; Note; Integer) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
codeunit 50101 "G1V Log"
{
    SingleInstance = true;
    var Text: Text; Replace: Boolean; Nest: Boolean;
    procedure Add(Line: Text) begin Text += Line + '|'; end;
    procedure Take() Result: Text begin Result := Text; Text := ''; end;
    procedure Arm(NewReplace: Boolean; NewNest: Boolean) begin Replace := NewReplace; Nest := NewNest; end;
    procedure First(): Text
    begin
        case true of
            Replace: begin Replace := false; exit('replace'); end;
            Nest: begin Nest := false; exit('nest'); end;
        end;
    end;
}
codeunit 50102 "G1V Subs"
{
    var Log: Codeunit "G1V Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId <> Database::"G1V Item" then exit;
        OnDatabaseModify := true;
        OnDatabaseDelete := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseModify', '', false, false)]
    local procedure OnMod(RecRef: RecordRef) begin See('m', RecRef); First(RecRef); end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseDelete', '', false, false)]
    local procedure OnDel(RecRef: RecordRef) begin See('d', RecRef); First(RecRef); end;

    local procedure See(Ev: Text; var RecRef: RecordRef)
    var G: Integer; Line: Text;
    begin
        Line := Ev + Format(RecRef.Field(1).Value);
        for G := 0 to 1 do begin
            RecRef.FilterGroup(G);
            if RecRef.GetFilters() <> '' then Line += ' ' + Format(G) + '[' + RecRef.GetFilters() + ']';
        end;
        RecRef.FilterGroup(0);
        Log.Add(Line + ' n' + Format(RecRef.Count()));
    end;

    local procedure First(var RecRef: RecordRef)
    var O: Record "G1V Item"; N: Record "G1V Item";
    begin
        case Log.First() of
            'replace':
                begin
                    O.FilterGroup(1);
                    O.SetRange(Qty, 4, 9);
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
codeunit 50103 C
{
    var Log: Codeunit "G1V Log";

    procedure DeleteAllReplaced(): Text
    var S: Record "G1V Item"; W: Record "G1V Item";
    begin
        Seed();
        S.FilterGroup(1);
        S.SetFilter(Qty, '2..6');
        Log.Arm(true, false);
        W.DeleteAll();
        exit(Result());
    end;

    procedure ModifyAllReplaced(): Text
    var S: Record "G1V Item"; W: Record "G1V Item";
    begin
        Seed();
        S.FilterGroup(1);
        S.SetFilter(Qty, '2..6');
        Log.Arm(true, false);
        W.ModifyAll(Note, 5);
        exit(Result());
    end;

    procedure DeleteAllNestedNoSet(): Text
    var W: Record "G1V Item";
    begin
        Seed();
        W.SetFilter(Qty, '<=5');
        Log.Arm(false, true);
        W.DeleteAll();
        exit(Result());
    end;

    local procedure Seed()
    var R: Record "G1V Item"; I: Integer;
    begin
        for I := 1 to 6 do Add(I);
        Add(9);
    end;

    local procedure Add(I: Integer)
    var R: Record "G1V Item";
    begin
        R."No." := Format(I);
        R.Qty := I;
        R.Insert();
    end;

    local procedure Result() X: Text
    var R: Record "G1V Item";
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
}
"#;

fn run(procedure: &str) -> String {
    text(al_testkit::run_in(SRC, "C", procedure))
}

/// Cell ABD_DeleteAll_Rec_other_plain_replace without the key part of each line.
#[test]
fn delete_all_goes_on_with_a_set_replaced_in_the_first_event() {
    assert_eq!(
        run("DeleteAllReplaced"),
        "d2 1[Qty: 2..6] n5|post 2 1[Qty: 4..9] n4|d4 1[Qty: 4..9] n4|d5 1[Qty: 4..9] n3|d6 1[Qty: 4..9] n2|\
         d9 1[Qty: 4..9] n1| rows=1:0 3:0 "
    );
}

/// Cell ABD_ModifyAll_Rec_other_plain_replace without the key part of each line.
#[test]
fn modify_all_goes_on_with_a_set_replaced_in_the_first_event() {
    assert_eq!(
        run("ModifyAllReplaced"),
        "m2 1[Qty: 2..6] n5|post 2 1[Qty: 4..9] n4|m4 1[Qty: 4..9] n4|m5 1[Qty: 4..9] n4|m6 1[Qty: 4..9] n4|\
         m9 1[Qty: 4..9] n4| rows=1:0 2:5 3:0 4:5 5:5 6:5 9:5 "
    );
}

/// Cell ABD_DeleteAll_Rec_none_f0_nest: the statement's own filter shows without a set, and a Delete of another variable
/// inside the first event shows none of it (al-runner issue 12201).
#[test]
fn delete_all_without_a_set_shows_its_own_filter_and_a_nested_delete_none() {
    assert_eq!(
        run("DeleteAllNestedNoSet"),
        "d1 0[Qty: <=5] n5|d9 n7|post 1 0[Qty: <=5] n5|d2 0[Qty: <=5] n4|d3 0[Qty: <=5] n3|d4 0[Qty: <=5] n2|\
         d5 0[Qty: <=5] n1| rows=6:0 "
    );
}
