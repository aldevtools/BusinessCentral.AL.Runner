//! A Boolean control expression with a binary arithmetic operator, which BC fails to compile on the client when the page opens
//! (al-runner issues 9694 and 9695; open corpus pull request 1706, pages/controls/ControlExpressionArithmetic.al; assumption
//! `control-expr-arithmetic`).
use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::native::Signal;
use al_testkit::text;

/// Page 69951 of `page_type` over table "CA Row" (one row, 1 / D1 / N1) with three field controls; control `D` states `prop`.
/// `card_group` puts the controls in `group(General)`, a List puts them in `repeater(Rows)`. `extra` goes into the page,
/// `body` into codeunit procedure `Run` after the row is stored. `Zero` is 0, `One` is 1 (OnInit); `L` logs the triggers.
fn src(page_type: &str, card_group: bool, prop: &str, extra: &str, body: &str) -> String {
    let (open, close) = match (page_type, card_group) {
        ("List" | "ListPart" | "Worksheet", _) => ("repeater(Rows) {", "}"),
        (_, true) => ("group(General) {", "}"),
        _ => ("", ""),
    };
    format!(
        r#"
table 69950 "CA Row" {{ fields {{ field(1; Id; Integer) {{ }} field(2; D; Text[30]) {{ }} field(3; N; Text[30]) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
codeunit 69953 "CA Log" {{ SingleInstance = true; var T: Text;
    procedure Add(E: Text) begin if T <> '' then T += ','; T += E; end;
    procedure Take(): Text var R: Text; begin R := T; T := ''; exit(R); end; }}
page 69951 "CA Page"
{{
    PageType = {page_type}; SourceTable = "CA Row"; ApplicationArea = All;
    layout {{ area(Content) {{ {open}
        field(Id; Rec.Id) {{ ApplicationArea = All; }}
        field(D; Rec.D) {{ ApplicationArea = All; {prop} }}
        field(N; Rec.N) {{ ApplicationArea = All; }}
    {close} }} }}
    {extra}
    trigger OnInit() begin One := 1; L.Add('OnInit'); end;
    var Zero: Integer; One: Integer; L: Codeunit "CA Log";
}}
codeunit 69952 C
{{
    procedure Run(): Text
    var R: Record "CA Row"; P: TestPage "CA Page"; L: Codeunit "CA Log";
    begin
        R.Id := 1; R.D := 'D1'; R.N := 'N1'; R.Insert();
        L.Take();
        {body}
    end;
}}
"#
    )
}

const READ_VISIBLE: &str = "P.OpenView(); P.GoToKey(1); exit(P.D.Value() + '/' + Format(P.D.Visible()));";
const OPEN_EDIT_CODE: &str = "asserterror P.OpenEdit(); exit(GetLastErrorCode() + '/' + L.Take());";

fn run(src: &str) -> Result<al_builtins::value::Value, Signal> {
    al_testkit::run_in(src, "C", "Run")
}

/// The refusal reason of `src`, which must be this change's own refusal.
fn refused(src: &str) -> String {
    match run(src) {
        Err(Signal::Unsupported(why)) => {
            let why = why.into_reason();
            assert!(why.contains("binary arithmetic operator"), "another refusal: {why}");
            why
        }
        other => panic!("expected a refusal, got {other:?}"),
    }
}

/// ControlExpressionArithmetic.al VisibleDivZero_CardGroup_OpenView_ReadsYes, VisibleDivFalse_Card_OpenView_ReadsYes,
/// VisibleDivZero_CardDirect_OpenView_ReadsYes (issue 9694): not evaluated, so no division by zero, and Yes on a Card.
#[test]
fn a_cards_visible_with_arithmetic_is_not_evaluated_and_reads_yes() {
    take_hits();
    for (group, prop) in [
        (true, "Visible = (Rec.Id div Zero) >= 0;"),
        (true, "Visible = (Rec.Id div One) < 0;"),
        (false, "Visible = (Rec.Id / Zero) >= 0;"),
        (true, "Visible = Rec.Id + One < 0;"),
    ] {
        assert_eq!(
            text(run(&src("Card", group, prop, "", READ_VISIBLE))),
            "D1/Yes",
            "{prop}"
        );
    }
    assert!(take_hits().contains(&Assumption::ControlExprArithmetic));
}

/// VisibleDivZero_CardGroupNoRow_OpenView_ReadsYesFrom29: a Card's Visible on an empty table reads Yes too.
#[test]
fn a_cards_visible_with_arithmetic_on_an_empty_table_reads_yes() {
    let s = src(
        "Card",
        true,
        "Visible = (Rec.Id div Zero) >= 0;",
        "",
        "R.Delete(); P.OpenView(); exit(Format(P.D.Visible()));",
    );
    assert_eq!(text(run(&s)), "Yes");
}

/// VisibleDivTrue_ListRepeater_OpenView_ReadsNoFrom29, VisibleDivZero_ListRepeater_OpenEdit_ReadsNoFrom29: No in a List
/// repeater, whatever the value; the control's value still reads.
#[test]
fn a_list_repeaters_visible_with_arithmetic_reads_no() {
    let s = src("List", false, "Visible = (Rec.Id div One) >= 0;", "", READ_VISIBLE);
    assert_eq!(text(run(&s)), "D1/No");
    let s = src(
        "List",
        false,
        "Visible = (Rec.Id div Zero) >= 0;",
        "",
        &READ_VISIBLE.replace("OpenView", "OpenEdit"),
    );
    assert_eq!(text(run(&s)), "D1/No");
}

/// VisibleNegateFalse_Card_OpenView_ReadsNo, VisibleNegLiteralFalse_Card_OpenView_ReadsNo: a unary minus is evaluated, as on
/// main, with no assumption.
#[test]
fn a_unary_minus_is_evaluated() {
    take_hits();
    for prop in ["Visible = -Rec.Id > 0;", "Visible = Rec.Id < -1;"] {
        assert_eq!(text(run(&src("Card", true, prop, "", READ_VISIBLE))), "D1/No", "{prop}");
    }
    assert!(!take_hits().contains(&Assumption::ControlExprArithmetic));
}

/// EditableDivTrue_CardLogged_OpenEdit_RaisesAfterFirstRowTriggers and the `_RaisesParseError` cells (issue 9695): the open
/// fails with code Expression:Parse after the first row's OnAfterGetCurrRecord; OnClosePage does not run.
#[test]
fn an_editable_or_enabled_with_arithmetic_fails_the_open_after_the_first_row() {
    let logged = "trigger OnOpenPage() begin L.Add('OnOpenPage'); end;
        trigger OnAfterGetRecord() begin L.Add('OnAfterGetRecord'); end;
        trigger OnAfterGetCurrRecord() begin L.Add('OnAfterGetCurrRecord'); end;
        trigger OnClosePage() begin L.Add('OnClosePage'); end;";
    let s = src(
        "Card",
        true,
        "Editable = (Rec.Id div One) >= 0;",
        logged,
        OPEN_EDIT_CODE,
    );
    assert_eq!(
        text(run(&s)),
        "Expression:Parse/OnInit,OnOpenPage,OnAfterGetRecord,OnAfterGetCurrRecord"
    );
    for (page_type, prop) in [
        ("Card", "Editable = (Rec.Id div Zero) >= 0;"),
        ("Card", "Enabled = (Rec.Id * One) >= 0;"),
        ("Card", "Editable = Rec.Id + One > 0;"),
        ("List", "Editable = (Rec.Id div One) >= 0;"),
        ("List", "Enabled = (Rec.Id + One) >= 0;"),
    ] {
        let s = src(page_type, true, prop, "", OPEN_EDIT_CODE);
        assert_eq!(text(run(&s)), "Expression:Parse/OnInit", "{page_type} {prop}");
    }
    // EditableDivTrue_Card_OpenView_RaisesParseError, _OpenNew_RaisesParseError.
    for open in ["OpenView", "OpenNew"] {
        let s = src(
            "Card",
            true,
            "Editable = (Rec.Id div One) >= 0;",
            "",
            &OPEN_EDIT_CODE.replace("OpenEdit", open),
        );
        assert_eq!(text(run(&s)), "Expression:Parse/OnInit", "{open}");
    }
}

/// EnabledActionPlus_Card_OpenEdit_RaisesParseError: an action's Enabled in `area(Processing)` of a Card.
#[test]
fn an_actions_enabled_with_arithmetic_fails_the_open() {
    let action = "actions { area(Processing) { action(Go) { ApplicationArea = All; Enabled = (Rec.Id + One) >= 0;
        trigger OnAction() begin end; } } }";
    let s = src("Card", true, "", action, OPEN_EDIT_CODE);
    assert_eq!(text(run(&s)), "Expression:Parse/OnInit");
}

/// The text BC gives quotes its client's rewrite of the expression, by a rule no cell pins: reading it refuses.
#[test]
fn the_text_of_the_open_error_is_not_answered() {
    let s = src(
        "Card",
        true,
        "Editable = (Rec.Id div One) >= 0;",
        "",
        "asserterror P.OpenEdit(); exit(GetLastErrorText());",
    );
    assert!(matches!(run(&s), Err(Signal::Unsupported(_))));
}

/// Opens the page with `open`, edits the row's N and saves: the shape of the review of pull request 9710.
const SAVE: &str = "P.OpenEdit(); P.GoToKey(1); P.N.SetValue('N2'); P.Close(); R.Get(1); exit(R.N);";

/// A shape the probe did not measure, written with `div One` and `BODY` for the test's body, the body that edits it, how it
/// opens, what the body returns on main, and whether opening it and reading the control's properties runs the expression
/// (an Editable is not run in view mode or on no row).
struct Unmeasured {
    src: String,
    body: &'static str,
    open: &'static str,
    expected: &'static str,
    runs: bool,
}

const BODY: &str = "__BODY__";

/// The shapes the probe did not measure: HideValue, a Visible in a nested group, on a group, on an action, a ListPart's or a
/// Worksheet's repeater, a control bound to a variable, an Editable after OpenView of a List, an Enabled after OpenView of a
/// Card, an Editable on a page with OnFindRecord or with OnOpenPage opened by OpenView, an Editable on a page that opens on
/// no row, a Visible next to OnFindRecord or OnAfterGetRecord, next to issue 8660's control, both kinds on one page, and a
/// List that opens on no row.
fn unmeasured() -> Vec<Unmeasured> {
    let case = |src: String, body: &'static str, open: &'static str, expected: &'static str| Unmeasured {
        src,
        body,
        open,
        expected,
        runs: true,
    };
    let not_run = |c: Unmeasured| Unmeasured { runs: false, ..c };
    let view = "P.OpenView(); P.GoToKey(1); exit(P.D.Value());";
    let find = "trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;";
    let nested = "group(Inner) { field(D; Rec.D) { Visible = (Rec.Id div One) < 0; } }";
    let action = "actions { area(Processing) { action(Go) { ApplicationArea = All; Visible = (Rec.Id div One) >= 0;
        trigger OnAction() begin end; } } }";
    let new_row = "P.OpenEdit(); P.New(); P.Id.SetValue(1); P.N.SetValue('N2'); P.Close(); R.Get(1); exit(R.N);";
    let opened = "P.OpenEdit(); exit('opened');";
    vec![
        case(
            src("Card", true, "HideValue = (Rec.Id div One) < 0;", "", BODY),
            SAVE,
            "OpenEdit",
            "N2",
        ),
        case(
            src("Card", true, "", "", BODY).replace("field(D; Rec.D) { ApplicationArea = All;  }", nested),
            SAVE,
            "OpenEdit",
            "N2",
        ),
        case(
            src("Card", true, "", "", BODY)
                .replace("group(General) {", "group(General) { Visible = (Rec.Id div One) >= 0;"),
            SAVE,
            "OpenEdit",
            "N2",
        ),
        case(src("Card", true, "", action, BODY), SAVE, "OpenEdit", "N2"),
        case(
            src("ListPart", false, "Visible = (Rec.Id div One) >= 0;", "", BODY),
            SAVE,
            "OpenEdit",
            "N2",
        ),
        case(
            src("Worksheet", false, "Visible = (Rec.Id div One) >= 0;", "", BODY),
            SAVE,
            "OpenEdit",
            "N2",
        ),
        case(
            src("Card", true, "Visible = (Rec.Id div One) < 0;", "", BODY).replace("field(D; Rec.D)", "field(D; One)"),
            SAVE,
            "OpenEdit",
            "N2",
        ),
        not_run(case(
            src("List", false, "Editable = (Rec.Id div One) >= 0;", "", BODY),
            view,
            "OpenView",
            "D1",
        )),
        case(
            src("Card", true, "Enabled = (Rec.Id div One) >= 0;", "", BODY),
            view,
            "OpenView",
            "D1",
        ),
        case(
            src("Card", true, "Editable = (Rec.Id div One) >= 0;", find, BODY),
            SAVE,
            "OpenEdit",
            "N2",
        ),
        not_run(case(
            src(
                "Card",
                true,
                "Editable = (Rec.Id div One) >= 0;",
                "trigger OnOpenPage() begin end;",
                BODY,
            ),
            view,
            "OpenView",
            "D1",
        )),
        not_run(case(
            src("Card", true, "Editable = (Rec.Id div One) >= 0;", "", BODY).replace("R.Insert();", ""),
            opened,
            "OpenEdit",
            "opened",
        )),
        case(
            src("Card", true, "Visible = (Rec.Id div One) < 0;", find, BODY),
            SAVE,
            "OpenEdit",
            "N2",
        ),
        case(
            src(
                "Card",
                true,
                "Visible = (Rec.Id div One) < 0;",
                "trigger OnAfterGetRecord() begin end;",
                BODY,
            ),
            SAVE,
            "OpenEdit",
            "N2",
        ),
        case(
            src("Card", true, "Visible = (Rec.Id div One) < 0;", "", BODY).replace(
                "field(N; Rec.N)",
                "field(X; Rec.Id + 1) { Visible = Rec.Id > 0; } field(N; Rec.N)",
            ),
            SAVE,
            "OpenEdit",
            "N2",
        ),
        case(
            src(
                "Card",
                true,
                "Visible = (Rec.Id div One) < 0; Editable = (Rec.Id + One) > 0;",
                "",
                BODY,
            ),
            SAVE,
            "OpenEdit",
            "N2",
        ),
        case(
            src("List", false, "Visible = (Rec.Id div One) >= 0;", "", BODY).replace("R.Insert();", ""),
            new_row,
            "OpenEdit",
            "N2",
        ),
    ]
}

