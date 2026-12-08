//! A part without a source table whose procedure, called from its host, runs `CurrPage.Update` (al-runner issue 10340,
//! `pages::part_kept_view` → `pages::no_source_part_pins`). The runner panicked reading the part's Rec, and the panic stopped
//! every later test in its codeunit. The neighbor app (tests/neighbors/10340-sourceless-part-kept-view) holds the reporter's
//! repro under other names: it runs under assumption `sourceless-part-own-update`, line for line. One change to its pages,
//! or a route the reporter did not measure, is refused, and the tests after a refused one still run.

use al_builtins::assumptions::Assumption::SourcelessPartOwnUpdate as A;
use al_testrun::Outcome;

const PAGES: &str = include_str!("../../../../tests/neighbors/10340-sourceless-part-kept-view/src/Pages.al");
const TESTS: &str = include_str!("../../../../tests/neighbors/10340-sourceless-part-kept-view/src/Tests.al");

/// The codeunit of the neighbor app that runs the reporter's test.
const REPORTER: &str = "NSP Action Update";

/// The one test of `codeunit` in `pages` with the neighbor tests and `extra`, with its outcome and marks.
fn only_test_in(pages: &str, extra: &str, codeunit: &str) -> (Outcome, Vec<al_builtins::assumptions::Assumption>) {
    let mut outcomes = al_testkit::outcomes_and_marks_in(&format!("{pages}{TESTS}{extra}"), codeunit);
    assert_eq!(outcomes.len(), 1, "{codeunit}: {outcomes:?}");
    let (_, outcome, marks) = outcomes.remove(0);
    (outcome, marks)
}

/// `outcome` is a refusal by the gate of al-runner issue 10340 whose reason says `saying`, and `marks` lack the assumption;
/// `what` names the case in a failure.
fn assert_refused_by_the_gate(
    what: &str,
    outcome: &Outcome,
    marks: &[al_builtins::assumptions::Assumption],
    saying: &str,
) {
    assert!(
        matches!(outcome, Outcome::NotRun(why) if why.contains("al-runner issue 10340") && why.contains(saying)),
        "{what}: {outcome:?}"
    );
    assert!(!marks.contains(&A), "{what}: {marks:?}");
}

/// The reason of the gate's refusal (`no_source_part_own_update`, no_source_part_pins.rs) when the pages are no measured
/// cell's.
const PAGES_NO_CELL_MEASURES: &str = "on pages no cell of";
/// The reason of the gate's refusal when the pages are a cell's but the route, action or control is not measured on them.
const ROUTE_THE_CELL_DOES_NOT_MEASURE: &str = "the cell of these pages does not measure";

/// The one test of `codeunit` in `pages` with the neighbor tests and `extra` is refused by the gate of al-runner issue
/// 10340 for reason `saying`, and it is not marked with the assumption.
fn assert_refused_in(pages: &str, extra: &str, codeunit: &str, saying: &str) {
    let (outcome, marks) = only_test_in(pages, extra, codeunit);
    assert_refused_by_the_gate(codeunit, &outcome, &marks, saying);
}

/// The neighbor pages with `from` replaced by `to` once.
fn changed(from: &str, to: &str) -> String {
    assert!(PAGES.contains(from), "{from}");
    PAGES.replacen(from, to, 1)
}

/// The reporter's test on the neighbor pages with `from` replaced by `to` is refused: the pages are no cell's.
fn assert_change_refused(from: &str, to: &str) {
    assert_refused_in(&changed(from, to), "", REPORTER, PAGES_NO_CELL_MEASURES);
}

/// The reporter's repro, under other names: the part shows the row's text, as the reporter saw on BC.
#[test]
fn the_reporters_repro_shows_the_text_under_the_assumption() {
    let (outcome, marks) = only_test_in(PAGES, "", REPORTER);
    assert!(matches!(outcome, Outcome::Pass), "{outcome:?}");
    assert_eq!(marks, vec![A]);
}

/// The reporter's part with one more statement in the procedure that runs the Update.
#[test]
fn a_statement_more_in_the_parts_procedure_is_refused() {
    assert_change_refused(
        "        MessageText := NewMessage;\n",
        "        MessageText := NewMessage;\n        MessageText := MessageText;\n",
    );
}

