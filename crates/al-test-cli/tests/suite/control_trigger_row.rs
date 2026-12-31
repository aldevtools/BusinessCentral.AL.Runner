//! What a page does with the row a control trigger changed (crates/al-vm/src/pages/control_trigger_row.rs, assumption
//! `page-keeps-row-of-control-trigger`, corpus PR 3164, al-runner issues 12761 and 12759). The held shapes show the
//! changed row and carry the id; the shapes next to them keep the answer of the runner without the rule, unflagged.

use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;

const FIXTURE: &str = r#"
table 50100 "SV Row"
{
    fields { field(1; "No."; Integer) { } field(2; Status; Text[30]) { } }
    keys { key(PK; "No.") { } }
    trigger OnModify() var L: Codeunit "SV Log"; begin L.Add('TM' + Format("No.") + '=' + Status); end;
}
table 50101 "SV Quiet"
{
    fields { field(1; "No."; Integer) { } field(2; Status; Text[30]) { } }
    keys { key(PK; "No.") { } }
}
table 50102 "SV Blob"
{
    fields { field(1; "No."; Integer) { } field(2; Status; Text[30]) { } field(3; Note; Blob) { } }
    keys { key(PK; "No.") { } }
}
codeunit 50100 "SV Log"
{
    SingleInstance = true;
    var Txt: Text; Md: Text;
    procedure Add(T: Text) begin Txt += T + '|'; end;
    procedure Take(): Text begin exit(Txt); end;
    procedure Start(M: Text) begin Txt := ''; Md := M; end;
    procedure Mode(): Text begin exit(Md); end;
}
page 50100 "SV List"
{
    PageType = List;
    SourceTable = "SV Row";
    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No.") { }
                field(Status; Rec.Status)
                {
                    trigger OnDrillDown()
                    var Other: Record "SV Row"; RR: RecordRef; L: Codeunit "SV Log";
                    begin
                        case L.Mode() of
                            'ASSIGN':
                                Rec.Status := 'x';
                            'ASSIGNSAVE':
                                begin Rec.Status := 'x'; CurrPage.SaveRecord(); end;
                            'MODIFY', 'MODIFYLAST':
                                begin Rec.Status := 'x'; Rec.Modify(true); end;
                            'MODIFYSAVE':
                                begin Rec.Status := 'x'; Rec.Modify(true); CurrPage.SaveRecord(); end;
                            'OTHERASSIGN':
                                begin Other.Get(Rec."No."); Other.Status := 'x'; Other.Modify(true); Rec.Status := 'x'; end;
                            'OTHERGET':
                                begin Other.Get(Rec."No."); Other.Status := 'x'; Other.Modify(true); Rec.Get(Rec."No."); end;
                            'RECREF':
                                begin RR.GetTable(Rec); RR.Field(2).Value := 'x'; RR.Modify(true); RR.SetTable(Rec); end;
                            'ASSIGNDELETE':
                                begin Rec.Status := 'x'; Rec.Delete(); end;
                        end;
                    end;
                }
            }
        }
    }
}
page 50101 "SV Read Only"
{
    PageType = List;
    SourceTable = "SV Row";
    Editable = false;
    ModifyAllowed = false;
    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No.") { }
                field(Status; Rec.Status)
                {
                    trigger OnDrillDown()
                    var L: Codeunit "SV Log";
                    begin
                        Rec.Status := 'x';
                        if L.Mode() = 'MODIFY' then Rec.Modify(true);
                    end;
                }
            }
        }
    }
}
page 50102 "SV Denied"
{
    PageType = List;
    SourceTable = "SV Row";
    ModifyAllowed = false;
    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No.") { }
                field(Status; Rec.Status)
                {
                    trigger OnDrillDown() begin Rec.Status := 'x'; Rec.Modify(true); end;
                }
            }
        }
    }
}
page 50103 "SV Quiet List"
{
    PageType = List;
    SourceTable = "SV Quiet";
    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No.") { }
                field(Status; Rec.Status)
                {
                    trigger OnDrillDown() begin Rec.Status := 'x'; Rec.Modify(); end;
                }
            }
        }
    }
}
page 50104 "SV Blob List"
{
    PageType = List;
    SourceTable = "SV Blob";
    SourceTableTemporary = true;
    Editable = false;
    ModifyAllowed = false;
    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No.") { }
                field(Status; Rec.Status)
                {
                    trigger OnDrillDown() begin end;
                }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Store) { trigger OnAction() begin Rec.Status := 'x'; Rec.Modify(); end; }
        }
    }
    trigger OnOpenPage() begin Rec."No." := 1; Rec.Insert(); end;
}
codeunit 50101 "SV Tests"
{
    Subtype = Test;
    var R: Record "SV Row"; L: Codeunit "SV Log";

    local procedure Rows(M: Text)
    var I: Integer;
    begin
        R.DeleteAll();
        for I := 1 to 3 do begin
            R."No." := I;
            R.Status := 'n' + Format(I);
            R.Insert();
        end;
        L.Start(M);
    end;

    local procedure Stored() Out: Text
    begin
        Out := ' ' + L.Take();
        if R.FindSet() then
            repeat
                Out += ' ' + Format(R."No.") + '=' + R.Status;
            until R.Next() = 0;
    end;
    /*TESTS*/
}
"#;