/// The review of pull request 9710: a shape the probe did not measure keeps main's way. The page opens, its expressions run
/// as AL code, and no assumption is marked; the example of the review is a Card with OnAfterGetRecord and
/// `Visible = (Rec.Qty * 2) > 0`, edited by OpenEdit and saved.
#[test]
fn shapes_the_probe_did_not_measure_keep_mains_way() {
    take_hits();
    for case in unmeasured() {
        let s = case.src.replace(BODY, case.body);
        assert_eq!(text(run(&s)), case.expected, "{s}");
    }
    let example = src(
        "Card",
        true,
        "Visible = (Rec.Id * 2) > 0;",
        "trigger OnAfterGetRecord() begin end;",
        "P.OpenEdit(); P.GoToKey(1); P.N.SetValue('N2'); P.OK().Invoke(); R.Get(1); exit(R.N);",
    );
    assert_eq!(text(run(&example)), "N2");
    assert!(!take_hits().contains(&Assumption::ControlExprArithmetic));
}

/// Where main fails on such a shape, because the expression raises when it runs as AL code (here a division by zero), the
/// error is refused: BC does not evaluate the expression that way, and what it does there is not measured.
#[test]
fn an_error_out_of_an_unmeasured_expression_is_refused() {
    for case in unmeasured() {
        let open = case.open;
        let read = format!(
            "P.{open}(); if P.GoToKey(1) then; exit(P.D.Value() + Format(P.D.Visible()) + Format(P.D.Editable()) \
             + Format(P.D.Enabled()));"
        );
        let raising = case.src.replace("div One", "div Zero").replace(BODY, &read);
        match run(&raising) {
            Err(Signal::Unsupported(why)) => {
                let why = why.into_reason();
                assert!(why.contains("an error out of the control expression"), "{why}");
            }
            Ok(_) if !case.runs => {}
            other => panic!("expected a refusal, got {other:?}: {raising}"),
        }
    }
}