/// The reporter's part asking for Update(true).
#[test]
fn the_parts_update_true_is_refused() {
    assert_change_refused(
        "        MessageText := NewMessage;\n        CurrPage.Update(false);",
        "        MessageText := NewMessage;\n        CurrPage.Update(true);",
    );
}

/// The reporter's part of PageType Card: no cell measures one.
#[test]
fn a_card_type_part_is_refused() {
    assert_change_refused(
        "page 79901 \"NSP Message Part\"\n{\n    PageType = CardPart;",
        "page 79901 \"NSP Message Part\"\n{\n    PageType = Card;",
    );
}

/// The reporter's part with a part of its own.
#[test]
fn a_part_with_parts_is_refused() {
    assert_change_refused(
        "                Caption = 'Message Text';\n            }\n",
        "                Caption = 'Message Text';\n            }\n            part(Child; \"NSP Quiet Part\") { ApplicationArea = All; }\n",
    );
}

/// The reporter's host with one more control.
#[test]
fn a_control_more_on_the_host_is_refused() {
    assert_change_refused(
        "                field(Message; Rec.Message) { ApplicationArea = All; }\n            }\n        }\n        area(FactBoxes)",
        "                field(Message; Rec.Message) { ApplicationArea = All; }\n                field(Other; Rec.\"No.\") { ApplicationArea = All; }\n            }\n        }\n        area(FactBoxes)",
    );
}

/// The reporter's host of a page type no cell over the reporter's table measures.
#[test]
fn a_host_of_an_unmeasured_page_type_is_refused() {
    assert_change_refused(
        "    PageType = List;\n    SourceTable = \"NSP Row\";",
        "    PageType = ListPlus;\n    SourceTable = \"NSP Row\";",
    );
}

/// The reporter's host serving its rows from its own OnFindRecord.
#[test]
fn a_host_with_on_find_record_is_refused() {
    assert_change_refused(
        "}\n\npage 79903",
        "\n    trigger OnFindRecord(Which: Text): Boolean\n    begin\n        exit(Rec.Find(Which));\n    end;\n}\n\npage 79903",
    );
}

/// The reporter's host serving its rows from its own OnNextRecord.
#[test]
fn a_host_with_on_next_record_is_refused() {
    assert_change_refused(
        "}\n\npage 79903",
        "\n    trigger OnNextRecord(Steps: Integer): Integer\n    begin\n        exit(Rec.Next(Steps));\n    end;\n}\n\npage 79903",
    );
}

/// The reporter's table with one more field.
#[test]
fn a_field_more_in_the_table_is_refused() {
    assert_change_refused(
        "        field(2; Message; Text[100]) { }\n",
        "        field(2; Message; Text[100]) { }\n        field(3; Extra; Integer) { }\n",
    );
}

/// A subscriber to the OnAfterGetCurrRecordEvent of the reporter's part.
#[test]
fn a_subscriber_to_the_parts_event_is_refused() {
    const SUBSCRIBER: &str = r#"
codeunit 79920 "NSP Part Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NSP Message Part", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure OnPartAfterGetCurrRecord()
    begin
    end;
}
"#;
    assert_refused_in(PAGES, SUBSCRIBER, REPORTER, PAGES_NO_CELL_MEASURES);
}

/// A page extension that adds an OnAfterGetCurrRecord to the reporter's host, and one that adds it to the part: the probe's
/// page-extension cells (cells 19 and 27) are not compared line for line, so both are refused.
#[test]
fn a_page_extension_on_the_host_or_the_part_is_refused() {
    const HOST_EXTENSION: &str = r#"
pageextension 79921 "NSP Row List Ext" extends "NSP Row List"
{
    trigger OnAfterGetCurrRecord()
    begin
    end;
}
"#;
    const PART_EXTENSION: &str = r#"
pageextension 79922 "NSP Message Part Ext" extends "NSP Message Part"
{
    trigger OnAfterGetCurrRecord()
    begin
    end;
}
"#;
    assert_refused_in(PAGES, HOST_EXTENSION, REPORTER, PAGES_NO_CELL_MEASURES);
    assert_refused_in(PAGES, PART_EXTENSION, REPORTER, PAGES_NO_CELL_MEASURES);
}

