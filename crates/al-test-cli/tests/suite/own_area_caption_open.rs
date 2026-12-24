//! Own-area CaptionClass texts of a page's source table fields (al-runner issues 7410 and 7431, `literal_caption_open.rs` and
//! `own_area_control_caption_pinned` in al-vm): the Card shape record/captions/CaptionClassOwnArea.al:587-633 pins resolves the
//! literal texts at the open, the pages of :315-357 show a subscriber's caption for an expression. Every neighbor keeps main's
//! answer of BC 28.5 for the neighbors is asserted per shape.

use crate::user_reports::run_with_deps;
use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;
use al_testkit::{blocked, compile};
use al_testrun::isolation::TestIsolation;

const FIXTURE: &str = include_str!("../fixtures/own-area-literal-open.al");

/// What the pinned Card gives it (corpus:"CCA Own Area Tests"/OwnArea_Issue7410_Card_LiteralCaptionReadTwice).
const PINNED_LITERAL: &str = "open=(TSTL|2,1)(TSTM|2,1) r1=[R[2,1]] ev=none r2=[R[2,1]] ev=none";

/// Main's moment for a literal: the event of a field is raised at its first caption read.
const AT_FIRST_READ: &str = "open=none r1=[R[2,1]] ev=(TSTL|2,1) r2=[R[2,1]] ev=none";

const BEFORE_LITERAL_OPEN: &str = "        Log.Take();\n        Card.OpenEdit();\n        Got := 'open='";
const AFTER_LITERAL_OPEN: &str = "        Card.OpenEdit();\n        Got := 'open=' + Log.Take();\n";
const LITERAL_FIRST_READ: &str = "        Got += ' r1=[' + Card.\"Dimension 1\".Caption() + '] ev=' + Log.Take();\n";
const LITERAL_READS: &str = "        Got += ' r1=[' + Card.\"Dimension 1\".Caption() + '] ev=' + Log.Take();\n        Got += ' r2=[' + Card.\"Dimension 1\".Caption() + '] ev=' + Log.Take();\n";
const NOT_SHOWN_FIELD: &str = "field(3; \"Not Shown\"; Decimal) { CaptionClass = 'TSTM,2,1'; }";
const EXPR_CARD_OPEN: &str = "        Log.SetExpr('TSTX,2,1');\n        Card.OpenEdit();\n";
const EXPR_CARD_READ: &str = "        Error('open=%1 cap=[%2]', Log.Take(), Card.Dyn.Caption());\n";
const EXPR_CARD_FIELDS: &str = "            field(Id; Rec.Id) { ApplicationArea = All; }\n            field(Dyn; Rec.Dyn) { ApplicationArea = All; }\n        }\n    }\n}\n\npage 50416";
const EXPR_LIST_SEED: &str = "        Row.Id := 1;\n        Row.Insert();\n        Log.SetExpr('TSTY,2,1');\n";

/// `source` with the one occurrence of `what` replaced by `with`.
fn changed(source: &str, what: &str, with: &str) -> String {
    assert_eq!(source.matches(what).count(), 1, "{what}");
    source.replacen(what, with, 1)
}

/// `source` with `line` inserted after the one occurrence of `what`.
fn after(source: &str, what: &str, line: &str) -> String {
    changed(source, what, &format!("{what}{line}"))
}

/// `source` with `line` inserted before the one occurrence of `what`.
fn before(source: &str, what: &str, line: &str) -> String {
    changed(source, what, &format!("{line}{what}"))
}

fn outcome(source: &str, test: &str) -> Outcome {
    let results = run_with_deps(&[], source);
    results
        .iter()
        .find(|(n, _)| n == test)
        .map(|(_, o)| o.clone())
        .unwrap_or_else(|| panic!("no test {test}: {results:?}"))
}

/// The outcome of `test` in codeunit T of `source`, and the assumption ids its run passed through.
fn outcome_and_hits(source: &str, test: &str) -> (Outcome, Vec<Assumption>) {
    let l = compile(source);
    let engine = al_vm::Engine::new(l.program.clone(), blocked(&l));
    let oi = l
        .program
        .objects
        .iter()
        .position(|o| o.name == "T")
        .expect("codeunit T");
    let mut hits = Vec::new();
    let outcomes = al_testrun::runtime::run_codeunit_full(
        &engine,
        &l,
        oi,
        None,
        TestIsolation::Codeunit,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut hits,
        None,
        al_testrun::host::RunClock::begin(),
    );
    let got = outcomes
        .into_iter()
        .find(|(n, _)| n == test)
        .unwrap_or_else(|| panic!("no test {test}"))
        .1;
    let ids = hits
        .into_iter()
        .filter(|(n, _): &(String, Vec<Assumption>)| n == test)
        .flat_map(|(_, h)| h)
        .collect();
    (got, ids)
}