/// Corpus pull request 1706 measures the operators per property and place (al-vm `measured_ops`): any other operator in that
/// place keeps main's way with no assumption, and an error out of it is refused. The review's example: a List repeater's
/// `Editable = (Rec.Id * 2) > 0`.
#[test]
fn an_operator_no_cell_has_for_its_place_keeps_mains_way() {
    take_hits();
    let action = |op: &str| {
        format!(
            "actions {{ area(Processing) {{ action(Go) {{ ApplicationArea = All; Enabled = (Rec.Id {op} One) >= 0;
            trigger OnAction() begin end; }} }} }}"
        )
    };
    let unmeasured: [(&str, &str, &[&str]); 5] = [
        ("Card", "Enabled", &["/", "mod", "-"]),
        ("List", "Visible", &["/", "mod", "*", "-"]),
        ("List", "Editable", &["/", "mod", "*", "+", "-"]),
        ("List", "Enabled", &["div", "/", "mod", "*", "-"]),
        ("Action", "Enabled", &["div", "/", "mod", "*", "-"]),
    ];
    for (place, prop, ops) in unmeasured {
        for op in ops {
            let page = |divisor: &str| match place {
                "Action" => src("Card", true, "", &action(op).replace("One", divisor), SAVE),
                _ => src(
                    place,
                    true,
                    &format!("{prop} = (Rec.Id {op} {divisor}) >= 0;"),
                    "",
                    SAVE,
                ),
            };
            assert_eq!(text(run(&page("One"))), "N2", "{place} {prop} {op}");
            if ["/", "mod", "div"].contains(op) {
                let control = if place == "Action" { "Go" } else { "D" };
                let read = page("Zero").replace(
                    SAVE,
                    &format!(
                        "P.OpenEdit(); P.GoToKey(1); exit(Format(P.{control}.Visible()) + Format(P.{control}.Enabled()) \
                         + Format(P.D.Editable()));"
                    ),
                );
                match run(&read) {
                    Err(Signal::Unsupported(why)) => {
                        assert!(why.into_reason().contains("an error out of the control expression"))
                    }
                    other => panic!("{place} {prop} {op}: expected a refusal, got {other:?}"),
                }
            }
        }
    }
    assert!(!take_hits().contains(&Assumption::ControlExprArithmetic));
    let example = src("List", false, "Editable = (Rec.Id * 2) > 0;", "", SAVE);
    assert_eq!(text(run(&example)), "N2");
}