/// The reporter's pages on routes the reporter did not measure: OpenEdit, and Page.Run trapped by the test.
#[test]
fn a_route_the_reporter_did_not_measure_is_refused() {
    assert_refused_in(PAGES, "", "NSP OpenEdit Refused", ROUTE_THE_CELL_DOES_NOT_MEASURE);
    assert_refused_in(PAGES, "", "NSP Trapped Run Refused", ROUTE_THE_CELL_DOES_NOT_MEASURE);
}

/// A test codeunit `name` (id `id`) with one test whose body runs `steps` on the reporter's host, `handlers` after it.
fn reporter_route(id: u32, name: &str, vars: &str, steps: &str, handler_attr: &str, handlers: &str) -> String {
    format!(
        r#"
codeunit {id} "{name}"
{{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    {handler_attr}
    procedure Route()
    var
        Check: Codeunit "NSP Check";
        {vars}
    begin
        Check.SeedRows();
        {steps}
    end;
{handlers}
}}
"#
    )
}

/// The ModalPageHandler of the reporter's host: its one action on the first row.
const REPORTER_MODAL_HANDLER: &str = r#"
    [ModalPageHandler]
    procedure RowListHandler(var RowList: TestPage "NSP Row List")
    begin
        RowList.First();
        RowList.ShowMessage.Invoke();
    end;"#;

/// The reporter's pages on the other routes the probe measures on its own List only: OpenNew, a Page variable's Run()
/// trapped by the test, and Page.RunModal answered by a ModalPageHandler.
#[test]
fn the_probes_other_routes_on_the_reporters_pages_are_refused() {
    let routes = [
        reporter_route(
            79923,
            "NSP OpenNew Refused",
            "RowList: TestPage \"NSP Row List\";",
            "RowList.OpenNew();\n        RowList.ShowMessage.Invoke();",
            "",
            "",
        ),
        reporter_route(
            79924,
            "NSP Page Var Run Refused",
            "RowList: TestPage \"NSP Row List\";\n        RowListPage: Page \"NSP Row List\";",
            "RowList.Trap();\n        RowListPage.Run();\n        RowList.First();\n        RowList.ShowMessage.Invoke();",
            "",
            "",
        ),
        reporter_route(
            79925,
            "NSP Modal Refused",
            "",
            "Page.RunModal(Page::\"NSP Row List\");",
            "[HandlerFunctions('RowListHandler')]",
            REPORTER_MODAL_HANDLER,
        ),
    ];
    for (extra, name) in routes
        .iter()
        .zip(["NSP OpenNew Refused", "NSP Page Var Run Refused", "NSP Modal Refused"])
    {
        assert_refused_in(PAGES, extra, name, ROUTE_THE_CELL_DOES_NOT_MEASURE);
    }
}

/// The reporter's host run modally by a Page variable, without and with LookupMode(true), answered by a ModalPageHandler:
/// a Page variable's RunModal is a route no cell measures, so it is refused in both. The lookup itself (`still_as_opened`)
/// is pinned on a measured route by `the_probes_row_list_opened_as_a_lookup_by_a_used_run_modal_is_refused`; a switch by
/// the built-in Edit or View action, the other way out of it, is refused before it on a List with a part (corpus PR 1467).
#[test]
fn a_page_variables_run_modal_on_the_reporters_pages_is_refused_with_or_without_lookup_mode() {
    for (id, name, lookup) in [
        (79921, "NSP Var Modal Refused", ""),
        (
            79927,
            "NSP Var Lookup Refused",
            "RowListPage.LookupMode(true);\n        ",
        ),
    ] {
        let extra = reporter_route(
            id,
            name,
            "RowListPage: Page \"NSP Row List\";",
            &format!("{lookup}RowListPage.RunModal();"),
            "[HandlerFunctions('RowListHandler')]",
            REPORTER_MODAL_HANDLER,
        );
        assert_refused_in(PAGES, &extra, name, ROUTE_THE_CELL_DOES_NOT_MEASURE);
    }
}

/// The reporter's part on a Card host with OnAfterGetCurrRecord and a part over a table: pages no cell measures.
#[test]
fn pages_no_cell_measures_are_refused() {
    assert_refused_in(PAGES, "", "NSP Card Host Refused", PAGES_NO_CELL_MEASURES);
}