const RUN: &str = r#"
    local procedure Run(M: Text; Stp: Text)
    var P: TestPage "SV List"; Out: Text;
    begin
        Rows(M);
        P.OpenView();
        P.First();
        if M = 'MODIFYLAST' then begin
            P.Next();
            P.Next();
        end;
        P.Status.DrillDown();
        Out := P.No.Value() + ':' + P.Status.Value() + ' ';
        case Stp of
            'FIRST': Out += Format(P.First());
            'NEXT': Out += Format(P.Next());
            'CLOSE': P.Close();
        end;
        if Stp <> 'CLOSE' then begin
            Out += ' ' + P.No.Value() + ':' + P.Status.Value();
            P.Close();
        end;
        Error('OBS<%1>', Out + Stored());
    end;
"#;

/// The text the one test `body` ends with, and whether it carries the assumption id.
fn observed(procedures: &str, body: &str) -> (String, bool) {
    let tests = format!("{procedures}\n[Test] procedure T() {body}");
    let out = al_testkit::outcomes_and_marks_in(&FIXTURE.replace("/*TESTS*/", &tests), "SV Tests");
    assert_eq!(out.len(), 1, "{out:?}");
    let (_, outcome, marks) = &out[0];
    let Outcome::Fail(text) = outcome else {
        panic!("{outcome:?}")
    };
    (
        text.clone(),
        marks.contains(&Assumption::PageKeepsRowOfControlTrigger),
    )
}

fn drill(mode: &str, step: &str) -> (String, bool) {
    observed(RUN, &format!("begin Run('{mode}', '{step}'); end;"))
}

#[test]
fn a_move_or_close_saves_the_row_the_drill_down_changed() {
    for (mode, step, expected) in [
        ("ASSIGN", "NEXT", "OBS<1:x Yes 2:n2 TM1=x| 1=x 2=n2 3=n3>"),
        ("ASSIGN", "CLOSE", "OBS<1:x  TM1=x| 1=x 2=n2 3=n3>"),
        ("ASSIGN", "FIRST", "OBS<1:x Yes 1:x TM1=x| 1=x 2=n2 3=n3>"),
        ("MODIFY", "CLOSE", "OBS<1:x  TM1=x|TM1=x| 1=x 2=n2 3=n3>"),
    ] {
        assert_eq!(drill(mode, step), (expected.into(), true), "{mode} {step}");
    }
}