/// `test` gives `expected`, the answer of BC 28.5 for `shape`; with `flagged` its run passes through the assumption whose probe
/// measures it.
pub(crate) fn assert_measured(source: &str, test: &str, expected: Outcome, flagged: bool, shape: &str) {
    let (got, hits) = outcome_and_hits(source, test);
    assert_eq!(got, expected, "{shape}");
    assert_eq!(
        hits.contains(&Assumption::CaptionClassFieldLanguage),
        flagged,
        "{shape}: {hits:?}"
    );
}

/// The pinned Card (CaptionClassOwnArea.al:587-633, al-runner issue 7410) and the own-area expression on the pinned Card and List
/// (:315-357, al-runner issue 7431).
#[test]
fn own_area_literal_classes_resolve_at_the_open_of_the_pinned_card() {
    let results = run_with_deps(&[], FIXTURE);
    let named = |name: &str| results.iter().find(|(n, _)| n == name).map(|(_, o)| o.clone());
    assert_eq!(named("LiteralReads"), Some(Outcome::Fail(PINNED_LITERAL.into())));
    assert_eq!(
        named("ExpressionRead"),
        Some(Outcome::Fail("open=(TSTX|2,1) cap=[R[2,1]]".into()))
    );
    assert_eq!(
        named("ListExpressionRead"),
        Some(Outcome::Fail(
            "open=(TSTY|2,1) r1=[R[2,1]] ev=none r2=[R[2,1]] ev=none".into()
        ))
    );
}

/// A Card that is not the pinned one keeps main's moment, with no assumption id: with a page or table property, a field that is
/// not a normal enabled field, a table with another row, an empty table and another language at the open. BC 28.5 raises these
/// events at the open (local probe of runner PR 11326, cells Lit_*); issue 11452 serves that once a corpus case pins it.
#[test]
fn own_area_literal_classes_outside_the_pinned_card_keep_main_moment() {
    let usage = "    UsageCategory = None;\n    layout\n    {\n        area(Content)\n        {\n            field(Id; Rec.Id) { ApplicationArea = All; }\n            field(\"Dimension 1\"";
    let field = |props: &str| {
        changed(
            FIXTURE,
            NOT_SHOWN_FIELD,
            &format!("field(3; \"Not Shown\"; Decimal) {{ CaptionClass = 'TSTM,2,1'; {props} }}"),
        )
    };
    let seed = "        Row.Id := 1;\n        Row.Insert();\n        Log.Take();\n        Card.OpenEdit();";
    for (shape, source) in [
        (
            "Editable = false",
            changed(FIXTURE, usage, &format!("    Editable = false;\n{usage}")),
        ),
        (
            "page Caption",
            changed(FIXTURE, usage, &format!("    Caption = 'Other';\n{usage}")),
        ),
        (
            "empty table",
            changed(
                FIXTURE,
                "        Row.Id := 1;\n        Row.Insert();\n        Log.Take();\n        Card.OpenEdit();",
                "        Log.Take();\n        Card.OpenEdit();",
            ),
        ),
        (
            "two rows",
            changed(
                FIXTURE,
                seed,
                &format!("        Row.Id := 2;\n        Row.Insert();\n{seed}"),
            ),
        ),
        ("Enabled = false", field("Enabled = false;")),
        ("FlowFilter", field("FieldClass = FlowFilter;")),
        (
            "ObsoleteState = Pending",
            field("ObsoleteState = Pending; ObsoleteReason = 'x';"),
        ),
        ("field Caption", field("Caption = 'Shown';")),
        (
            "table property",
            changed(
                FIXTURE,
                "table 50411 \"Own Area Literal Row\"\n{\n    DataClassification = SystemMetadata;\n",
                "table 50411 \"Own Area Literal Row\"\n{\n    DataClassification = SystemMetadata;\n    DataPerCompany = false;\n",
            ),
        ),
        (
            "GlobalLanguage 1031 before the open",
            before(FIXTURE, BEFORE_LITERAL_OPEN, "        GlobalLanguage(1031);\n"),
        ),
    ] {
        assert_measured(
            &source,
            "LiteralReads",
            Outcome::Fail(AT_FIRST_READ.into()),
            false,
            shape,
        );
    }
}

