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

/// What the probe did not measure keeps a refusal of its own: HideValue (it fails at the value read, not built), a Visible in
/// a nested group, on a group, a ListPart's or a Worksheet's repeater, a control bound to a variable, an Editable read
/// after OpenView of a List, an Enabled after OpenView of a Card, an Editable on a page with OnFindRecord or with OnOpenPage
/// opened by OpenView, and an Editable on a page that opens on no row.
#[test]
fn shapes_the_probe_did_not_measure_are_refused() {
    let nested = "group(Inner) { field(D; Rec.D) { Visible = (Rec.Id div One) < 0; } }";
    let cases = [
        src("Card", true, "HideValue = (Rec.Id div One) < 0;", "", READ_VISIBLE),
        src("Card", true, "", "", READ_VISIBLE).replace("field(D; Rec.D) { ApplicationArea = All;  }", nested),
        src("Card", true, "", "", READ_VISIBLE)
            .replace("group(General) {", "group(General) { Visible = (One + 1) > 0;"),
        src("ListPart", false, "Visible = (Rec.Id div One) >= 0;", "", READ_VISIBLE),
        src("Worksheet", false, "Visible = (Rec.Id div One) >= 0;", "", READ_VISIBLE),
        src("Card", true, "Visible = (Rec.Id div One) < 0;", "", READ_VISIBLE)
            .replace("field(D; Rec.D)", "field(D; One)"),
        src(
            "List",
            false,
            "Editable = (Rec.Id div One) >= 0;",
            "",
            &OPEN_EDIT_CODE.replace("OpenEdit", "OpenView"),
        ),
        src(
            "Card",
            true,
            "Enabled = (Rec.Id div One) >= 0;",
            "",
            &OPEN_EDIT_CODE.replace("OpenEdit", "OpenView"),
        ),
        src(
            "Card",
            true,
            "Editable = (Rec.Id div One) >= 0;",
            "trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;",
            OPEN_EDIT_CODE,
        ),
        src(
            "Card",
            true,
            "Editable = (Rec.Id div One) >= 0;",
            "trigger OnOpenPage() begin end;",
            &OPEN_EDIT_CODE.replace("OpenEdit", "OpenView"),
        ),
        src("Card", true, "Editable = (Rec.Id div One) >= 0;", "", OPEN_EDIT_CODE).replace("R.Insert();", ""),
        // Review round: a Visible that reads on 29 keeps the trigger and part limits; issue 8660's control on the same page;
        // both kinds on one page; a List that opens on no row.
        src(
            "Card",
            true,
            "Visible = (Rec.Id div One) < 0;",
            "trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;",
            READ_VISIBLE,
        ),
        src("Card", true, "Visible = (Rec.Id div One) < 0;", "", READ_VISIBLE).replace(
            "field(N; Rec.N)",
            "field(X; Rec.Id + 1) { Visible = Rec.Id > 0; } field(N; Rec.N)",
        ),
        src(
            "Card",
            true,
            "Visible = (Rec.Id div One) < 0; Editable = (Rec.Id + One) > 0;",
            "",
            READ_VISIBLE,
        ),
        src("List", false, "Visible = (Rec.Id div One) >= 0;", "", READ_VISIBLE).replace("R.Insert();", ""),
    ];
    for s in cases {
        refused(&s);
    }
}

/// A page extension's control, and a page with an extension: no cell has one.
#[test]
fn a_page_extension_is_refused() {
    let base = src("Card", true, "Visible = (Rec.Id div One) < 0;", "", READ_VISIBLE);
    let with_ext = format!("{base}\npageextension 69954 \"CA Ext\" extends \"CA Page\" {{ }}");
    refused(&with_ext);
    let plain = src("Card", true, "", "", READ_VISIBLE);
    let ext_control = format!(
        "{plain}\npageextension 69954 \"CA Ext\" extends \"CA Page\" {{ layout {{ addlast(General) {{ field(X; Rec.N) {{ ApplicationArea = All; Visible = (Rec.Id div One) < 0; }} }} }} }}"
    );
    match run(&ext_control) {
        Err(Signal::Unsupported(why)) => assert!(why.into_reason().contains("of a page extension"), "another refusal"),
        other => panic!("expected a refusal, got {other:?}"),
    }
}

/// The `_From29` cells' `#else` (corpus CI run 46290231137 of pull request 1706): before 29 a Visible with arithmetic fails
/// the open as an Editable does. A major the probe did not run is refused.
#[test]
fn before_29_a_visible_with_arithmetic_fails_the_open_and_an_unmeasured_major_refuses() {
    let on = |bc: &str, body: &str| {
        let s = src("Card", true, "Visible = (Rec.Id div One) < 0;", "", body);
        let mut built = al_testkit::Built::with(al_testkit::compile(&s), |e| {
            e.target = Some(al_version::Target::for_bc(al_version::BcVersion::parse(bc).unwrap()));
        });
        built.run_in("C", "Run")
    };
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
    let mut built = al_testkit::Built::with(al_testkit::compile(&s), |e| {
        e.target = Some(al_version::Target::for_bc(
            al_version::BcVersion::parse("27.5").unwrap(),
        ));
    });
    assert_eq!(text(built.run_in("C", "Run")), "Expression:Parse/OnInit,OnOpenPage");
    assert_eq!(
        text(on("28.5", &view.replace("asserterror", "R.Delete(); asserterror"))),
        "Expression:Parse/OnInit"
    );
    // A List before 29: its cells stood on a row, and the open fails before any row is read.
    let list = src("List", false, "Visible = (Rec.Id div One) >= 0;", "", &view);
    let mut built = al_testkit::Built::with(al_testkit::compile(&list), |e| {
        e.target = Some(al_version::Target::for_bc(
            al_version::BcVersion::parse("27.5").unwrap(),
        ));
    });
    match built.run_in("C", "Run") {
        Err(Signal::Unsupported(why)) => assert!(why.into_reason().contains("in a List repeater before 29")),
        other => panic!("expected a refusal, got {other:?}"),
    }
    match on("30.0", READ_VISIBLE) {
        Err(Signal::Unsupported(why)) => assert!(why.into_reason().contains("on this BC version")),
        other => panic!("expected a refusal, got {other:?}"),
    }
}
