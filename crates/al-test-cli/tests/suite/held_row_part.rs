//! Whether First or Last that finds no other row reads the ListPart of a Card that holds a row its control trigger changed
//! (crates/al-vm/src/pages/held_row_part.rs, assumption `page-keeps-row-of-control-trigger`, corpus PR 3198). The part stays
//! unread in the state of the cells only; one changed fact, and the part is read as by the runner without the rule.

use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;

/// The pages of corpus-pr3198:"LT CRN Tests"/PSN_Edge_First: page "LT CRN PSN" and its part "LT CRN Part".
const CELLS: &str = r#"
table 50100 "HR Row"
{
    fields { field(1; "No."; Integer) { } field(2; Status; Text[30]) { } }
    keys { key(PK; "No.") { } }
    trigger OnModify() var L: Codeunit "HR Log"; begin L.Add('TM' + Format("No.") + '=' + Status); end;
}
codeunit 50100 "HR Log"
{
    SingleInstance = true;
    var T: Text; Shared: Record "HR Row" temporary;
    procedure Start() begin T := ''; end;
    procedure Add(Line: Text) begin T += Line + '|'; end;
    procedure Trace(): Text begin exit(T); end;
    procedure Go(var Rec: Record "HR Row") begin Rec.Status := 'changed'; Rec.Modify(true); end;
    procedure Share(var Rec: Record "HR Row") begin Shared.Copy(Rec, true); end;
    procedure WriteShared() begin Shared.Get(2); Shared.Status := 'other'; Shared.Modify(); end;
    procedure Fill(var Rec: Record "HR Row")
    var I: Integer;
    begin
        for I := 1 to 3 do begin Rec.Init(); Rec."No." := I; Rec.Status := 'new' + Format(I); Rec.Insert(); end;
        Rec.FindFirst();
    end;
}
page 50101 "HR Part"
{
    PageType = ListPart; SourceTable = "HR Row"; SourceTableTemporary = true;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { } } } }
    var L: Codeunit "HR Log"; V: Integer;
    trigger OnOpenPage() begin L.Fill(Rec); end;
    trigger OnAfterGetRecord() var L2: Codeunit "HR Log"; begin L2.Add('PR' + Format(Rec."No.")); end;
    trigger OnAfterGetCurrRecord() var L2: Codeunit "HR Log"; begin L2.Add('PC' + Format(Rec."No.")); end;
    procedure Touch() begin end;
}
page 50102 "HR Host"
{
    PageType = Card; SourceTable = "HR Row"; SourceTableTemporary = true; /*ALLOWED*/
    layout { area(Content) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.Go(Rec); end; }
        part(Lines; "HR Part") { }
    } }
    var L: Codeunit "HR Log";
    trigger OnOpenPage() begin L.Fill(Rec); end;
    trigger OnClosePage() begin L.Add('closed' + Format(Rec."No.")); end;
}
codeunit 50110 "HR Tests"
{
    Subtype = Test;
    [Test] procedure T()
    var P: TestPage "HR Host"; L: Codeunit "HR Log"; Yes: Boolean;
    begin
        L.Start(); P.OpenView(); P.Status.Value();
        /*BEFORE*/
        L.Add('STEP'); /*STEP*/
        L.Add(P.No.Value() + ':' + P.Status.Value());
        L.Add('part ' + P.Lines.No.Value() + ':' + P.Lines.Status.Value());
        Error('OBS%1', L.Trace());
    end;
}
"#;

const RECORDS_AT_CLOSE: &str = "ModifyAllowed = false; InsertAllowed = false;";
const FIRST: (&str, &str) = ("P.DD.DrillDown();", "Yes := P.First();");
const LAST: (&str, &str) = ("P.Next(); P.Next(); P.DD.DrillDown();", "Yes := P.Last();");

/// What the trace has from the step on, and whether the test carries the id. `flips`: text of `CELLS` and what stands there
/// instead.
fn after_step(allowed: &str, (before, step): (&str, &str), flips: &[(&str, &str)]) -> (String, bool) {
    let mut source = CELLS
        .replace("/*ALLOWED*/", allowed)
        .replace("/*BEFORE*/", before)
        .replace("/*STEP*/", step);
    for (from, to) in flips {
        assert!(source.contains(from), "{from}");
        source = source.replace(from, to);
    }
    let out = al_testkit::outcomes_and_marks_in(&source, "HR Tests");
    let (_, outcome, marks) = &out[0];
    let Outcome::Fail(text) = outcome else {
        panic!("{flips:?}: {outcome:?}")
    };
    let (_, after) = text.split_once("STEP|").unwrap_or_else(|| panic!("{flips:?}: {text}"));
    (after.into(), marks.contains(&Assumption::PageKeepsRowOfControlTrigger))
}