/// A manual OnResolveCaptionClass subscriber that never answers, bound by the test before the open, keeps the pinned Card's
/// result: the open raises the static subscriber once per field, the reads raise nothing (corpus PR 1942,
/// tests/al-language/record/captions/CaptionClassOwnAreaBinding.al:379 Bind_D_TestBindsSilentCaptionSubscriber), under the
/// assumption `own-area-caption-bound-subscriber`.
#[test]
fn own_area_literal_classes_with_a_silent_subscriber_bound_before_the_open_resolve_at_the_open() {
    let manual = "codeunit 50417 \"Own Area Manual\"\n{\n    EventSubscriberInstance = Manual;\n    [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Caption Class\", 'OnResolveCaptionClass', '', true, true)]\n    local procedure OnResolve(CaptionArea: Text; CaptionExpr: Text; Language: Integer; var Caption: Text; var Resolved: Boolean)\n    begin\n    end;\n}\n";
    let bound = format!(
        "{manual}{}",
        before(FIXTURE, BEFORE_LITERAL_OPEN, "        BindSubscription(Manual);\n").replacen(
            "        Card: TestPage \"Own Area Literal Card\";\n",
            "        Card: TestPage \"Own Area Literal Card\";\n        Manual: Codeunit \"Own Area Manual\";\n",
            1
        )
    );
    let (got, hits) = outcome_and_hits(&bound, "LiteralReads");
    assert_eq!(got, Outcome::Fail(PINNED_LITERAL.into()));
    assert!(hits.contains(&Assumption::OwnAreaCaptionBoundSubscriber), "{hits:?}");
}

/// OpenView as the first open of the Card raises at the open too (corpus:"LT WC Ext Caption Resolve"/WcPageOpen_UndisplayedFieldOfTheSameTable
/// WcPageOpen_UndisplayedFieldOfTheSameTable `log-open`; corpus:"CCA Own Area Tests"/OwnArea_Issue7410_Card_LiteralCaptionReadTwice OpenView as the second open).
#[test]
fn own_area_literal_classes_resolve_at_a_first_open_view_of_the_pinned_card() {
    let source = changed(
        FIXTURE,
        "        Card.OpenEdit();\n        Got",
        "        Card.OpenView();\n        Got",
    );
    assert_eq!(outcome(&source, "LiteralReads"), Outcome::Fail(PINNED_LITERAL.into()));
}

/// On a page that is not the pinned Card a text the session holds under another language keeps main's open, which translates
/// nothing; BC translates both texts there (local probe of runner PR 11326 on BC 28.5, r5 cell Open_OtherLanguageHeld, issue
/// 11452). So does a subscriber of UI Helper Triggers' CaptionClassTranslate (r4 cell Open_UiHelperSub, issue 11433). The test
/// reads no caption.
#[test]
fn own_area_literal_open_with_a_held_text_or_a_ui_helper_subscriber() {
    let id_only = changed(
        FIXTURE,
        LITERAL_READS,
        "        Got += ' id=' + Format(Card.Id.AsInteger());\n",
    );
    let other_language = before(
        &id_only,
        "        Log.Take();\n        Card.OpenEdit();",
        "        GlobalLanguage(1031);\n        Got := 'fc=[' + Row.FieldCaption(\"Dimension 1\") + '] ev=' + Log.Take();\n        GlobalLanguage(1033);\n",
    )
    .replacen("        Got := 'open=' + Log.Take();\n", "        Got += ' open=' + Log.Take();\n", 1);
    assert_measured(
        &other_language,
        "LiteralReads",
        Outcome::Fail("fc=[R[2,1]] ev=(TSTL|2,1) open=none id=1".into()),
        false,
        "a text held under another language",
    );
    let ui_helper = format!(
        "codeunit 50418 \"Own Area UI Sub\" {{ [EventSubscriber(ObjectType::Codeunit, Codeunit::\"UI Helper Triggers\", 'CaptionClassTranslate', '', false, false)] local procedure OnTranslate(Language: Integer; CaptionExpr: Text[1024]; var Caption: Text[1024]) begin end; }}\n{}",
        id_only.replacen(
            "        Card: TestPage \"Own Area Literal Card\";\n",
            "        Card: TestPage \"Own Area Literal Card\";\n        UiSub: Codeunit \"Own Area UI Sub\";\n",
            1
        )
    );
    assert_eq!(
        outcome(&ui_helper, "LiteralReads"),
        Outcome::Fail("open=none id=1".into())
    );
}

