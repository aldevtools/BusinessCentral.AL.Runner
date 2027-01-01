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
    InsertAllowed = false;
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
    observed_with("", procedures, body)
}

/// [`observed`] with more `objects` beside the fixture.
fn observed_with(objects: &str, procedures: &str, body: &str) -> (String, bool) {
    let tests = format!("{procedures}\n[Test] procedure T() {body}");
    let source = format!("{}{objects}", FIXTURE.replace("/*TESTS*/", &tests));
    let out = al_testkit::outcomes_and_marks_in(&source, "SV Tests");
    assert_eq!(out.len(), 1, "{out:?}");
    let (_, outcome, marks) = &out[0];
    let Outcome::Fail(text) = outcome else {
        panic!("{outcome:?}")
    };
    (text.clone(), marks.contains(&Assumption::PageKeepsRowOfControlTrigger))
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
/// RecordRef or deletes the row.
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
    ] {
        let expected = format!("OBS<{expected}>");
        assert_eq!(drill(mode, step), (expected, false), "{mode} {step}");
    }
}

/// Cells I_L01_ModifyLastRow_Next and LS_Edge_Next: Next on the last row answers No, and Close saves the row again.
#[test]
fn next_on_the_last_row_keeps_the_changed_row_for_close() {
    let expected = "OBS<3:x No 3:x TM3=x|TM3=x| 1=n1 2=n2 3=x>";
    assert_eq!(drill("MODIFYLAST", "NEXT"), (expected.into(), true));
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
    assert_eq!(observed("", denied), ("OBS<Page cannot be saved.>".into(), true));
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

/// Nothing is read by First on the first row when the trigger stored the row, or by a Next or Previous that finds no
/// row, on the runner without the rule either: the same answer, no id until a later step differs.
#[test]
fn a_step_that_reads_nothing_new_carries_no_id() {
    let denied = "var P: TestPage \"SV Denied\"; begin Rows('MODIFY'); P.OpenView(); P.First(); P.Status.DrillDown(); \
        Error('OBS<%1 %2>', P.First(), P.Status.Value()); end;";
    assert_eq!(observed("", denied), ("OBS<Yes x>".into(), false));
    for (mode, first, step) in [
        ("ASSIGN", "Last", "Next"),
        ("ASSIGN", "First", "Previous"),
        ("MODIFY", "Last", "Next"),
    ] {
        let edge = format!(
            "var P: TestPage \"SV List\"; begin Rows('{mode}'); P.OpenView(); P.{first}(); P.Status.DrillDown(); \
             Error('OBS<%1 %2>', P.{step}(), P.Status.Value()); end;"
        );
        assert_eq!(observed("", &edge), ("OBS<No x>".into(), false), "{mode} {step}");
    }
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

/// A page over three temporary rows whose drill-down does what the mode says; OnClosePage logs the rows.
fn temporary_page(page_type: &str, table: &str, properties: &str, extra: &str) -> String {
    let (open, close) = match page_type {
        "List" => ("repeater(R) {", "}"),
        _ => ("", ""),
    };
    format!(
        r#"
page 50110 "SV P"
{{
    PageType = {page_type}; SourceTable = "{table}"; SourceTableTemporary = true; {properties}
    layout {{ area(Content) {{ {open}
        field(No; Rec."No.") {{ }}
        field(Status; Rec.Status)
        {{
            trigger OnDrillDown()
            var Other: Record "{table}" temporary; L: Codeunit "SV Log";
            begin
                Other.Copy(Rec, true);
                case L.Mode() of
                    'ASSIGN': Rec.Status := 'x';
                    'MODIFY': begin Rec.Status := 'x'; Rec.Modify(true); end;
                    'SAVE': begin Rec.Status := 'x'; CurrPage.SaveRecord(); end;
                    'MODIFYSAVE': begin Rec.Status := 'x'; Rec.Modify(true); CurrPage.SaveRecord(); end;
                    'OTHERASSIGN': begin Other.Get(Rec."No."); Other.Status := 'o'; Other.Modify(true); Rec.Status := 'x'; end;
                    'OTHERGET': begin Other.Get(Rec."No."); Other.Status := 'o'; Other.Modify(true); Rec.Get(Rec."No."); end;
                    'ASSIGNDELETE': begin Rec.Status := 'x'; Rec.Delete(); end;
                end;
            end;
        }}
    {close} }} }}
    trigger OnOpenPage() var I: Integer;
    begin
        for I := 1 to 3 do begin Rec."No." := I; Rec.Status := 'n' + Format(I); Rec.Insert(); end;
        Rec.FindFirst();
    end;
    trigger OnAfterGetRecord() begin end;
    trigger OnClosePage() var T: Record "{table}" temporary; L: Codeunit "SV Log"; O: Text;
    begin
        T.Copy(Rec, true);
        T.Reset();
        if T.FindSet() then repeat O += Format(T."No.") + '=' + T.Status + ' '; until T.Next() = 0;
        L.Add(O);
    end;
}}
{extra}
"#
    )
}

const GO: &str = r#"
    local procedure Go(M: Text; Steps: Text)
    var P: TestPage "SV P"; S: Text; Out: Text; K: Integer;
    begin
        ClearLastError();
        L.Start(M);
        P.OpenView();
        foreach S in Steps.Split(' ') do
            case S of
                'OPEN': P.OpenView();
                'DD': P.Status.DrillDown();
                'SHOW': Out += P.No.Value() + ':' + P.Status.Value() + ' ';
                'FIRST': Out += Format(P.First()) + ' ';
                'NEXT': Out += Format(P.Next()) + ' ';
                'PREV': Out += Format(P.Previous()) + ' ';
                'LAST': Out += Format(P.Last()) + ' ';
                'CLOSE': P.Close();
                'RAISE': begin asserterror P.Close(); Out += GetLastErrorText() + ' '; end;
                'ERR': Out += GetLastErrorCode() + ' ';
                'OK': P.OK().Invoke();
                'EDIT': P.Edit().Invoke();
                'NEW': P.New();
                'KEY': P.Filter.SetCurrentKey("No.");
                'GF': Out += '<' + P.Filter.GetFilter("No.") + '> ';
                'VC': Out += Format(P.ValidationErrorCount()) + ' ';
                'GE': Out += '<' + P.GetValidationError() + '> ';
                'FVC': Out += Format(P.Status.ValidationErrorCount()) + ' ';
                else begin Evaluate(K, S.Substring(2)); Out += Format(P.GoToKey(K)) + ' '; end;
            end;
        Error('OBS<%1/ %2>', Out, L.Take());
    end;
"#;

/// The steps `steps` in mode `mode` on [`temporary_page`] `page` end with `expected`, under the assumption id.
fn steps_end_with(page: &str, mode: &str, steps: &str, expected: &str) {
    let seen = observed_with(page, GO, &format!("begin Go('{mode}', '{steps}'); end;"));
    assert_eq!(seen, (format!("OBS<{expected}>"), true), "{mode} {steps}\n{page}");
}

const RECORDS: [(&str, &str, &str); 3] = [
    ("MODIFY", "DD CLOSE ERR", "SaveAbort / TM1=x|1=x 2=n2 3=n3 |"),
    ("ASSIGN", "DD CLOSE ERR", "SaveAbort / 1=n1 2=n2 3=n3 |"),
    ("ASSIGN", "DD NEXT CLOSE", "Yes / 1=n1 2=n2 3=n3 |"),
];
const REFUSES: [(&str, &str, &str); 3] = [
    ("MODIFY", "DD RAISE", "Page cannot be saved. / TM1=x|"),
    ("ASSIGN", "DD RAISE", "Page cannot be saved. / "),
    ("ASSIGN", "DD NEXT ERR SHOW CLOSE", "No SaveAbort 1:x / "),
];

/// Cells LEmXD, LEmXX, NmXD, NmXX, CEmXD, CNmXD, CEmXX, CNmXX (record) and LEmID, LEmIX, NmID, NmIX, CNmID, CEmID, CEmIX, CNmIX
/// (refuse).
#[test]
fn insert_allowed_decides_what_a_page_without_modify_does() {
    let all = "Editable = false; InsertAllowed = false; ModifyAllowed = false; DeleteAllowed = false;";
    for (page_type, properties, cells) in [
        ("List", "ModifyAllowed = false; InsertAllowed = false;", RECORDS),
        (
            "List",
            "Editable = false; ModifyAllowed = false; InsertAllowed = false;",
            RECORDS,
        ),
        ("List", all, RECORDS),
        ("Card", all, RECORDS),
        ("Card", "ModifyAllowed = false; InsertAllowed = false;", RECORDS),
        (
            "Card",
            "Editable = false; ModifyAllowed = false; InsertAllowed = false;",
            RECORDS,
        ),
        (
            "Card",
            "ModifyAllowed = false; InsertAllowed = false; DeleteAllowed = false;",
            RECORDS,
        ),
        ("Card", "ModifyAllowed = false; DeleteAllowed = false;", REFUSES),
        (
            "Card",
            "Editable = false; ModifyAllowed = false; DeleteAllowed = false;",
            REFUSES,
        ),
        ("List", "ModifyAllowed = false; DeleteAllowed = false;", REFUSES),
        ("List", "Editable = false; ModifyAllowed = false;", REFUSES),
        ("Card", "ModifyAllowed = false;", REFUSES),
        ("Card", "Editable = false; ModifyAllowed = false;", REFUSES),
    ] {
        for (mode, steps, expected) in cells {
            // Without the held row a card that records at Close moves on the same way.
            if page_type == "Card" && cells == RECORDS && steps.contains("NEXT") {
                continue;
            }
            steps_end_with(
                &temporary_page(page_type, "SV Row", properties, ""),
                mode,
                steps,
                expected,
            );
        }
    }
}

/// Cells NmXX_M_NextBack, NmXX_S_NextBack.
#[test]
fn a_list_that_records_at_close_shows_the_change_again_on_its_row() {
    let page = temporary_page(
        "List",
        "SV Row",
        "Editable = false; ModifyAllowed = false; InsertAllowed = false;",
        "",
    );
    steps_end_with(
        &page,
        "ASSIGN",
        "DD NEXT K1 SHOW CLOSE ERR",
        "Yes Yes 1:x SaveAbort / 1=n1 2=n2 3=n3 |",
    );
    steps_end_with(
        &page,
        "MODIFY",
        "DD NEXT K1 SHOW CLOSE ERR",
        "Yes Yes 1:x SaveAbort / TM1=x|1=x 2=n2 3=n3 |",
    );
}

/// Cells MayListID, MayCardID, MayListXX: ModifyAllowed = true saves, whatever Editable says.
#[test]
fn a_page_that_is_only_not_editable_saves_the_changed_row() {
    for page_type in ["List", "Card"] {
        let page = temporary_page(page_type, "SV Row", "Editable = false;", "");
        steps_end_with(&page, "ASSIGN", "DD NEXT CLOSE", "Yes / TM1=x|1=x 2=n2 3=n3 |");
        steps_end_with(&page, "MODIFY", "DD CLOSE", "/ TM1=x|TM1=x|1=x 2=n2 3=n3 |");
    }
}

/// Cells I_L01_OtherAssign, I_L01_OtherGet, I_L01_SR, I_L01_MR, I_L01_AssignDelete.
#[test]
fn a_temporary_list_holds_the_row_whoever_stored_it() {
    let page = temporary_page("List", "SV Row", "", "");
    for (mode, steps, expected) in [
        ("OTHERASSIGN", "DD CLOSE", "/ TM1=o|TM1=x|1=x 2=n2 3=n3 |"),
        ("OTHERASSIGN", "DD NEXT CLOSE", "Yes / TM1=o|TM1=x|1=x 2=n2 3=n3 |"),
        ("OTHERGET", "DD CLOSE", "/ TM1=o|TM1=o|1=o 2=n2 3=n3 |"),
        (
            "OTHERGET",
            "DD FIRST SHOW CLOSE",
            "Yes 1:o / TM1=o|TM1=o|1=o 2=n2 3=n3 |",
        ),
        ("SAVE", "DD FIRST SHOW CLOSE", "Yes 1:x / TM1=x|1=x 2=n2 3=n3 |"),
        (
            "MODIFYSAVE",
            "DD FIRST SHOW CLOSE",
            "Yes 1:x / TM1=x|TM1=x|1=x 2=n2 3=n3 |",
        ),
        ("ASSIGNDELETE", "DD FIRST SHOW CLOSE", "Yes 1:x / 2=n2 3=n3 |"),
    ] {
        steps_end_with(&page, mode, steps, expected);
    }
}

/// Cells H3_X1L, H3_X2L, H3_X3L and the cards: a modify trigger of a table extension runs again.
#[test]
fn the_second_save_runs_the_modify_trigger_of_a_table_extension() {
    for name in ["OnBeforeModify", "OnModify", "OnAfterModify"] {
        let extension = format!(
            "tableextension 50110 \"SV X\" extends \"SV Quiet\" {{ trigger {name}() var L: Codeunit \"SV Log\"; \
             begin L.Add('X=' + Status); end; }}"
        );
        for page_type in ["List", "Card"] {
            let page = temporary_page(page_type, "SV Quiet", "", &extension);
            steps_end_with(&page, "MODIFY", "DD CLOSE", "/ X=x|X=x|1=x 2=n2 3=n3 |");
        }
    }
}

/// Cell I_L12_NoOnModify_NextPrev.
#[test]
fn a_list_shows_the_value_it_saved_when_it_comes_back() {
    let page = temporary_page("List", "SV Quiet", "", "");
    steps_end_with(
        &page,
        "ASSIGN",
        "DD NEXT PREV SHOW CLOSE",
        "Yes Yes 1:x / 1=x 2=n2 3=n3 |",
    );
}

/// Cells H4_C01_{M,S}_Mid_KeySame, _Mid_KeyOther, _Edge_KeyMissing.
#[test]
fn a_card_saves_the_changed_row_before_any_go_to_key() {
    let page = temporary_page("Card", "SV Row", "", "");
    for (mode, stored) in [("ASSIGN", "TM2=x|"), ("MODIFY", "TM2=x|TM2=x|")] {
        for (key, shown) in [("K2", "Yes 2:x"), ("K3", "Yes 3:n3"), ("K9", "No 2:x")] {
            steps_end_with(
                &page,
                mode,
                &format!("K2 DD {key} SHOW CLOSE"),
                &format!("Yes {shown} / {stored}1=n1 2=x 3=n3 |"),
            );
        }
    }
}

/// Cells H6_L09_Held_KeyOther, H6_L09_Refused_KeyOther.
#[test]
fn a_list_that_refuses_the_save_does_not_go_to_another_key() {
    let page = temporary_page("List", "SV Row", "ModifyAllowed = false;", "");
    steps_end_with(&page, "MODIFY", "DD K2 ERR SHOW CLOSE", "No SaveAbort 1:x / TM1=x|");
    steps_end_with(&page, "MODIFY", "DD NEXT K2 SHOW CLOSE", "No No 1:x / TM1=x|");
}

/// Cells LR_Mid_*, CR_Mid_*, LNmID_M_MidRefused_*, CNmID_M_MidRefused_*, H6_L09_Refused_First.
#[test]
fn a_page_that_refuses_the_save_stays_at_every_move() {
    for (page_type, to_second_row, first) in [("List", "NEXT", "No"), ("Card", "K2", "Yes")] {
        let page = temporary_page(page_type, "SV Row", "ModifyAllowed = false;", "");
        for (step, answer) in [
            ("FIRST", first),
            ("LAST", "Yes"),
            ("PREV", "No"),
            ("K2", "Yes"),
            ("K3", "No"),
        ] {
            let direct = format!("{to_second_row} DD {step} ERR SHOW CLOSE");
            steps_end_with(
                &page,
                "MODIFY",
                &direct,
                &format!("Yes {answer} SaveAbort 2:x / TM2=x|"),
            );
            let after = format!("{to_second_row} DD NEXT {step} SHOW CLOSE");
            steps_end_with(&page, "MODIFY", &after, &format!("Yes No {answer} 2:x / TM2=x|"));
        }
    }
    let list = temporary_page("List", "SV Row", "ModifyAllowed = false;", "");
    steps_end_with(&list, "MODIFY", "DD NEXT FIRST SHOW CLOSE", "No Yes 1:x / TM1=x|");
}

/// Cells H6_L09_Held_Action, H6_L09_Refused_Action, CR_Held_X, CR_Held_FILX, CR_Refused_SV: the action does not run, the
/// filter is not set, a typed value is dropped at Close. The action is on the page itself, as in the cells: a page that calls
/// CurrPage.SaveRecord and has an extension does not freeze (`freeze_measured`).
#[test]
fn a_page_that_refuses_the_save_skips_an_action_and_a_filter() {
    let action = "actions { area(Processing) { action(Act) { trigger OnAction() var L: Codeunit \"SV Log\"; \
        begin L.Add('ACT'); end; } } } trigger OnOpenPage()";
    for page_type in ["List", "Card"] {
        let page = temporary_page(page_type, "SV Row", "ModifyAllowed = false;", "");
        let page = page.replacen("trigger OnOpenPage()", action, 1);
        for step in ["P.Act.Invoke();", "P.Filter.SetFilter(\"No.\", '2..3');"] {
            let body = format!(
                "var P: TestPage \"SV P\"; begin ClearLastError(); L.Start('MODIFY'); P.OpenView(); P.Status.DrillDown(); {step} \
                 P.Status.SetValue('typed'); P.Close(); Error('OBS<%1 %2>', GetLastErrorCode(), L.Take()); end;"
            );
            let seen = observed_with(&page, "", &body);
            assert_eq!(seen, ("OBS<SaveAbort TM1=x|>".into(), true), "{page_type} {step}");
        }
    }
}

/// Cells LS_Edge_Next, LS_Edge_Last, LS_Edge_Prev, LX_Edge_Next, CX_Edge_Next, LR_Edge_Prev, LNmID_M_LastRow_Next: a move that
/// finds no row that way asks for no save, and Close still decides.
#[test]
fn a_move_that_finds_no_row_keeps_the_changed_row() {
    let records = "ModifyAllowed = false; InsertAllowed = false;";
    let refuses = "ModifyAllowed = false;";
    for (page_type, properties, steps, expected) in [
        ("List", "", "LAST DD NEXT CLOSE", "Yes No / TM3=x|TM3=x|1=n1 2=n2 3=x |"),
        (
            "List",
            "",
            "LAST DD SHOW LAST SHOW CLOSE",
            "Yes 3:x Yes 3:x / TM3=x|TM3=x|1=n1 2=n2 3=x |",
        ),
        ("List", "", "DD PREV CLOSE", "No / TM1=x|TM1=x|1=x 2=n2 3=n3 |"),
        (
            "List",
            records,
            "LAST DD NEXT CLOSE ERR",
            "Yes No SaveAbort / TM3=x|1=n1 2=n2 3=x |",
        ),
        (
            "Card",
            records,
            "K3 DD NEXT CLOSE ERR",
            "Yes No SaveAbort / TM3=x|1=n1 2=n2 3=x |",
        ),
        ("List", refuses, "DD PREV RAISE", "No Page cannot be saved. / TM1=x|"),
        (
            "List",
            refuses,
            "LAST DD NEXT RAISE",
            "Yes No Page cannot be saved. / TM3=x|",
        ),
    ] {
        steps_end_with(
            &temporary_page(page_type, "SV Row", properties, ""),
            "MODIFY",
            steps,
            expected,
        );
    }
}

/// Last of a Card on its last row, corpus PR 3177 CrMoveTests.al. After `Last()` it answers No and asks for no save
/// (CS_Edge_Last_LL, CX_Edge_Last_LL, CR_Edge_Last_LL); after GoToKey or Next it is a move like any other (CS_Edge_Last,
/// CX_Edge_Last_K3, CX_Edge_Last_NN).
#[test]
fn last_of_a_card_asks_for_a_save_unless_last_reached_the_row() {
    let records = "ModifyAllowed = false; InsertAllowed = false;";
    let refuses = "ModifyAllowed = false;";
    let saved = "TM3=x|TM3=x|1=n1 2=n2 3=x |";
    let once = "TM3=x|1=n1 2=n2 3=x |";
    for (properties, steps, expected) in [
        ("", "LAST DD LAST SHOW CLOSE", format!("Yes No 3:x / {saved}")),
        ("", "K3 DD LAST SHOW CLOSE", format!("Yes Yes 3:x / {saved}")),
        ("", "NEXT NEXT DD LAST SHOW CLOSE", format!("Yes Yes Yes 3:x / {saved}")),
        (
            records,
            "LAST DD LAST SHOW CLOSE ERR",
            format!("Yes No 3:x SaveAbort / {once}"),
        ),
        (
            refuses,
            "LAST DD LAST ERR SHOW RAISE",
            "Yes No  3:x Page cannot be saved. / TM3=x|".into(),
        ),
        (
            refuses,
            "K3 DD LAST ERR SHOW CLOSE",
            "Yes Yes SaveAbort 3:x / TM3=x|".into(),
        ),
        // A read between Last() and the drill-down changes nothing (CR_Rd_VC).
        (
            refuses,
            "LAST VC DD LAST SHOW RAISE",
            "Yes 0 No 3:x Page cannot be saved. / TM3=x|".into(),
        ),
    ] {
        let page = temporary_page("Card", "SV Row", properties, "");
        steps_end_with(&page, "MODIFY", steps, &expected);
    }
    // Nothing differs from the page without the held row, so no id.
    let page = temporary_page("Card", "SV Row", records, "");
    for (steps, answers) in [("K3", "Yes"), ("NEXT NEXT", "Yes Yes")] {
        let seen = observed_with(
            &page,
            GO,
            &format!("begin Go('MODIFY', '{steps} DD LAST SHOW CLOSE ERR'); end;"),
        );
        assert_eq!(seen, (format!("OBS<{answers} Yes 3:x  / {once}>"), false), "{steps}");
    }
}

/// No cell reaches the last row another way: Last then does what the page does without the held row.
#[test]
fn last_of_a_card_that_reached_the_row_another_way_keeps_mains_answer() {
    for properties in ["", "ModifyAllowed = false;"] {
        let page = temporary_page("Card", "SV Row", properties, "");
        for (steps, answers) in [("LAST NEXT", "Yes No"), ("K3 NEXT", "Yes No")] {
            let seen = observed_with(
                &page,
                GO,
                &format!("begin Go('MODIFY', '{steps} DD LAST SHOW CLOSE'); end;"),
            );
            let expected = format!("OBS<{answers} Yes 3:x / TM3=x|1=n1 2=n2 3=x |>");
            assert_eq!(seen, (expected, false), "{properties} {steps}");
        }
    }
}

/// Cells {LR,CR}_Ref_OK, _Ref_OKOpen, _Ref_New and _Ref_Key: the page stays open on its row and OnClosePage never runs.
#[test]
fn after_a_refused_move_ok_new_and_a_sort_key_do_nothing() {
    for page_type in ["List", "Card"] {
        let page = temporary_page(page_type, "SV Row", "ModifyAllowed = false;", "");
        for step in ["OK", "NEW", "KEY"] {
            steps_end_with(
                &page,
                "MODIFY",
                &format!("DD NEXT {step} SHOW NEXT SHOW CLOSE"),
                "No 1:x No 1:x / TM1=x|",
            );
        }
    }
}

/// [`GO`] with the steps that look for a row, an action and FindPreviousField.
fn go_searching() -> String {
    let steps = r#"
                'VIEW': P.View().Invoke();
                'ROW': begin Rw."No." := 3; Out += Format(P.GoToRecord(Rw)) + ' '; end;
                'FIND2': Out += Format(P.FindFirstField(P.No, 2)) + ' ';
                'FINDX': Out += Format(P.FindFirstField(P.Status, 'x')) + ' ';
                'AGAIN3': Out += Format(P.FindNextField(P.No, 3)) + ' ';
                'BACK1': Out += Format(P.FindPreviousField(P.No, 1)) + ' ';
                'OK': P"#;
    GO.replace("K: Integer;", "K: Integer; Rw: Record \"SV Row\";")
        .replace("\n                'OK': P", steps)
}

/// Every step after the refusal answers from the held row and leaves it (corpus PR 3198: cells GR3, GK1, GK3, FF2, FFC, FN3, FL23,
/// VIEW, and `Last_NextEnd`, of the pages LRN and CRN).
#[test]
fn after_a_refused_move_every_search_stays_on_the_changed_row() {
    let go = go_searching();
    for page_type in ["List", "Card"] {
        let page = temporary_page(page_type, "SV Row", "ModifyAllowed = false;", "");
        for (step, answer) in [
            ("ROW", "No "),
            ("K1", "Yes "),
            ("K3", "No "),
            ("FIND2", "No "),
            ("FINDX", "Yes "),
            ("AGAIN3", "No "),
            ("BACK1", "No "),
            ("VIEW", ""),
        ] {
            if step == "VIEW" && page_type == "List" {
                continue;
            }
            let body = format!("begin Go('MODIFY', 'DD NEXT {step} SHOW NEXT SHOW CLOSE'); end;");
            let expected = format!("OBS<No {answer}1:x No 1:x / TM1=x|>");
            assert_eq!(observed_with(&page, &go, &body), (expected, true), "{page_type} {step}");
        }
    }
    let card = temporary_page("Card", "SV Row", "ModifyAllowed = false;", "");
    steps_end_with(
        &card,
        "MODIFY",
        "LAST DD NEXT LAST SHOW CLOSE",
        "Yes No No 3:x / TM3=x|",
    );
}

/// Corpus PR 3224, cells {LR,CR}_{DM,DU,ASC}_{Next,Close}: a drill-down that changes the row again and Filter.Ascending(false)
/// leave the refused state, so Next stays and Close runs no OnClosePage, also with OnAfterGetRecord (corpus PR 3224, cells
/// AfterGetRecord_*).
///
/// CurrPage.SaveRecord and OnModifyRecord on a Card are measured by the 330 cells there.
#[test]
fn after_a_refused_move_a_second_change_and_a_sort_order_leave_the_page_refused() {
    let go = GO.replace(
        "'OPEN': P.OpenView();",
        "'TOASSIGN': L.Start('ASSIGN'); 'TOMODIFY': L.Start('MODIFY'); 'ASC': P.Filter.Ascending(false);",
    );
    for page_type in ["List", "Card"] {
        let reads = temporary_page(page_type, "SV Row", "ModifyAllowed = false;", "")
            .replace("'ASSIGN': Rec.Status := 'x';", "'ASSIGN': Rec.Status += 'x';");
        // Without OnAfterGetRecord and without CurrPage.SaveRecord, as the pages of the cells (`freeze_measured`).
        let page = reads
            .replace("trigger OnAfterGetRecord() begin end;", "")
            .replace("CurrPage.SaveRecord();", "");
        for (page, mode, steps, expected) in [
            (&page, "MODIFY", "DD NEXT TOASSIGN DD NEXT SHOW CLOSE", "No No 1:xx / "),
            (
                &page,
                "MODIFY",
                "DD NEXT TOASSIGN DD DD NEXT SHOW CLOSE",
                "No No 1:xxx / ",
            ),
            (
                &page,
                "ASSIGN",
                "DD NEXT TOMODIFY DD NEXT SHOW CLOSE",
                "No No 1:x / TM1=x|",
            ),
            (&page, "MODIFY", "DD NEXT ASC SHOW NEXT CLOSE", "No 1:x No / TM1=x|"),
            (&reads, "ASSIGN", "DD NEXT TOMODIFY DD CLOSE", "No / TM1=x|"),
        ] {
            let seen = observed_with(page, &go, &format!("begin Go('{mode}', '{steps}'); end;"));
            assert_eq!(seen, (format!("OBS<{expected}>"), true), "{page_type} {mode} {steps}");
        }
    }
}

/// BC crashes at Edit, and at View of a List (corpus PR 3198, pages LR, CR and LRN), so no answer is pinned past that step:
/// the step runs and the page stays frozen.
#[test]
fn after_a_refused_move_edit_or_view_leaves_the_page_frozen() {
    for (page_type, step) in [("Card", "EDIT"), ("List", "VIEW")] {
        let page = temporary_page(page_type, "SV Row", "ModifyAllowed = false;", "");
        let body = format!("begin Go('MODIFY', 'DD NEXT {step} NEXT SHOW CLOSE'); end;");
        let expected = "OBS<No No 1:x / TM1=x|>".to_string();
        assert_eq!(observed_with(&page, &go_searching(), &body), (expected, true), "{step}");
    }
}

/// A page that only records its error at Close answers as main does until the test reads that error ([`RECORDS`] reads it);
/// a List whose drill-down assigned the row runs only because the row is held.
#[test]
fn a_close_that_records_an_error_nobody_reads_needs_no_assumption() {
    for (page_type, mode, stored, flagged) in [
        ("Card", "MODIFY", "TM1=x|1=x 2=n2 3=n3 |", false),
        ("Card", "ASSIGN", "1=n1 2=n2 3=n3 |", false),
        ("List", "MODIFY", "TM1=x|1=x 2=n2 3=n3 |", false),
        ("List", "ASSIGN", "1=n1 2=n2 3=n3 |", true),
    ] {
        let page = temporary_page(page_type, "SV Row", "ModifyAllowed = false; InsertAllowed = false;", "");
        let seen = observed_with(&page, GO, &format!("begin Go('{mode}', 'DD CLOSE'); end;"));
        assert_eq!(seen, (format!("OBS</ {stored}>"), flagged), "{page_type} {mode}");
    }
}

/// Cells {LS,LR,LX,CS,CR,CX}_Rd_{GF,VC,GE,FVC}: Close does what it does without the read.
#[test]
fn a_read_of_a_filter_or_a_validation_error_keeps_the_changed_row() {
    let stored = "TM1=x|1=x 2=n2 3=n3 |";
    for page_type in ["List", "Card"] {
        for (properties, close, expected) in [
            ("", "CLOSE", format!("/ TM1=x|{stored}")),
            (
                "ModifyAllowed = false;",
                "RAISE",
                "Page cannot be saved. / TM1=x|".into(),
            ),
            (
                "ModifyAllowed = false; InsertAllowed = false;",
                "CLOSE ERR",
                format!("SaveAbort / {stored}"),
            ),
        ] {
            let page = temporary_page(page_type, "SV Row", properties, "");
            for (read, answer) in [("GF", "<>"), ("VC", "0"), ("GE", "<>"), ("FVC", "0")] {
                steps_end_with(
                    &page,
                    "MODIFY",
                    &format!("DD {read} {close}"),
                    &format!("{answer} {expected}"),
                );
            }
        }
    }
}

/// Cells TS_Assign_Next, TS_Assign_Last,TS_Assign_Prev, TX_Assign_Next, TX_Assign_Last, TX_Assign_Prev, CX_Assign_EdgeNext,
/// CX_Assign_Prev, CX_Assign_Last, CX_Edge_Prev, CX_Edge_Last: a row only assigned is held like a stored one, and Last of a card
/// that records answers No.
#[test]
fn a_move_that_finds_no_row_keeps_an_assigned_row_too() {
    let records = "ModifyAllowed = false; InsertAllowed = false;";
    let changed = "TM3=x|1=n1 2=n2 3=x |";
    let as_was = "1=n1 2=n2 3=n3 |";
    for (page_type, properties, mode, steps, expected) in [
        (
            "List",
            "",
            "ASSIGN",
            "LAST DD NEXT SHOW CLOSE",
            format!("Yes No 3:x / {changed}"),
        ),
        (
            "List",
            "",
            "ASSIGN",
            "LAST DD LAST SHOW CLOSE",
            format!("Yes Yes 3:x / {changed}"),
        ),
        (
            "List",
            "",
            "ASSIGN",
            "DD PREV SHOW CLOSE",
            "No 1:x / TM1=x|1=x 2=n2 3=n3 |".into(),
        ),
        (
            "List",
            records,
            "ASSIGN",
            "LAST DD NEXT SHOW CLOSE ERR",
            format!("Yes No 3:x SaveAbort / {as_was}"),
        ),
        (
            "List",
            records,
            "ASSIGN",
            "LAST DD LAST SHOW CLOSE ERR",
            format!("Yes Yes 3:x SaveAbort / {as_was}"),
        ),
        (
            "List",
            records,
            "ASSIGN",
            "DD PREV SHOW CLOSE ERR",
            format!("No 1:x SaveAbort / {as_was}"),
        ),
        (
            "Card",
            records,
            "ASSIGN",
            "LAST DD NEXT SHOW CLOSE ERR",
            format!("Yes No 3:x SaveAbort / {as_was}"),
        ),
        (
            "Card",
            records,
            "ASSIGN",
            "LAST DD LAST SHOW CLOSE ERR",
            format!("Yes No 3:x SaveAbort / {as_was}"),
        ),
        (
            "Card",
            records,
            "ASSIGN",
            "DD PREV SHOW CLOSE ERR",
            format!("No 1:x SaveAbort / {as_was}"),
        ),
        (
            "Card",
            records,
            "MODIFY",
            "LAST DD LAST SHOW CLOSE ERR",
            format!("Yes No 3:x SaveAbort / {changed}"),
        ),
        (
            "Card",
            records,
            "MODIFY",
            "DD PREV SHOW CLOSE ERR",
            "No 1:x SaveAbort / TM1=x|1=x 2=n2 3=n3 |".into(),
        ),
    ] {
        steps_end_with(
            &temporary_page(page_type, "SV Row", properties, ""),
            mode,
            steps,
            &expected,
        );
    }
}

/// Cells EL_K2_DD_Next, EL_K2_DA_Next, EL_K2_D0_Next, H5_L07_View_Close, H5_L09_DeniedFilter_Next: a drill-down right after
/// GoToKey moved a list whose OnAfterGetRecord is empty runs on the row GoToKey read.
#[test]
fn a_drill_down_right_after_go_to_key_moved_a_list_runs() {
    for (properties, mode, steps, expected) in [
        (
            "",
            "MODIFY",
            "K2 DD NEXT SHOW CLOSE",
            "Yes Yes 3:n3 / TM2=x|TM2=x|1=n1 2=x 3=n3 |",
        ),
        (
            "",
            "ASSIGN",
            "K2 DD NEXT SHOW CLOSE",
            "Yes Yes 3:n3 / TM2=x|1=n1 2=x 3=n3 |",
        ),
        (
            "",
            "NOTHING",
            "K2 DD NEXT SHOW CLOSE",
            "Yes Yes 3:n3 / 1=n1 2=n2 3=n3 |",
        ),
        (
            "ModifyAllowed = false;",
            "MODIFY",
            "K2 DD NEXT ERR SHOW CLOSE",
            "Yes No SaveAbort 2:x / TM2=x|",
        ),
    ] {
        steps_end_with(&temporary_page("List", "SV Row", properties, ""), mode, steps, expected);
    }
}

/// Cells QR_Next, QR_Close, QR_Mid_First: a card that refuses the save refuses it also over a table whose Modify runs no code.
#[test]
fn a_card_that_refuses_the_save_does_so_without_modify_code() {
    let page = temporary_page("Card", "SV Quiet", "ModifyAllowed = false;", "");
    steps_end_with(&page, "MODIFY", "DD NEXT ERR SHOW CLOSE", "No SaveAbort 1:x / ");
}

/// Cells LS_Held_X, LS_Held_FILX, CS_Held_X, CS_Held_FILX (stored before the step), LX_Held_X, CX_Held_X (recorded, skipped)
/// and LX_Held_SV, CX_Held_SV (typed value dropped, recorded at Close).
#[test]
fn a_held_row_is_saved_or_recorded_at_an_action_a_filter_and_a_typed_value() {
    let action = "pageextension 50111 \"SV PX\" extends \"SV P\" { actions { addlast(Processing) { action(Act) { \
        trigger OnAction() var L: Codeunit \"SV Log\"; begin L.Add('ACT'); end; } } } }";
    let records = "ModifyAllowed = false; InsertAllowed = false;";
    for page_type in ["List", "Card"] {
        for (properties, step, expected) in [
            ("", "P.Act.Invoke();", "OBS< 1:x TM1=x|TM1=x|ACT|1=x 2=n2 3=n3 |>"),
            (
                "",
                "P.Filter.SetFilter(\"No.\", '2..3');",
                "OBS< 2:n2 TM1=x|TM1=x|1=x 2=n2 3=n3 |>",
            ),
            (records, "P.Act.Invoke();", "OBS<SaveAbort 1:x TM1=x|1=x 2=n2 3=n3 |>"),
            (
                records,
                "P.Status.SetValue('typed');",
                "OBS<SaveAbort 1:typed TM1=x|1=x 2=n2 3=n3 |>",
            ),
        ] {
            let page = temporary_page(page_type, "SV Row", properties, action);
            let body = format!(
                "var P: TestPage \"SV P\"; S: Text; begin ClearLastError(); L.Start('MODIFY'); P.OpenView(); P.Status.DrillDown(); {step} \
                 S := P.No.Value() + ':' + P.Status.Value(); P.Close(); Error('OBS<%1 %2 %3>', GetLastErrorCode(), S, L.Take()); end;"
            );
            let seen = observed_with(&page, "", &body);
            assert_eq!(seen, (expected.to_string(), true), "{page_type} {properties} {step}");
        }
    }
}

/// Cells TS_Assign_X, TS_Assign_FILX, CS_Assign_X, CS_Assign_FILX (stored before the step), TX_Assign_X_Next, CX_Assign_X
/// (recorded, skipped), TX_Assign_FILX, CX_Assign_FILX (dropped without an error), TX_Assign_SV, CX_Assign_SV.
#[test]
fn an_assigned_row_is_saved_recorded_or_dropped_at_an_action_a_filter_and_a_typed_value() {
    let action = "pageextension 50111 \"SV PX\" extends \"SV P\" { actions { addlast(Processing) { action(Act) { \
        trigger OnAction() var L: Codeunit \"SV Log\"; begin L.Add('ACT'); end; } } } }";
    let records = "ModifyAllowed = false; InsertAllowed = false;";
    for page_type in ["List", "Card"] {
        for (properties, step, expected) in [
            ("", "P.Act.Invoke();", "OBS< 1:x TM1=x|ACT|1=x 2=n2 3=n3 |>"),
            (
                "",
                "P.Filter.SetFilter(\"No.\", '2..3');",
                "OBS< 2:n2 TM1=x|1=x 2=n2 3=n3 |>",
            ),
            (records, "P.Act.Invoke();", "OBS<SaveAbort 1:x 1=n1 2=n2 3=n3 |>"),
            (
                records,
                "P.Filter.SetFilter(\"No.\", '2..3');",
                "OBS< 2:n2 1=n1 2=n2 3=n3 |>",
            ),
            (
                records,
                "P.Status.SetValue('typed');",
                "OBS<SaveAbort 1:typed 1=n1 2=n2 3=n3 |>",
            ),
        ] {
            let page = temporary_page(page_type, "SV Row", properties, action);
            let body = format!(
                "var P: TestPage \"SV P\"; S: Text; begin ClearLastError(); L.Start('ASSIGN'); P.OpenView(); P.Status.DrillDown(); {step} \
                 S := P.No.Value() + ':' + P.Status.Value(); P.Close(); Error('OBS<%1 %2 %3>', GetLastErrorCode(), S, L.Take()); end;"
            );
            let (seen, _) = observed_with(&page, "", &body);
            assert_eq!(seen, expected, "{page_type} {properties} {step}");
        }
    }
}

/// Cells H1_B2_Refused_Next, NmXX_M_Reopen.
#[test]
fn nothing_of_the_changed_row_is_left_after_a_reopen() {
    let refuses = temporary_page("List", "SV Row", "ModifyAllowed = false;", "");
    steps_end_with(
        &refuses,
        "MODIFY",
        "DD NEXT CLOSE OPEN NEXT SHOW CLOSE",
        "No Yes 2:n2 / TM1=x|1=n1 2=n2 3=n3 |",
    );
    let records = temporary_page("List", "SV Row", "ModifyAllowed = false; InsertAllowed = false;", "");
    // Nobody reads the error Close records, so the test carries no assumption.
    let seen = observed_with(
        &records,
        GO,
        "begin Go('MODIFY', 'DD CLOSE OPEN NEXT SHOW CLOSE'); end;",
    );
    let expected = "OBS<Yes 2:n2 / TM1=x|1=x 2=n2 3=n3 |1=n1 2=n2 3=n3 |>";
    assert_eq!(seen, (expected.into(), false));
}

/// Cells H7_B3_XM_Close, H7_B3_XM_Next: an action stored the row of a temporary table with a Blob, the page has nothing left to save.
#[test]
fn a_not_editable_list_saves_no_blob_row_that_an_action_stored() {
    let objects = r#"
table 50120 "SV Data"
{
    fields { field(1; "No."; Integer) { } field(2; Status; Text[30]) { } field(3; Note; Blob) { } }
    keys { key(PK; "No.") { } }
    trigger OnModify() var L: Codeunit "SV Log"; begin L.Add('TM' + Format("No.") + '=' + Status); end;
}
page 50120 "SV A"
{
    PageType = List; SourceTable = "SV Data"; SourceTableTemporary = true; Editable = false;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { } } } }
    actions { area(Processing) { action(Act) { trigger OnAction() begin Rec.Status := 'x'; Rec.Modify(true); end; } } }
    trigger OnOpenPage() var I: Integer;
    begin
        for I := 1 to 2 do begin Rec."No." := I; Rec.Status := 'n'; Rec.Insert(); end;
        Rec.FindFirst();
    end;
}
"#;
    for step in ["P.Close();", "P.Next(); P.Close();"] {
        let body = format!(
            "var P: TestPage \"SV A\"; L: Codeunit \"SV Log\"; begin L.Start(''); P.OpenView(); P.Act.Invoke(); {step} \
             Error('OBS<%1>', L.Take()); end;"
        );
        assert_eq!(
            observed_with(objects, "", &body),
            ("OBS<TM1=x|>".into(), true),
            "{step}"
        );
    }
}

/// A page with ModifyAllowed = false and InsertAllowed = true refuses the save: the rule has nothing for it, and the
/// expected texts are what main answers.
#[test]
fn a_page_that_refuses_the_save_keeps_mains_answer_unflagged() {
    for page_type in ["List", "Card"] {
        let page = temporary_page(page_type, "SV Row", "ModifyAllowed = false;", "");
        let seen = observed_with(&page, GO, "begin Go('MODIFY', 'DD NEXT SHOW CLOSE'); end;");
        assert_eq!(
            seen,
            ("OBS<Yes 2:n2 / TM1=x|1=x 2=n2 3=n3 |>".into(), false),
            "{page_type}"
        );
    }
}