/// The reporter's part inside a part of the host asks to keep no view (`keep_part_view` stops at a part of a part), so it
/// never reaches the gate: it is neither refused by it nor marked with the assumption.
#[test]
fn a_part_of_a_part_stays_off_the_gate() {
    const OUTER: &str = r#"
page 79922 "NSP Outer Part"
{
    PageType = CardPart;
    Editable = false;

    layout
    {
        area(Content)
        {
            part(Inner; "NSP Message Part") { ApplicationArea = All; }
        }
    }

    procedure SetMessage(NewMessage: Text)
    begin
        CurrPage.Inner.Page.SetMessage(NewMessage);
    end;
}
"#;
    let pages = changed(
        "            part(MessagePart; \"NSP Message Part\")\n            {",
        "            part(MessagePart; \"NSP Outer Part\")\n            {",
    );
    let (outcome, marks) = only_test_in(&pages, OUTER, REPORTER);
    assert!(
        !matches!(&outcome, Outcome::NotRun(why) if why.contains("10340") || why.contains("panic")),
        "{outcome:?}"
    );
    assert!(!marks.contains(&A), "{marks:?}");
}

/// A refused Update stops only its own test: the next test of the codeunit runs, served.
#[test]
fn a_refused_update_leaves_the_later_tests_of_its_codeunit_to_run() {
    const LATER: &str = r#"
codeunit 79916 "NSP Refused Then Later"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_Refused()
    var
        Check: Codeunit "NSP Check";
        RowList: TestPage "NSP Row List";
    begin
        Check.SeedRows();
        RowList.OpenEdit();
        RowList.First();
        RowList.ShowMessage.Invoke();
    end;

    [Test]
    procedure B_Later()
    var
        Check: Codeunit "NSP Check";
        RowList: TestPage "NSP Row List";
    begin
        Check.SeedRows();
        RowList.OpenView();
        RowList.First();
        RowList.ShowMessage.Invoke();
        Check.Expect(RowList.MessagePart.MessageText.Value(), 'Hello from R1');
    end;
}
"#;
    let outcomes = al_testkit::outcomes_and_marks_in(&format!("{PAGES}{TESTS}{LATER}"), "NSP Refused Then Later");
    let names: Vec<&str> = outcomes.iter().map(|(n, _, _)| n.as_str()).collect();
    assert_eq!(names, ["A_Refused", "B_Later"]);
    assert_refused_by_the_gate(
        "A_Refused",
        &outcomes[0].1,
        &outcomes[0].2,
        ROUTE_THE_CELL_DOES_NOT_MEASURE,
    );
    assert!(matches!(outcomes[1].1, Outcome::Pass), "{:?}", outcomes[1].1);
    assert!(outcomes[1].2.contains(&A), "{:?}", outcomes[1].2);
}

/// The controls never reach the gate: a part over no table whose procedure runs no Update, and a part over a table that
/// keeps its view.
#[test]
fn the_controls_pass_unmarked() {
    let outcomes = al_testkit::outcomes_and_marks_in(&format!("{PAGES}{TESTS}"), "NSP Controls");
    assert_eq!(outcomes.len(), 2, "{outcomes:?}");
    for (name, outcome, marks) in outcomes {
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
        assert!(!marks.contains(&A), "{name}: {marks:?}");
    }
}

/// A stand-in for the corpus fixture table "ALT Universal" with the code it has in a corpus run: no code of its own, one
/// table extension whose field has an OnValidate (_fixtures/tables/ALTUniversalValidated.TableExt.al:5), and a manual
/// OnAfterInsertEvent subscriber no test binds (_fixtures/events/ALTManualTableEventSubscriber.al), when `subscriber`.
fn universal(subscriber: bool) -> String {
    let sub = if subscriber {
        r#"
codeunit 79932 "NSP Manual Universal Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"ALT Universal", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsert(var Rec: Record "ALT Universal"; RunTrigger: Boolean)
    begin
    end;
}
"#
    } else {
        ""
    };
    format!(
        r#"
table 79930 "ALT Universal"
{{
    fields
    {{
        field(1; "Entry No."; Integer) {{ }}
        field(6; "Text Field"; Text[100]) {{ }}
    }}
    keys {{ key(PK; "Entry No.") {{ Clustered = true; }} }}
}}

tableextension 79931 "NSP Universal Ext" extends "ALT Universal"
{{
    fields
    {{
        field(79931; "Ext Validated"; Text[50])
        {{
            trigger OnValidate()
            begin
            end;
        }}
    }}
}}
{sub}"#
    )
}