/// After the open, `Caption()` shows the open's text and raises nothing, also after calls the pinned test does not have: a Next, a
/// SetValue, a failed SetValue, a filter, a language or binding change and SelectLatestVersion (local probe of runner PR 11326 on
/// BC 28.5, cells Read_*).
#[test]
fn own_area_literal_read_after_other_calls_shows_the_text_of_the_open() {
    let unbound = "codeunit 50417 \"Own Area Manual\"\n{\n    EventSubscriberInstance = Manual;\n    [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Caption Class\", 'OnResolveCaptionClass', '', true, true)]\n    local procedure OnResolve(CaptionArea: Text; CaptionExpr: Text; Language: Integer; var Caption: Text; var Resolved: Boolean)\n    begin\n    end;\n}\n";
    let with_manual = |src: String| {
        format!(
            "{unbound}{}",
            src.replacen(
                "        Card: TestPage \"Own Area Literal Card\";\n",
                "        Card: TestPage \"Own Area Literal Card\";\n        Manual: Codeunit \"Own Area Manual\";\n",
                1
            )
        )
    };
    for (shape, source) in [
        (
            "Next before the first read",
            after(FIXTURE, AFTER_LITERAL_OPEN, "        Card.Next();\n"),
        ),
        (
            "Next between the reads",
            after(FIXTURE, LITERAL_FIRST_READ, "        Card.Next();\n"),
        ),
        (
            "failed SetValue before the read",
            after(
                FIXTURE,
                AFTER_LITERAL_OPEN,
                "        asserterror Card.\"Dimension 1\".SetValue('abc');\n",
            ),
        ),
        (
            "SetValue before the first read",
            after(
                FIXTURE,
                AFTER_LITERAL_OPEN,
                "        Card.\"Dimension 1\".SetValue(5);\n",
            ),
        ),
        (
            "filter before the read",
            after(FIXTURE, AFTER_LITERAL_OPEN, "        Card.Filter.SetFilter(Id, '1');\n"),
        ),
        (
            "GlobalLanguage after the open",
            after(FIXTURE, AFTER_LITERAL_OPEN, "        GlobalLanguage(1031);\n"),
        ),
        (
            "BindSubscription after the open",
            with_manual(after(
                FIXTURE,
                AFTER_LITERAL_OPEN,
                "        BindSubscription(Manual);\n",
            )),
        ),
        (
            "SelectLatestVersion after the open",
            after(FIXTURE, AFTER_LITERAL_OPEN, "        SelectLatestVersion();\n"),
        ),
    ] {
        assert_measured(
            &source,
            "LiteralReads",
            Outcome::Fail(PINNED_LITERAL.into()),
            true,
            shape,
        );
    }
}