/// Cells PSN_Edge_First, PSN_Edge_LastNN, PXN_Edge_First and PXN_Edge_LastNN.
#[test]
fn first_and_last_of_the_cells_leave_the_part_unread() {
    for (allowed, call, expected) in [
        ("", FIRST, "TM1=changed|1:changed|part 1:new1|"),
        ("", LAST, "TM3=changed|3:changed|part 1:new1|"),
        (RECORDS_AT_CLOSE, FIRST, "1:changed|part 1:new1|"),
        (RECORDS_AT_CLOSE, LAST, "3:changed|part 1:new1|"),
    ] {
        assert_eq!(
            after_step(allowed, call, &[]),
            (expected.into(), true),
            "{allowed} {call:?}"
        );
    }
}

/// One fact of the cells changed at a time: the step reads the part.
#[test]
fn one_changed_fact_and_the_part_is_read() {
    const HOST: &str = "trigger OnClosePage() begin L.Add('closed' + Format(Rec.\"No.\")); end;";
    const HOST_PROPS: &str = "PageType = Card; SourceTable = \"HR Row\"; SourceTableTemporary = true;";
    const PART_PROPS: &str = "PageType = ListPart; SourceTable = \"HR Row\"; SourceTableTemporary = true;";
    const DRILL: &str = "begin L.Go(Rec); end;";
    const TOUCH: &str = "procedure Touch() begin end;";
    const CURR: &str =
        "trigger OnAfterGetCurrRecord() var L2: Codeunit \"HR Log\"; begin L2.Add('PC' + Format(Rec.\"No.\")); end;";
    const PART_FILL: &str = "V: Integer;\n    trigger OnOpenPage() begin L.Fill(Rec); end;";
    let flips: [(&str, &[(&str, &str)]); 15] = [
        ("the trigger only assigned", &[("Rec.Modify(true); end;", "end;")]),
        (
            "host over the database",
            &[(HOST_PROPS, "PageType = Card; SourceTable = \"HR Row\";")],
        ),
        (
            "host with OnAfterGetRecord",
            &[(HOST, "trigger OnAfterGetRecord() begin L.Add('H'); end;")],
        ),
        (
            "host property",
            &[(
                HOST_PROPS,
                "PageType = Card; SourceTable = \"HR Row\"; SourceTableTemporary = true; DeleteAllowed = false;",
            )],
        ),
        (
            "the drill-down takes the part",
            &[(DRILL, "begin L.Go(Rec); CurrPage.Lines.Page.Touch(); end;")],
        ),
        (
            "part control property",
            &[(
                "part(Lines; \"HR Part\") { }",
                "part(Lines; \"HR Part\") { Editable = false; }",
            )],
        ),
        (
            "part over the database",
            &[(PART_PROPS, "PageType = ListPart; SourceTable = \"HR Row\";")],
        ),
        (
            "part property",
            &[(
                PART_PROPS,
                "PageType = ListPart; SourceTable = \"HR Row\"; SourceTableTemporary = true; InsertAllowed = false;",
            )],
        ),
        ("part without OnAfterGetCurrRecord", &[(CURR, "")]),
        (
            "part with OnFindRecord",
            &[(
                TOUCH,
                "trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;",
            )],
        ),
        (
            "a get-record trigger that assigns",
            &[("begin L2.Add('PR'", "begin V := 1; L2.Add('PR'")],
        ),
        (
            "a get-record trigger that logs a variable",
            &[("L2.Add('PR' + Format(Rec.\"No.\"))", "L2.Add('PR' + Format(V))")],
        ),
        (
            "a part control over a variable",
            &[(
                "field(Status; Rec.Status) { } } } }\n    var L: Codeunit \"HR Log\"; V",
                "field(Status; Rec.Status) { } field(W; V) { } } } }\n    var L: Codeunit \"HR Log\"; V",
            )],
        ),
        (
            "a codeunit writes the part's rows",
            &[
                (
                    PART_FILL,
                    "V: Integer;\n    trigger OnOpenPage() begin L.Fill(Rec); L.Share(Rec); end;",
                ),
                (DRILL, "begin L.Go(Rec); L.WriteShared(); end;"),
            ],
        ),
        (
            "a FlowField in the part's table",
            &[(
                "field(2; Status; Text[30]) { } }\n    keys",
                "field(2; Status; Text[30]) { } field(3; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count(\"HR Row\"); } }\n    keys",
            )],
        ),
    ];
    for (what, flip) in flips {
        for call in [FIRST, LAST] {
            let (after, _) = after_step("", call, flip);
            assert!(after.contains("PR"), "{what} {call:?}: {after}");
        }
    }
}