/// The expected texts are what main answers: no cell calls CurrPage.SaveRecord, writes by another variable or a
/// RecordRef, deletes the row or moves Next on the last row.
#[test]
fn an_explicit_save_or_another_writer_keeps_mains_answer_unflagged() {
    for (mode, step, expected) in [
        ("ASSIGNSAVE", "FIRST", "1:x Yes 1:x TM1=x| 1=x 2=n2 3=n3"),
        ("ASSIGNSAVE", "NEXT", "1:x Yes 2:n2 TM1=x| 1=x 2=n2 3=n3"),
        ("ASSIGNSAVE", "CLOSE", "1:x  TM1=x| 1=x 2=n2 3=n3"),
        ("MODIFYSAVE", "FIRST", "1:x Yes 1:x TM1=x|TM1=x| 1=x 2=n2 3=n3"),
        ("MODIFYSAVE", "NEXT", "1:x Yes 2:n2 TM1=x|TM1=x| 1=x 2=n2 3=n3"),
        ("MODIFYSAVE", "CLOSE", "1:x  TM1=x|TM1=x| 1=x 2=n2 3=n3"),
        ("OTHERASSIGN", "NEXT", "1:x Yes 2:n2 TM1=x| 1=x 2=n2 3=n3"),
        ("OTHERASSIGN", "CLOSE", "1:x  TM1=x| 1=x 2=n2 3=n3"),
        ("OTHERGET", "FIRST", "1:x Yes 1:x TM1=x| 1=x 2=n2 3=n3"),
        ("OTHERGET", "NEXT", "1:x Yes 2:n2 TM1=x| 1=x 2=n2 3=n3"),
        ("OTHERGET", "CLOSE", "1:x  TM1=x| 1=x 2=n2 3=n3"),
        ("RECREF", "NEXT", "1:x Yes 2:n2 TM1=x| 1=x 2=n2 3=n3"),
        ("RECREF", "CLOSE", "1:x  TM1=x| 1=x 2=n2 3=n3"),
        ("ASSIGNDELETE", "FIRST", "1:x Yes 2:n2  2=n2 3=n3"),
        ("ASSIGNDELETE", "CLOSE", "1:x   2=n2 3=n3"),
        ("MODIFYLAST", "NEXT", "3:x No 3:x TM3=x| 1=n1 2=n2 3=x"),
    ] {
        let expected = format!("OBS<{expected}>");
        assert_eq!(drill(mode, step), (expected, false), "{mode} {step}");
    }
}

#[test]
fn a_list_that_allows_no_modify_records_the_error_at_close_or_raises_it() {
    let read_only = "var P: TestPage \"SV Read Only\"; begin Rows('ASSIGN'); P.OpenView(); P.First(); P.Status.DrillDown(); \
        ClearLastError(); P.Close(); Error('OBS<%1 %2>', GetLastErrorCode(), Stored()); end;";
    assert_eq!(
        observed("", read_only),
        ("OBS<SaveAbort   1=n1 2=n2 3=n3>".into(), true)
    );
    let denied = "var P: TestPage \"SV Denied\"; begin Rows('MODIFY'); P.OpenView(); P.First(); P.Status.DrillDown(); \
        asserterror P.Close(); Error('OBS<%1>', GetLastErrorText()); end;";
    assert_eq!(
        observed("", denied),
        ("OBS<Page cannot be saved.>".into(), true)
    );
}

/// Y61ModifyDeniedSave.al:164 (G617a) is main's clean pass; a second save that runs no AL code changes nothing.
#[test]
fn a_step_that_main_answers_the_same_way_carries_no_id() {
    let first = "var P: TestPage \"SV Read Only\"; begin Rows('MODIFY'); P.OpenView(); P.First(); P.Status.DrillDown(); \
        P.First(); Error('OBS<%1>', P.Status.Value()); end;";
    assert_eq!(observed("", first), ("OBS<x>".into(), false));
    let quiet = "var Q: Record \"SV Quiet\"; P: TestPage \"SV Quiet List\"; begin Q.\"No.\" := 1; Q.Insert(); P.OpenView(); \
        P.First(); P.Status.DrillDown(); P.Close(); Q.Get(1); Error('OBS<%1>', Q.Status); end;";
    assert_eq!(observed("", quiet), ("OBS<x>".into(), false));
}

/// A Blob field no stream wrote is no change: neither a drill-down that does nothing nor an action that stores the row
/// leaves a save behind.
#[test]
fn a_table_with_an_unwritten_blob_has_nothing_left_to_save() {
    let nothing = "var P: TestPage \"SV Blob List\"; begin P.OpenView(); P.First(); P.Status.DrillDown(); P.Close(); \
        Error('OBS<closed>'); end;";
    assert_eq!(observed("", nothing), ("OBS<closed>".into(), true));
    let action = "var P: TestPage \"SV Blob List\"; begin P.OpenView(); P.First(); P.Store.Invoke(); \
        Error('OBS<%1 %2>', P.First(), P.Status.Value()); end;";
    assert_eq!(observed("", action), ("OBS<Yes x>".into(), true));
}