/// An own-area expression shows the text its open gave on pages and after calls outside the pins too (local probe of runner PR
/// 11326 on BC 28.5, r5 cells Expr_*, for the List r4 cells Expr_ListTwoRows and Expr_ListOpenEdit).
#[test]
fn own_area_expression_caption_on_other_pages_shows_the_text_of_the_open() {
    let second_row = "        Row.Id := 2;\n        Row.Insert();\n";
    for (shape, test, source) in [
        (
            "Card OpenView",
            "ExpressionRead",
            changed(
                FIXTURE,
                EXPR_CARD_OPEN,
                "        Log.SetExpr('TSTX,2,1');\n        Card.OpenView();\n",
            ),
        ),
        (
            "Card with a group",
            "ExpressionRead",
            changed(
                FIXTURE,
                EXPR_CARD_FIELDS,
                "            group(G)\n            {\n                field(Id; Rec.Id) { ApplicationArea = All; }\n                field(Dyn; Rec.Dyn) { ApplicationArea = All; }\n            }\n        }\n    }\n}\n\npage 50416",
            ),
        ),
        (
            "table trigger",
            "ExpressionRead",
            changed(
                FIXTURE,
                "    local procedure DynCc(): Text",
                "    trigger OnModify()\n    begin\n    end;\n\n    local procedure DynCc(): Text",
            ),
        ),
        (
            "page Caption",
            "ExpressionRead",
            changed(
                FIXTURE,
                "    SourceTable = \"Own Area Expr Row\";\n    UsageCategory = None;\n    layout\n    {\n        area(Content)\n        {\n            field(Id",
                "    SourceTable = \"Own Area Expr Row\";\n    UsageCategory = None;\n    Caption = 'Other';\n    layout\n    {\n        area(Content)\n        {\n            field(Id",
            ),
        ),
        (
            "Next before the read",
            "ExpressionRead",
            before(FIXTURE, EXPR_CARD_READ, "        Card.Next();\n"),
        ),
        (
            "Next to a second row before the read",
            "ExpressionRead",
            before(
                &before(FIXTURE, EXPR_CARD_READ, "        Card.Next();\n"),
                EXPR_CARD_OPEN,
                second_row,
            ),
        ),
        (
            "SetValue before the read",
            "ExpressionRead",
            before(FIXTURE, EXPR_CARD_READ, "        Card.Dyn.SetValue(5);\n"),
        ),
        (
            "another language before the read",
            "ExpressionRead",
            before(FIXTURE, EXPR_CARD_READ, "        GlobalLanguage(1031);\n"),
        ),
        (
            "List with two rows",
            "ListExpressionRead",
            before(FIXTURE, EXPR_LIST_SEED, second_row),
        ),
        (
            "List OpenEdit",
            "ListExpressionRead",
            changed(FIXTURE, "        List.OpenView();\n", "        List.OpenEdit();\n"),
        ),
    ] {
        let expected = match test {
            "ExpressionRead" => "open=(TSTX|2,1) cap=[R[2,1]]",
            _ => "open=(TSTY|2,1) r1=[R[2,1]] ev=none r2=[R[2,1]] ev=none",
        };
        assert_measured(&source, test, Outcome::Fail(expected.into()), true, shape);
    }
}

/// The open of a page whose CaptionClass expressions leave nothing behind (al-runner issue 7431's Card,
/// corpus:"CCA Own Area Tests"/OwnArea_Issue7431_Card_StrSubstNoOverLabel, two expression fields with different texts) runs the empty-record runs with no
/// reader of their count: the pass is not flagged with `page-open-caption-class-empty-record-count`.
#[test]
fn own_area_expression_open_whose_runs_leave_nothing_is_not_flagged() {
    let source = changed(
        FIXTURE,
        "        field(2; Dyn; Decimal) { Caption = 'Dyn Caption'; CaptionClass = DynCc(); }\n",
        "        field(2; Dyn; Decimal) { Caption = 'Dyn Caption'; CaptionClass = DynCc(); }\n        field(3; Dyn2; Decimal) { Caption = 'Dyn2 Caption'; CaptionClass = 'TSTZ,' + DynCc(); }\n",
    );
    let (got, hits) = outcome_and_hits(&source, "ExpressionRead");
    assert_eq!(
        format!("{got:?}"),
        format!("{:?}", Outcome::Fail("open=(TSTX|2,1) cap=[R[2,1]]".into()))
    );
    assert!(
        !hits.contains(&Assumption::PageOpenCaptionClassEmptyRecordCount),
        "{hits:?}"
    );
}

/// `FieldCaption` of a literal class without a comma that no subscriber answers is in no corpus case: the read carries the
/// assumption (`field_caption_checked` in al-vm's translations/class_field.rs).
#[test]
fn a_field_caption_of_a_literal_class_without_a_comma_is_flagged() {
    let source = r#"
codeunit 42 "Caption Class" { [IntegrationEvent(false, false)] procedure OnResolveCaptionClass(CaptionArea: Text; CaptionExpr: Text; Language: Integer; var Caption: Text; var Resolved: Boolean) begin end; }

table 50411 "No Comma Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Named; Decimal) { CaptionClass = 'TSTNC'; }
    }
}

codeunit 50415 T
{
    Subtype = Test;

    [Test]
    procedure Read()
    var
        Row: Record "No Comma Row";
    begin
        Error('cap=%1', Row.FieldCaption(Named));
    end;
}
"#;
    assert_measured(
        source,
        "Read",
        Outcome::Fail("cap=TSTNC".into()),
        true,
        "a literal without a comma",
    );
}