/// Pages 62450 "TP NSU Msg Part" and 62451 "TP NSU Row List" of the corpus probe (NoSrcPartOwnUpdatePages.al:15, :62),
/// under other ids.
const PROBE_ROW_LIST: &str = r#"
page 79933 "TP NSU Msg Part"
{
    PageType = CardPart;
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(MsgText; MessageText)
            {
                ApplicationArea = All;
                Caption = 'Message Text';
            }
        }
    }

    procedure SetMessage(NewMessage: Text)
    begin
        MessageText := NewMessage;
        CurrPage.Update(false);
    end;

    procedure SetMessageSaved(NewMessage: Text)
    begin
        MessageText := NewMessage;
        CurrPage.Update(true);
    end;

    procedure SetMessageBare(NewMessage: Text)
    begin
        MessageText := NewMessage;
        CurrPage.Update();
    end;

    procedure SetMessageQuiet(NewMessage: Text)
    begin
        MessageText := NewMessage;
    end;

    var
        MessageText: Text;
}

page 79934 "TP NSU Row List"
{
    PageType = List;
    SourceTable = "ALT Universal";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(RowNo; Rec."Entry No.") { ApplicationArea = All; }
                field(HostMessage; Rec."Text Field") { ApplicationArea = All; }
                field(Note; NoteText)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.MessagePart.Page.SetMessage(NoteText);
                    end;
                }
            }
        }
        area(FactBoxes)
        {
            part(MessagePart; "TP NSU Msg Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ShowMsg)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.MessagePart.Page.SetMessage(Rec."Text Field");
                end;
            }
            action(ShowMsgSaved)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.MessagePart.Page.SetMessageSaved(Rec."Text Field");
                end;
            }
            action(ShowMsgBare)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.MessagePart.Page.SetMessageBare(Rec."Text Field");
                end;
            }
            action(ShowMsgQuiet)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.MessagePart.Page.SetMessageQuiet(Rec."Text Field");
                end;
            }
            action(ShowMsgThenError)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.MessagePart.Page.SetMessage(Rec."Text Field");
                    Error('NSU stopped after the part update');
                end;
            }
            action(ShowMsgHostUpdate)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.MessagePart.Page.SetMessage(Rec."Text Field");
                    CurrPage.Update(false);
                end;
            }
        }
    }

    var
        NoteText: Text;
}
"#;

/// A test codeunit "NSP Probe Run" with one test that seeds row 1 and runs `steps` on the probe's Row List `Host`. With
/// `handler_body`, the test names the ModalPageHandler `HostHandler` over the Row List `Host`, whose body it is.
fn probe_run(steps: &str, handler_body: Option<&str>) -> String {
    let (attr, handler) = match handler_body {
        None => (String::new(), String::new()),
        Some(body) => (
            "[HandlerFunctions('HostHandler')]".to_string(),
            format!(
                r#"
    [ModalPageHandler]
    procedure HostHandler(var Host: TestPage "TP NSU Row List")
    begin
        {body}
    end;"#
            ),
        ),
    };
    format!(
        r#"
codeunit 79935 "NSP Probe Run"
{{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    {attr}
    procedure Run()
    var
        Row: Record "ALT Universal";
        Host: TestPage "TP NSU Row List";
    begin
        Row."Entry No." := 1;
        Row."Text Field" := 'R1';
        Row.Insert();
        {steps}
    end;
{handler}
}}
"#
    )
}

/// The outcome and marks of `steps` (and the ModalPageHandler body `handler_body`, see `probe_run`) on the probe's Row
/// List over the stand-in "ALT Universal" (with its manual subscriber when `subscriber`).
fn probe_outcome(
    subscriber: bool,
    steps: &str,
    handler_body: Option<&str>,
) -> (Outcome, Vec<al_builtins::assumptions::Assumption>) {
    let source = format!(
        "{}{PROBE_ROW_LIST}{}",
        universal(subscriber),
        probe_run(steps, handler_body)
    );
    let mut outcomes = al_testkit::outcomes_and_marks_in(&source, "NSP Probe Run");
    assert_eq!(outcomes.len(), 1, "{outcomes:?}");
    let (_, outcome, marks) = outcomes.remove(0);
    (outcome, marks)
}