/// A `modify` that replaces an arithmetic Visible with a plain value takes its arithmetic note away: an error out of the new
/// value (an array index out of bounds) is main's catchable error, not refused (review of merge train 9850).
#[test]
fn a_modify_with_a_plain_value_drops_the_arithmetic_note() {
    let base = src(
        "Card",
        true,
        "Visible = (Rec.Id div One) < 0;",
        "",
        "asserterror P.OpenEdit(); exit('caught');",
    );
    let ext = format!(
        "{base}\npageextension 69954 \"CA Ext\" extends \"CA Page\" {{ layout {{ modify(D) {{ Visible = Flags[Index]; }} }}
        var Flags: array[2] of Boolean; Index: Integer; }}"
    );
    assert_eq!(text(run(&ext)), "caught");
    // The page's own control moved into a group the extension adds: the page is not split, and the lowering applies the
    // `modify` itself.
    let moved = format!(
        "{base}\npageextension 69954 \"CA Ext\" extends \"CA Page\" {{ layout {{ addlast(Content) {{ group(ExtG) {{ }} }}
        movelast(ExtG; D) modify(D) {{ Visible = Flags[Index]; }} }}
        var Flags: array[2] of Boolean; Index: Integer; }}"
    );
    assert_eq!(text(run(&moved)), "caught");
}