/// Another way to the row than the cells': the step reads the part. (Last after Last is no move at all: `move_on_changed_row`.)
#[test]
fn another_way_to_the_row_and_the_part_is_read() {
    for call in [
        ("P.Lines.No.Value(); P.DD.DrillDown();", "Yes := P.First();"),
        ("P.Next(); P.Previous(); P.DD.DrillDown();", "Yes := P.First();"),
        ("P.DD.DrillDown(); P.DD.DrillDown();", "Yes := P.First();"),
        ("P.Next(); P.Next(); P.Next(); P.DD.DrillDown();", "Yes := P.Last();"),
    ] {
        let (after, _) = after_step("", call, &[]);
        assert!(after.contains("PR"), "{call:?}: {after}");
    }
}

/// A part without OnFindRecord and OnNextRecord that the host fills in its OnAfterGetRecord, over the database. `at_open` and
/// `later`: the row the fill leaves Rec on, 0 for no rows.
fn filled_by_host(
    allowed: &str,
    part_triggers: &str,
    at_open: i32,
    later: i32,
    trigger: &str,
    call: (&str, &str),
) -> (Outcome, bool) {
    let source = format!(
        r#"
table 50100 "HF Host" {{ fields {{ field(1; "No."; Integer) {{ }} field(2; Status; Text[20]) {{ }} }} keys {{ key(PK; "No.") {{ }} }} }}
table 50101 "HF Row" {{ fields {{ field(1; "Line No."; Integer) {{ }} }} keys {{ key(PK; "Line No.") {{ }} }} }}
codeunit 50100 "HF Count"
{{
    SingleInstance = true;
    var N: Integer;
    procedure Pos(): Integer begin N += 1; if N = 1 then exit({at_open}); exit({later}); end;
}}
page 50101 "HF Part"
{{
    PageType = ListPart; SourceTable = "HF Row"; SourceTableTemporary = true; InsertAllowed = false;
    layout {{ area(Content) {{ repeater(R) {{ field(LineNo; Rec."Line No.") {{ }} }} }} }}
    {part_triggers}
    procedure Fill(Pos: Integer)
    var I: Integer;
    begin
        Rec.DeleteAll();
        if Pos = 0 then exit;
        for I := 1 to 3 do begin Rec."Line No." := I; Rec.Insert(); end;
        Rec.Get(Pos);
    end;
}}
page 50102 "HF Host"
{{
    PageType = Card; SourceTable = "HF Host"; {allowed}
    layout {{ area(Content) {{
        field(No; Rec."No.") {{ }}
        field(DD; 'dd') {{ trigger OnDrillDown() begin {trigger} end; }}
        part(Lines; "HF Part") {{ }}
    }} }}
    trigger OnAfterGetRecord() var C: Codeunit "HF Count"; begin CurrPage.Lines.Page.Fill(C.Pos()); end;
}}
codeunit 50110 "HF Tests"
{{
    Subtype = Test;
    [Test] procedure T()
    var H: Record "HF Host"; P: TestPage "HF Host"; I: Integer; Yes: Boolean;
    begin
        for I := 1 to 3 do begin H."No." := I; H.Insert(); end;
        P.OpenView(); {} {}
        P.Lines.LineNo.AssertEquals(1);
    end;
}}
"#,
        call.0, call.1
    );
    let out = al_testkit::outcomes_and_marks_in(&source, "HF Tests");
    (
        out[0].1.clone(),
        out[0].2.contains(&Assumption::PageKeepsRowOfControlTrigger),
    )
}

const STORES: &str = "Rec.Status := 'x'; Rec.Modify(true);";

/// The clean passes of the runner without the rule (review round 13 of runner PR 12786, HIGH 1).
#[test]
fn a_part_its_host_fills_is_read_at_first_and_last_of_a_held_row() {
    for allowed in ["", RECORDS_AT_CLOSE] {
        for (at_open, later) in [(3, 3), (1, 3), (0, 3), (1, 1)] {
            for call in [FIRST, LAST] {
                let (outcome, _) = filled_by_host(allowed, "", at_open, later, STORES, call);
                assert!(
                    matches!(outcome, Outcome::Pass),
                    "{allowed} {at_open} {later} {call:?}: {outcome:?}"
                );
            }
        }
    }
}

/// The same part with both triggers: the runner without the rule does not run the read of a part that has rows before its
/// first one.
#[test]
fn a_part_with_both_triggers_its_host_fills_later_is_not_run() {
    let triggers = "trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end; \
        trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end; \
        trigger OnAfterGetRecord() begin end;";
    for (at_open, later) in [(1, 3), (0, 3)] {
        let (outcome, _) = filled_by_host("", triggers, at_open, later, STORES, FIRST);
        assert!(
            matches!(&outcome, Outcome::NotRun(why) if why.contains("has rows before the first one read")),
            "{at_open} {later}: {outcome:?}"
        );
    }
}