/// The probe's Row List cell on two measured route and ask pairs: NoSrcPartOwnUpdate.al:112, OpenView with ShowMsg, where the
/// part shows the text; and :222, OpenEdit with the Note control's OnValidate, served (a part read while the host holds the
/// unsaved edit is refused by the dirty-host part-read rule, as in that cell, so it is not read here). Both under the
/// assumption.
#[test]
fn the_probes_row_list_on_measured_routes_is_served_under_the_assumption() {
    let view = format!("Host.OpenView();\n        {SHOW_ROW_1_AND_READ_THE_PART}");
    let validate = "Host.OpenEdit();\n        Host.First();\n        Host.Note.SetValue('R1');";
    for steps in [view.as_str(), validate] {
        let (outcome, marks) = probe_outcome(true, steps, None);
        assert!(matches!(outcome, Outcome::Pass), "{steps}: {outcome:?}");
        assert_eq!(marks, vec![A], "{steps}");
    }
}

/// The probe's Row List cell with an action no measured route pairs with the route: OpenEdit with ShowMsgBare (measured
/// after OpenView only, :156) and OpenNew with ShowMsgSaved (OpenNew measured with ShowMsg only, :973).
#[test]
fn an_action_the_cell_does_not_measure_on_the_route_is_refused() {
    for steps in [
        "Host.OpenEdit();\n        Host.First();\n        Host.ShowMsgBare.Invoke();",
        "Host.OpenNew();\n        Host.ShowMsgSaved.Invoke();",
    ] {
        let (outcome, marks) = probe_outcome(true, steps, None);
        assert_refused_by_the_gate(steps, &outcome, &marks, ROUTE_THE_CELL_DOES_NOT_MEASURE);
    }
}

/// The ShowMsg action on the host's row 1, then a read of the part's text, as the OpenView cell (NoSrcPartOwnUpdate.al:112)
/// and the ModalPageHandler of the static `Page.RunModal` cell (:1012) read it; the stand-in's row 1 has the text 'R1'.
const SHOW_ROW_1_AND_READ_THE_PART: &str = "Host.First();\n        Host.ShowMsg.Invoke();\n        \
                                 if Host.MessagePart.MsgText.Value() <> 'R1' then Error('part shows %1', Host.MessagePart.MsgText.Value());";

/// The probe's Row List cell on the static `Page.RunModal` called as a statement, its ModalPageHandler invoking the action
/// (NoSrcPartOwnUpdate.al:995): served under the assumption, the part showing the row's text.
#[test]
fn the_probes_row_list_on_a_static_run_modal_statement_is_served_under_the_assumption() {
    let (outcome, marks) = probe_outcome(
        true,
        "Page.RunModal(Page::\"TP NSU Row List\");",
        Some(SHOW_ROW_1_AND_READ_THE_PART),
    );
    assert!(matches!(outcome, Outcome::Pass), "{outcome:?}");
    assert_eq!(marks, vec![A]);
}

/// The same static `Page.RunModal` with its return value used: the platform opens the page as a lookup, a host no longer
/// as the cell (NoSrcPartOwnUpdate.al:995) opened it, so the part's Update is refused. The served statement-form test
/// above runs the same handler on the same pages, so that lookup is the one difference (the `still_as_opened` check).
#[test]
fn the_probes_row_list_opened_as_a_lookup_by_a_used_run_modal_is_refused() {
    let (outcome, marks) = probe_outcome(
        true,
        "if Page.RunModal(Page::\"TP NSU Row List\") = Action::LookupOK then;",
        Some(SHOW_ROW_1_AND_READ_THE_PART),
    );
    assert_refused_by_the_gate("used RunModal", &outcome, &marks, ROUTE_THE_CELL_DOES_NOT_MEASURE);
}

/// The probe's Row List cell over an "ALT Universal" whose code is not the fixture's (no manual subscriber): refused.
#[test]
fn a_universal_table_without_the_fixtures_code_is_refused() {
    let (outcome, marks) = probe_outcome(
        false,
        "Host.OpenView();\n        Host.First();\n        Host.ShowMsg.Invoke();",
        None,
    );
    assert_refused_by_the_gate(
        "universal without the fixture's code",
        &outcome,
        &marks,
        PAGES_NO_CELL_MEASURES,
    );
}