/// On 29 a Card's Visible by OpenView is frozen with its measured answer; when OnAfterGetRecord then fails the open, the
/// caught error rests on the assumption, which is marked (review of merge train 9850).
#[test]
fn a_trigger_error_after_the_measured_visible_marks_the_assumption() {
    take_hits();
    let s = src(
        "Card",
        true,
        "Visible = (Rec.Id div Zero) >= 0;",
        "trigger OnAfterGetRecord() begin Error('boom'); end;",
        "asserterror P.OpenView(); exit(GetLastErrorText());",
    );
    assert_eq!(text(run(&s)), "boom");
    assert!(take_hits().contains(&Assumption::ControlExprArithmetic));
}

/// What no cell has keeps main's way, with no assumption: a subscriber to the page's events, a call in the expression, also
/// one without parentheses (a page procedure, which the client scan cannot see), `in` and `and` (a field of another record
/// the client scan refuses already). Review of merge train 9850.
#[test]
fn a_subscriber_or_a_call_keeps_mains_way() {
    take_hits();
    let list = src("List", false, "Visible = (Rec.Id div One) >= 0;", "", READ_VISIBLE);
    let subscribed = format!(
        "{list}\ncodeunit 69955 \"CA Sub\" {{ [EventSubscriber(ObjectType::Page, Page::\"CA Page\", 'OnAfterGetCurrRecordEvent', '', false, false)]
        local procedure OnCurr(var Rec: Record \"CA Row\") begin end; }}"
    );
    assert_eq!(text(run(&subscribed)), "D1/Yes");
    let called = src(
        "Card",
        true,
        "Visible = (RowId div One) < 0;",
        "procedure RowId(): Integer begin exit(Rec.Id); end;",
        READ_VISIBLE,
    );
    assert_eq!(text(run(&called)), "D1/No");
    for prop in [
        "Visible = (Rec.Id div One) in [5, 6];",
        "Visible = ((Rec.Id div One) < 0) and (One = 1);",
    ] {
        let s = src("Card", true, prop, "", READ_VISIBLE);
        assert_eq!(text(run(&s)), "D1/No", "{prop}");
    }
    assert!(!take_hits().contains(&Assumption::ControlExprArithmetic));
}

/// A measured Card that opens where no cell stood (a Trap of `Page.Run(Id, Rec)` on an empty table filtered to Id 7, whose new
/// line takes Id 7 after the freeze) goes back to main's way with the Visible main froze: the same as the page made unmeasured
/// by a subscriber. Review of merge train 9850.
#[test]
fn a_page_that_opens_where_no_cell_stood_takes_what_main_froze() {
    let subscriber = "\ncodeunit 69955 \"CA Sub\" { [EventSubscriber(ObjectType::Page, Page::\"CA Page\", 'OnOpenPageEvent', '', false, false)]
        local procedure OnOpen(var Rec: Record \"CA Row\") begin end; }";
    let trapped =
        "R.Delete(); R.SetRange(Id, 7); P.Trap(); Page.Run(Page::\"CA Page\", R); exit(Format(P.D.Visible()));";
    for prop in ["Visible = (Rec.Id div One) < 5;", "Visible = (100 div Rec.Id) >= 0;"] {
        let measured = src("Card", true, prop, "", trapped);
        let main = format!("{measured}{subscriber}");
        assert_eq!(format!("{:?}", run(&measured)), format!("{:?}", run(&main)), "{prop}");
    }
}

/// An Editable with arithmetic fails the open only after the first row's triggers (EditableDivTrue_CardLogged_OpenEdit_
/// RaisesAfterFirstRowTriggers). An error of OnInit or OnOpenPage, which BC runs before the client compile, stands as
/// main gives it, with no mark; so does OnOpenPage before 29 on a Card with a Visible of this kind, whose open fails
/// only after it (VisibleDivZero_CardLogged_OpenView `#else`). An error of OnAfterGetRecord or OnAfterGetCurrRecord at
/// OpenEdit, where main closes the page and BC 29.1 raises the trigger's own error (neighbor page 50173), fails the open
/// with an error whose text is not answered: a bare `asserterror` passes, reading the text refuses (review of PR 9710,
/// rounds 5 and 6).
#[test]
fn a_trigger_error_before_the_client_compile_fails_the_open_as_main_or_unanswered() {
    let logged = |open: &str, row: &str, curr: &str| {
        format!(
            "trigger OnOpenPage() begin {open} end;
            trigger OnAfterGetRecord() begin {row} end;
            trigger OnAfterGetCurrRecord() begin {curr} end;
            trigger OnClosePage() begin end;"
        )
    };
    let page = |extra: &str, body: &str| src("Card", true, "Editable = (Rec.Id div One) >= 0;", extra, body);
    let read = "asserterror P.OpenEdit(); exit(GetLastErrorText());";
    take_hits();
    let on_init = page("", read).replace(
        "trigger OnInit() begin One := 1;",
        "trigger OnInit() begin One := 1; Error('init');",
    );
    assert!(on_init.contains("Error('init')"));
    assert_eq!(text(run(&on_init)), "init");
    assert_eq!(text(run(&page(&logged("Error('stop');", "", ""), read))), "stop");
    let visible = src(
        "Card",
        true,
        "Visible = (Rec.Id div Zero) >= 0;",
        &logged("Error('stop');", "", ""),
        &read.replace("OpenEdit", "OpenView"),
    );
    let mut built = al_testkit::Built::with(al_testkit::compile(&visible), |e| {
        e.target = Some(al_version::Target::for_bc(
            al_version::BcVersion::parse("27.5").unwrap(),
        ));
    });
    assert_eq!(text(built.run_in("C", "Run")), "stop");
    assert!(!take_hits().contains(&Assumption::ControlExprArithmetic));
    for (row, curr) in [("Error('boom');", ""), ("", "Error('boom');")] {
        let failing = |body: &str| page(&logged("", row, curr), body);
        assert_eq!(
            text(run(&failing("asserterror P.OpenEdit(); exit('caught');"))),
            "caught"
        );
        assert!(matches!(run(&failing(read)), Err(Signal::Unsupported(_))));
        assert!(!take_hits().contains(&Assumption::ControlExprArithmetic));
    }
    // The client compile's own failure still stands.
    let parse = page(
        &logged("", "", ""),
        "asserterror P.OpenEdit(); exit(GetLastErrorCode());",
    );
    assert_eq!(text(run(&parse)), "Expression:Parse");
}

/// What the cells' pages and table do not state keeps main's way, with no assumption: a page's Editable, ModifyAllowed,
/// SourceTableTemporary or SourceTableView, a table's TableType, a control bound to a FlowField, a field with InitValue
/// (review of PR 9710, round 5).
#[test]
fn what_the_cells_pages_and_table_do_not_state_keeps_mains_way() {
    let base = || src("Card", true, "Visible = (Rec.Id div One) < 0;", "", READ_VISIBLE);
    let on_page = |extra: &str| base().replace("PageType = Card;", &format!("PageType = Card; {extra}"));
    let new_row = READ_VISIBLE.replace(
        "P.OpenView();",
        "P.OpenView(); P.New(); P.Id.SetValue(1); P.D.SetValue('D1');",
    );
    let by_view = "P.OpenView(); exit(P.D.Value() + '/' + Format(P.D.Visible()));";
    let flow = src(
        "Card",
        true,
        "",
        "",
        "P.OpenView(); P.GoToKey(1); exit(Format(P.C.Visible()));",
    )
    .replace(
        "field(3; N; Text[30]) { }",
        "field(3; N; Text[30]) { } field(4; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count(\"CA Row\"); }",
    )
    .replace(
        "field(N; Rec.N)",
        "field(C; Rec.Cnt) { Visible = (Rec.Id div One) < 0; } field(N; Rec.N)",
    );
    let cases: Vec<(&str, String, Option<String>, &str)> = vec![
        ("Editable", on_page("Editable = false;"), None, "D1/No"),
        ("ModifyAllowed", on_page("ModifyAllowed = false;"), None, "D1/No"),
        (
            "SourceTableTemporary",
            on_page("SourceTableTemporary = true;"),
            Some(new_row.clone()),
            "D1/No",
        ),
        (
            "SourceTableView",
            on_page("SourceTableView = where(Id = const(1));"),
            Some(by_view.into()),
            "D1/No",
        ),
        (
            "TableType",
            base().replace(
                "table 69950 \"CA Row\" {",
                "table 69950 \"CA Row\" { TableType = Temporary;",
            ),
            Some(new_row.clone()),
            "D1/No",
        ),
        (
            "InitValue",
            base().replace(
                "field(2; D; Text[30]) { }",
                "field(2; D; Text[30]) { InitValue = 'x'; }",
            ),
            None,
            "D1/No",
        ),
        ("FlowField", flow, None, "No"),
    ];
    take_hits();
    for (fact, s, read, expected) in cases {
        assert!(s.contains(fact) && s != base(), "{fact}");
        let s = match read {
            Some(read) => s.replace(READ_VISIBLE, &read),
            None => s,
        };
        assert_eq!(text(run(&s)), expected, "{fact}");
    }
    assert!(!take_hits().contains(&Assumption::ControlExprArithmetic));
}

/// A page extension's control, and a page with an extension, keep main's way too; an error out of the expression is refused.
#[test]
fn a_page_extension_keeps_mains_way() {
    let base = src("Card", true, "Visible = (Rec.Id div One) < 0;", "", SAVE);
    let with_ext = format!("{base}\npageextension 69954 \"CA Ext\" extends \"CA Page\" {{ }}");
    assert_eq!(text(run(&with_ext)), "N2");
    let plain = src("Card", true, "", "", SAVE);
    let ext_control = |divisor: &str| {
        format!(
            "{plain}\npageextension 69954 \"CA Ext\" extends \"CA Page\" {{ layout {{ addlast(General) {{ field(X; Rec.Id) {{ ApplicationArea = All; Visible = (Rec.Id div {divisor}) < 0; }} }} }}
            var Zero: Integer; One: Integer; }}"
        )
    };
    assert_eq!(text(run(&ext_control("1"))), "N2");
    assert!(refused(&ext_control("Zero")).contains("an error out of the control expression"));
    let modified = |divisor: &str| {
        format!(
            "{plain}\npageextension 69954 \"CA Ext\" extends \"CA Page\" {{ layout {{ modify(D) {{ Visible = (Rec.Id div {divisor}) < 0; }} }}
            var Zero: Integer; }}"
        )
    };
    assert_eq!(text(run(&modified("1"))), "N2");
    assert!(refused(&modified("Zero")).contains("an error out of the control expression"));
}

/// The `_From29` cells' `#else` (corpus CI run 46290231137 of pull request 1706): before 29 a Visible with arithmetic on a
/// Card fails the open as an Editable does. A List before 29 keeps main's way. A major the probe did not run inherits the
/// nearest measured one (al-version `control_expr_arithmetic_visible_reads`), marked with the assumption.
#[test]
fn before_29_a_visible_with_arithmetic_fails_the_open_and_other_majors_inherit() {
    let built_on = |bc: &str, s: &str| {
        let mut built = al_testkit::Built::with(al_testkit::compile(s), |e| {
            e.target = Some(al_version::Target::for_bc(al_version::BcVersion::parse(bc).unwrap()));
        });
        built.run_in("C", "Run")
    };
    let on = |bc: &str, body: &str| built_on(bc, &src("Card", true, "Visible = (Rec.Id div One) < 0;", "", body));
    for open in ["OpenView", "OpenEdit"] {
        assert_eq!(
            text(on("27.5", &OPEN_EDIT_CODE.replace("OpenEdit", open))),
            "Expression:Parse/OnInit",
            "{open}"
        );
    }
    assert_eq!(text(on("28.5", OPEN_EDIT_CODE)), "Expression:Parse/OnInit");
    // VisibleDivZero_CardLogged_OpenView `#else`: after OnOpenPage, before the first row's triggers; and on an empty table
    // (VisibleDivZero_CardGroupNoRow_OpenView `#else`).
    let logged = "trigger OnOpenPage() begin L.Add('OnOpenPage'); end;
        trigger OnAfterGetRecord() begin L.Add('OnAfterGetRecord'); end;
        trigger OnAfterGetCurrRecord() begin L.Add('OnAfterGetCurrRecord'); end;
        trigger OnClosePage() begin L.Add('OnClosePage'); end;";
    let view = OPEN_EDIT_CODE.replace("OpenEdit", "OpenView");
    let s = src("Card", true, "Visible = (Rec.Id div Zero) >= 0;", logged, &view);
    assert_eq!(text(built_on("27.5", &s)), "Expression:Parse/OnInit,OnOpenPage");
    assert_eq!(
        text(on("28.5", &view.replace("asserterror", "R.Delete(); asserterror"))),
        "Expression:Parse/OnInit"
    );
    // A List before 29: its cells stood on a row, and the open fails before any row is read; main's way.
    let list = src("List", false, "Visible = (Rec.Id div One) >= 0;", "", READ_VISIBLE);
    assert_eq!(text(built_on("27.5", &list)), "D1/Yes");
    // 30 takes the answer of 29: not evaluated, Yes on a Card, a division by zero included; 26 that of 27.
    take_hits();
    assert_eq!(text(on("30.0", READ_VISIBLE)), "D1/Yes");
    let zero = src("Card", true, "Visible = (Rec.Id div Zero) < 0;", "", READ_VISIBLE);
    assert_eq!(text(built_on("30.0", &zero)), "D1/Yes");
    let hits = take_hits();
    assert!(hits.contains(&Assumption::ControlExprArithmetic), "{hits:?}");
    assert!(hits.contains(&Assumption::VersionInheritsNearestMeasured), "{hits:?}");
    assert_eq!(text(on("26.0", OPEN_EDIT_CODE)), "Expression:Parse/OnInit");
    assert!(take_hits().contains(&Assumption::VersionInheritsNearestMeasured));
    // A measured major takes no inherited mark.
    assert_eq!(text(on("28.5", OPEN_EDIT_CODE)), "Expression:Parse/OnInit");
    assert!(!take_hits().contains(&Assumption::VersionInheritsNearestMeasured));
}
