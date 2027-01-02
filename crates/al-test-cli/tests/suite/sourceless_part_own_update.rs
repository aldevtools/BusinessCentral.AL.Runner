//! A part without a source table whose procedure, called from its host, runs `CurrPage.Update` (al-runner issues 10340 and
//! 10372, `pages::part_kept_view` → `pages::no_source_part_pins`). The measured shapes are served under assumption
//! `sourceless-part-own-update`; every other shape is refused, and the tests after a refused one still run. The pages are
//! those of the neighbor app (fixtures/10340-sourceless-part-kept-view): the reporter's repro under other names.
//! The corpus cells themselves are testpage/parts/NoSrcPartOwnUpdate.al.

use al_builtins::assumptions::Assumption::SourcelessPartOwnUpdate as A;
use al_testrun::Outcome;

const PAGES: &str = include_str!("../fixtures/10340-sourceless-part-kept-view/Pages.al");
const TESTS: &str = include_str!("../fixtures/10340-sourceless-part-kept-view/Tests.al");

/// The codeunit of the neighbor app that runs the reporter's test.
const REPORTER: &str = "NSP Action Update";

/// The one test of `codeunit` in `pages` with the neighbor tests and `extra`, with its outcome and marks.
fn only_test_in(pages: &str, extra: &str, codeunit: &str) -> (Outcome, Vec<al_builtins::assumptions::Assumption>) {
    let mut outcomes = al_testkit::outcomes_and_marks_in(&format!("{pages}{TESTS}{extra}"), codeunit);
    assert_eq!(outcomes.len(), 1, "{codeunit}: {outcomes:?}");
    let (_, outcome, marks) = outcomes.remove(0);
    (outcome, marks)
}

/// `outcome` is a refusal by the gate of al-runner issue 10372, and `marks` lack the assumption; `what` names the case.
fn assert_refused_by_the_gate(what: &str, outcome: &Outcome, marks: &[al_builtins::assumptions::Assumption]) {
    assert!(
        matches!(outcome, Outcome::NotRun(why) if why.contains("in a shape no cell of") && why.contains("10372")),
        "{what}: {outcome:?}"
    );
    assert!(!marks.contains(&A), "{what}: {marks:?}");
}

/// The test of `codeunit` passes under the assumption.
fn assert_served(pages: &str, extra: &str, codeunit: &str) {
    let (outcome, marks) = only_test_in(pages, extra, codeunit);
    assert!(matches!(outcome, Outcome::Pass), "{codeunit}: {outcome:?}");
    assert_eq!(marks, vec![A], "{codeunit}");
}

fn assert_refused_in(pages: &str, extra: &str, codeunit: &str) {
    let (outcome, marks) = only_test_in(pages, extra, codeunit);
    assert_refused_by_the_gate(codeunit, &outcome, &marks);
}

/// `pages` with `from` replaced by `to` once.
fn changed_in(pages: &str, from: &str, to: &str) -> String {
    assert!(pages.contains(from), "{from}");
    pages.replacen(from, to, 1)
}

/// The neighbor pages with `from` replaced by `to` once.
fn changed(from: &str, to: &str) -> String {
    assert!(PAGES.contains(from), "{from}");
    PAGES.replacen(from, to, 1)
}

#[test]
fn the_reporters_repro_shows_the_text_under_the_assumption() {
    assert_served(PAGES, "", REPORTER);
}

/// Other routes and pages the corpus cells measure: OpenEdit, a trapped Page.Run, and a Card host with
/// OnAfterGetCurrRecord and a second part.
#[test]
fn other_measured_routes_and_hosts_are_served() {
    for codeunit in ["NSP OpenEdit Action", "NSP Trapped Run Action", "NSP Card Host Action"] {
        assert_served(PAGES, "", codeunit);
    }
}

/// The shape reads neither the part's procedure body nor the host's other controls.
#[test]
fn a_changed_body_is_served() {
    for (from, to) in [
        (
            "        MessageText := NewMessage;\n",
            "        MessageText := NewMessage;\n        MessageText := MessageText;\n",
        ),
        (
            "        MessageText := NewMessage;\n        CurrPage.Update(false);",
            "        MessageText := NewMessage;\n        CurrPage.Update(true);",
        ),
        (
            "                field(Message; Rec.Message) { ApplicationArea = All; }\n            }\n        }\n        area(FactBoxes)",
            "                field(Message; Rec.Message) { ApplicationArea = All; }\n                field(Other; Rec.\"No.\") { ApplicationArea = All; }\n            }\n        }\n        area(FactBoxes)",
        ),
    ] {
        assert_served(&changed(from, to), "", REPORTER);
    }
}

/// A part of PageType Card (BC's TestPage does not find its field), a StandardDialog host (BC's TestPage does not find its
/// actions), and hosts that serve their own rows (BC reruns those triggers after the action).
#[test]
fn unserved_page_types_and_host_find_triggers_are_refused() {
    for (from, to) in [
        (
            "page 79901 \"NSP Message Part\"\n{\n    PageType = CardPart;",
            "page 79901 \"NSP Message Part\"\n{\n    PageType = Card;",
        ),
        (
            "    PageType = List;\n    SourceTable = \"NSP Row\";",
            "    PageType = StandardDialog;\n    SourceTable = \"NSP Row\";",
        ),
        (
            "}\n\npage 79903",
            "\n    trigger OnFindRecord(Which: Text): Boolean\n    begin\n        exit(Rec.Find(Which));\n    end;\n}\n\npage 79903",
        ),
        (
            "}\n\npage 79903",
            "\n    trigger OnNextRecord(Steps: Integer): Integer\n    begin\n        exit(Rec.Next(Steps));\n    end;\n}\n\npage 79903",
        ),
    ] {
        assert_refused_in(&changed(from, to), "", REPORTER);
    }
}

/// A part with its own row trigger or event subscriber is served only on the pages of its measured cell.
#[test]
fn a_triggered_part_on_other_pages_is_refused() {
    const SUBSCRIBER: &str = r#"
codeunit 79920 "NSP Part Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NSP Message Part", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure OnPartAfterGetCurrRecord()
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
    assert_refused_in(PAGES, SUBSCRIBER, REPORTER);
    assert_refused_in(PAGES, PART_EXTENSION, REPORTER);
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

/// A Page variable's RunModal, with or without LookupMode(true), and a static RunModal whose return value is used (which
/// opens the page as a lookup) are routes no cell measures; the static statement form is measured.
#[test]
fn only_the_static_run_modal_statement_is_served_of_the_modal_routes() {
    let route = |steps: &str, vars: &str| {
        reporter_route(
            79923,
            "NSP Modal Route",
            vars,
            steps,
            "[HandlerFunctions('RowListHandler')]",
            REPORTER_MODAL_HANDLER,
        )
    };
    let statement = route("Page.RunModal(Page::\"NSP Row List\");", "");
    assert_served(PAGES, &statement, "NSP Modal Route");
    for (steps, vars) in [
        ("RowListPage.RunModal();", "RowListPage: Page \"NSP Row List\";"),
        (
            "RowListPage.LookupMode(true);\n        RowListPage.RunModal();",
            "RowListPage: Page \"NSP Row List\";",
        ),
        ("if Page.RunModal(Page::\"NSP Row List\") = Action::LookupOK then;", ""),
    ] {
        assert_refused_in(PAGES, &route(steps, vars), "NSP Modal Route");
    }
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
        !matches!(&outcome, Outcome::NotRun(why) if why.contains("10372") || why.contains("panic")),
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
        RowListPage: Page "NSP Row List";
    begin
        Check.SeedRows();
        RowListPage.RunModal();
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
    let source = LATER.replace(
        "    [Test]\n    procedure A_Refused()",
        "    [Test]\n    [HandlerFunctions('RowListHandler')]\n    procedure A_Refused()",
    );
    let source = source.replace(
        "\n    [Test]\n    procedure B_Later()",
        &format!("{REPORTER_MODAL_HANDLER}\n\n    [Test]\n    procedure B_Later()"),
    );
    let outcomes = al_testkit::outcomes_and_marks_in(&format!("{PAGES}{TESTS}{source}"), "NSP Refused Then Later");
    let names: Vec<&str> = outcomes.iter().map(|(n, _, _)| n.as_str()).collect();
    assert_eq!(names, ["A_Refused", "B_Later"]);
    assert_refused_by_the_gate("A_Refused", &outcomes[0].1, &outcomes[0].2);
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

/// A part a page extension adds, hidden at the open and shown by the host's row trigger that fills it (the shape of the
/// NST_ExtDoc cells).
#[test]
fn a_part_shown_after_the_open_by_the_hosts_row_trigger_is_served() {
    const SHOWN_LATER: &str = include_str!("../fixtures/10340-sourceless-part-kept-view/ShownLater.al");
    assert_served(PAGES, SHOWN_LATER, "NSP Shown Later");
}

const SIBLINGS: &str = include_str!("../fixtures/10340-sourceless-part-kept-view/SiblingTriggers.al");
const SIB: &str = "NSP Sib Triggers";

const EXT_AGCR: &str = "    trigger OnAfterGetCurrRecord()\n    begin\n        ShowPart := true;";
const HAND_OVER: &str = "CurrPage.Added.Page.SetMessage(Rec.Message);";

/// `SIBLINGS` with an action of the page extension that runs `body`, invoked in place of the host's.
fn with_action(body: &str) -> String {
    with_action_in(SIBLINGS, body)
}

fn with_action_in(base: &str, body: &str) -> String {
    let action = format!(
        "    actions\n    {{\n        addlast(Processing)\n        {{\n            action(Ask)\n            {{\n                \
         ApplicationArea = All;\n\n                trigger OnAction()\n                begin\n                    \
         {body}\n                end;\n            }}\n        }}\n    }}\n\n{EXT_AGCR}"
    );
    let added = changed_in(base, EXT_AGCR, &action);
    changed_in(&added, "Doc.Noop.Invoke();", "Doc.Ask.Invoke();")
}

/// The measured shapes: the routes, hosts and siblings of the Sib_* cells, and the ask from an action's body.
#[test]
fn a_host_and_parts_with_row_triggers_are_served() {
    assert_served(PAGES, SIBLINGS, SIB);
    for (label, changed) in [
        ("OpenView", changed_in(SIBLINGS, "Doc.OpenEdit();", "Doc.OpenView();")),
        ("card", changed_in(SIBLINGS, "PageType = Document;", "PageType = Card;")),
        ("no host trigger", changed_in(SIBLINGS, HOST_AGR, "}\n\npageextension")),
        (
            "a sourceless FactBox",
            changed_in(
                SIBLINGS,
                "        area(FactBoxes)\n        {\n",
                "        area(FactBoxes)\n        {\n            part(Quiet; \"NSP Quiet Part\") { ApplicationArea = All; }\n",
            ),
        ),
        ("action", with_action(HAND_OVER)),
        ("subform only", changed_in(SIBLINGS, BOX_PART, "")),
        ("FactBox only", changed_in(SIBLINGS, LINES_PART, "")),
    ] {
        let (outcome, marks) = only_test_in(PAGES, &changed, SIB);
        assert!(matches!(outcome, Outcome::Pass), "{label}: {outcome:?}");
        assert_eq!(marks, vec![A], "{label}");
    }
}

const FACTBOXES: &str = "        area(FactBoxes)\n        {\n";
const SECOND_EXT: &str = "\npageextension 79946 \"NSP Sib Doc Ext2\" extends \"NSP Sib Doc\"\n{\n    trigger OnAfterGetCurrRecord()\n    \
begin\n    end;\n}\n";

/// `SIBLINGS` with a second part the extension adds that shows as `ShowOther` says.
fn with_second_hidden(show: &str) -> String {
    let part = changed_in(
        SIBLINGS,
        "        addlast(FactBoxes)\n        {\n",
        "        addlast(FactBoxes)\n        {\n            part(Other; \"NSP Message Part\") { ApplicationArea = All; Visible = ShowOther; }\n",
    );
    let var = changed_in(
        &part,
        "        ShowPart: Boolean;",
        "        ShowPart: Boolean;\n        ShowOther: Boolean;",
    );
    changed_in(
        &var,
        "        ShowPart := true;",
        &format!("        ShowPart := true;\n        ShowOther := {show};"),
    )
}

/// `link` with the measured pair of link fields, an Integer and a Text, in place of its one.
fn two_fields(link: &str) -> String {
    link.replace("\"No.\" = field(\"No.\")", "Num = field(Num), Message = field(Message)")
}

/// The Cnt_* cells have two and three of each thing beside the asking part, and links of two `field()` entries.
#[test]
fn more_than_one_of_each_beside_the_part_is_served() {
    let second = |of: &str, name: &str| {
        let added = changed_in(of, &format!("part({name};"), &format!("part({name}2;"));
        format!("{of}{added}")
    };
    for (label, changed) in [
        (
            "two subforms",
            changed_in(SIBLINGS, LINES_PART, &second(LINES_PART, "Lines")),
        ),
        (
            "two list FactBoxes",
            changed_in(SIBLINGS, BOX_PART, &second(BOX_PART, "Box")),
        ),
        (
            "two sourceless FactBoxes",
            changed_in(
                SIBLINGS,
                FACTBOXES,
                &format!(
                    "{FACTBOXES}            part(Quiet; \"NSP Quiet Part\") {{ ApplicationArea = All; }}\n            \
                     part(Quiet2; \"NSP Quiet Part\") {{ ApplicationArea = All; }}\n"
                ),
            ),
        ),
        ("two link fields", changed_in(SIBLINGS, BOX_LINK, &two_fields(BOX_LINK))),
        ("a second hidden part", with_second_hidden("false")),
        ("a second extension", format!("{SIBLINGS}{SECOND_EXT}")),
        (
            "three list FactBoxes",
            changed_in(
                SIBLINGS,
                BOX_PART,
                &format!(
                    "{}{}",
                    second(BOX_PART, "Box"),
                    BOX_PART.replace("part(Box;", "part(Box3;")
                ),
            ),
        ),
    ] {
        let (outcome, marks) = only_test_in(PAGES, &changed, SIB);
        assert!(matches!(outcome, Outcome::Pass), "{label}: {outcome:?}");
        assert_eq!(marks, vec![A], "{label}");
    }
}

/// No cell shows the second hidden part, or asks from the second extension.
#[test]
fn another_hidden_part_shown_or_another_extension_asking_is_refused() {
    let (outcome, marks) = only_test_in(PAGES, &with_second_hidden("true"), SIB);
    assert_refused_by_the_gate("second hidden part shown", &outcome, &marks);
    let shows = format!("ShowOther := true;\n                    {HAND_OVER}");
    let asking_action = with_action_in(&with_second_hidden("false"), &shows);
    let (outcome, marks) = only_test_in(PAGES, &asking_action, SIB);
    assert_refused_by_the_gate("shown by the asking action", &outcome, &marks);
    // Shown by an earlier action, still shown when the next one starts, hidden by the asking action before it asks.
    let earlier = changed_in(&asking_action, &format!("                    {HAND_OVER}\n"), "");
    let earlier = changed_in(&earlier, "        ShowOther := false;\n", "");
    // Only `Later` asks: not the extension's trigger, which would refuse on the visible part first.
    let earlier = changed_in(&earlier, &format!("        {HAND_OVER}\n"), "");
    let earlier = changed_in(
        &earlier,
        "Doc.Ask.Invoke();",
        "Doc.Ask.Invoke();\n        Doc.Noop.Invoke();\n        Doc.Later.Invoke();",
    );
    let later = format!(
        "            action(Later)\n            {{\n                ApplicationArea = All;\n\n                trigger OnAction()\n                \
         begin\n                    ShowOther := false;\n                    {HAND_OVER}\n                end;\n            }}\n            action(Ask)\n"
    );
    let earlier = changed_in(&earlier, "            action(Ask)\n", &later);
    let (outcome, marks) = only_test_in(PAGES, &earlier, SIB);
    assert_refused_by_the_gate("shown by an earlier action", &outcome, &marks);
    let second_asks = changed_in(SECOND_EXT, "    begin\n", &format!("    begin\n        {HAND_OVER}\n"));
    let quiet_first = changed_in(SIBLINGS, &format!("        {HAND_OVER}\n"), "");
    let (outcome, marks) = only_test_in(PAGES, &format!("{quiet_first}{second_asks}"), SIB);
    assert_refused_by_the_gate("second extension asks", &outcome, &marks);
}

/// Sib_All_AGCR_UpdTrue_GoTo_PartFollowsRow measures `Update(true)` from the extension's OnAfterGetCurrRecord.
#[test]
fn an_update_true_beside_row_triggers_is_served() {
    let saving = changed("CurrPage.Update(false);", "CurrPage.Update(true);");
    assert_served(&saving, SIBLINGS, SIB);
    let view = changed_in(SIBLINGS, "Doc.OpenEdit();", "Doc.OpenView();");
    let (outcome, marks) = only_test_in(&saving, &view, SIB);
    assert_refused_by_the_gate("Update(true) after OpenView", &outcome, &marks);
}

const BOX_PART: &str = "            part(Box; \"NSP Sib Box\")\n            {\n                ApplicationArea = All;\n                SubPageLink = \"No.\" = field(\"No.\");\n            }\n";
const LINES_PART: &str = "            part(Lines; \"NSP Sib Lines\")\n            {\n                ApplicationArea = All;\n                SubPageLink = \"No.\" = field(\"No.\");\n            }\n";
const BOX_LINK: &str = "part(Box; \"NSP Sib Box\")\n            {\n                ApplicationArea = All;\n                SubPageLink = \"No.\" = field(\"No.\")";
const LINES_LINK: &str = "part(Lines; \"NSP Sib Lines\")\n            {\n                ApplicationArea = All;\n                SubPageLink = \"No.\" = field(\"No.\")";
const HOST_AGR: &str = "    trigger OnAfterGetRecord()\n    begin\n    end;\n}\n\npageextension";
const BOX_AGCR: &str = "    trigger OnAfterGetCurrRecord()\n    begin\n    end;\n}\n\npage 79942";
const LINES_AGR: &str = "    trigger OnAfterGetRecord()\n    begin\n    end;\n}\n\npage 79941";

/// One fact changed away from the measured shape each.
#[test]
fn unmeasured_row_trigger_neighbors_are_refused() {
    let changes: [(&str, &str, String); 26] = [
        ("list plus", "PageType = Document;", "PageType = ListPlus;".into()),
        ("sibling card part", "PageType = ListPart;", "PageType = CardPart;".into()),
        ("no FactBox trigger", BOX_AGCR, "}\n\npage 79942".into()),
        ("no subform trigger", LINES_AGR, "}\n\npage 79941".into()),
        (
            "subform with both triggers",
            LINES_AGR,
            "    trigger OnAfterGetRecord()\n    begin\n    end;\n\n    trigger OnAfterGetCurrRecord()\n    begin\n    end;\n}\n\npage 79941".into(),
        ),
        (
            "subform with a find trigger",
            LINES_AGR,
            "    trigger OnFindRecord(Which: Text): Boolean\n    begin\n        exit(Rec.Find(Which));\n    end;\n}\n\npage 79941".into(),
        ),
        (
            "host's own OnAfterGetCurrRecord",
            HOST_AGR,
            "    trigger OnAfterGetRecord()\n    begin\n    end;\n\n    trigger OnAfterGetCurrRecord()\n    begin\n    end;\n}\n\npageextension".into(),
        ),
        ("no link", LINES_LINK, "part(Lines; \"NSP Sib Lines\")\n            {\n                ApplicationArea = All;\n                Caption = 'L'".into()),
        ("filter link", LINES_LINK, LINES_LINK.replace("field(\"No.\")", "filter('R*')")),
        (
            "three fields",
            BOX_LINK,
            format!("{BOX_LINK}, Message = field(Message), Extra = field(Extra)"),
        ),
        (
            "a Boolean field",
            BOX_LINK,
            BOX_LINK.replace("\"No.\" = field(\"No.\")", "Flag = field(Flag)"),
        ),
        ("a Code and a Text field", BOX_LINK, format!("{BOX_LINK}, Message = field(Message)")),
        ("const() on the subform", LINES_LINK, format!("{LINES_LINK}, Message = const('x')")),
        ("SubPageView", LINES_LINK, format!("{LINES_LINK};\n                SubPageView = sorting(\"No.\")")),
        ("host's ModifyAllowed", "PageType = Document;", "PageType = Document;\n    ModifyAllowed = false;".into()),
        ("temporary subform", "PageType = ListPart;", "PageType = ListPart;\n    SourceTableTemporary = true;".into()),
        ("UpdatePropagation on the subform", LINES_LINK, format!("{LINES_LINK};\n                UpdatePropagation = Both")),
        ("UpdatePropagation on the FactBox", BOX_LINK, format!("{BOX_LINK};\n                UpdatePropagation = Both")),
        ("const() on the FactBox", BOX_LINK, format!("{BOX_LINK}, Message = const('x')")),
        ("editable subform", "    Editable = false;\n", "".into()),
        ("subform without a row", LINES_LINK, LINES_LINK.replace("field(\"No.\")", "field(Message)")),
        ("host's InsertAllowed", "PageType = Document;", "PageType = Document;\n    InsertAllowed = false;".into()),
        (
            "ModifyAllowed from the extension",
            "extends \"NSP Sib Doc\"\n{",
            "extends \"NSP Sib Doc\"\n{\n    ModifyAllowed = false;".into(),
        ),
        ("part shown at the open", "                Visible = ShowPart;\n", "".into()),
        ("part outside the FactBoxes", "addlast(FactBoxes)", "addlast(Content)".into()),
        (
            "OnAfterGetRecord from the extension",
            EXT_AGCR,
            format!("    trigger OnAfterGetRecord()\n    begin\n    end;\n\n{EXT_AGCR}"),
        ),
    ];
    for (label, from, to) in changes {
        let (outcome, marks) = only_test_in(PAGES, &changed_in(SIBLINGS, from, &to), SIB);
        assert_refused_by_the_gate(label, &outcome, &marks);
    }
}

/// No cell asks from an action's triggers around OnAction, has the part or a sibling change visibility in the action, saves
/// from an action's ask, or has the host ask an Update of its own.
#[test]
fn unmeasured_actions_beside_row_triggers_are_refused() {
    let before_action = changed_in(
        SIBLINGS,
        EXT_AGCR,
        &format!(
            "    actions\n    {{\n        modify(Noop)\n        {{\n            trigger OnBeforeAction()\n            begin\n                \
             {HAND_OVER}\n            end;\n        }}\n    }}\n\n{EXT_AGCR}"
        ),
    );
    let first_shown = changed_in(
        &with_action(&format!("ShowPart := true;\n                    {HAND_OVER}")),
        EXT_AGCR,
        "    trigger OnAfterGetCurrRecord()\n    begin",
    );
    let hidden_sibling = changed_in(
        &changed_in(
            &with_action(&format!("HideLines := true;\n                    {HAND_OVER}")),
            "    var\n        ShowPart: Boolean;",
            "    var\n        ShowPart: Boolean;\n        HideLines: Boolean;",
        ),
        "        addlast(FactBoxes)",
        "        modify(Lines) { Visible = not HideLines; }\n        addlast(FactBoxes)",
    );
    let after_action = changed_in(&before_action, "trigger OnBeforeAction()", "trigger OnAfterAction()");
    let trapped_action = changed_in(
        SIBLINGS,
        "Doc.OpenEdit();\n        Row.Get('R2');\n        Doc.GoToRecord(Row);",
        "Doc.Trap();\n        Row.Get('R2');\n        Page.Run(Page::\"NSP Sib Doc\", Row);",
    );
    let saved_before = with_action(&format!("CurrPage.SaveRecord();\n                    {HAND_OVER}"));
    let saved_after = with_action(&format!("{HAND_OVER}\n                    CurrPage.SaveRecord();"));
    // An earlier save that a later action's start no longer shows on `save_record_called`.
    let saved_earlier = changed_in(
        &changed_in(
            &with_action(HAND_OVER),
            "            action(Ask)\n",
            "            action(Save)\n            {\n                ApplicationArea = All;\n\n                trigger OnAction()\n                \
             begin\n                    CurrPage.SaveRecord();\n                end;\n            }\n            action(Ask)\n",
        ),
        "Doc.Ask.Invoke();",
        "Doc.Save.Invoke();\n        Doc.Ask.Invoke();",
    );
    let sibling_saved = changed_in(
        &with_action(HAND_OVER),
        LINES_AGR,
        "    trigger OnOpenPage()\n    begin\n        CurrPage.SaveRecord();\n    end;\n\n    trigger OnAfterGetRecord()\n    begin\n    \
         end;\n}\n\npage 79941",
    );
    let host_update_after = with_action(&format!("{HAND_OVER}\n                    CurrPage.Update(false);"));
    let host_update_before = with_action(&format!("CurrPage.Update(false);\n                    {HAND_OVER}"));
    for (label, changed) in [
        ("OnBeforeAction", before_action),
        ("first shown by the action", first_shown),
        ("sibling hidden by the action", hidden_sibling),
        ("host update before", host_update_before),
        ("OnAfterAction", after_action),
        ("trapped run", trapped_action),
        ("host SaveRecord before", saved_before),
        ("host SaveRecord in an earlier action", saved_earlier),
        ("sibling SaveRecord before", sibling_saved),
    ] {
        let (outcome, marks) = only_test_in(PAGES, &changed, SIB);
        assert_refused_by_the_gate(label, &outcome, &marks);
    }
    let part_saved = changed(
        "    procedure SetMessage(NewMessage: Text)\n    begin\n        MessageText := NewMessage;\n        CurrPage.Update(false);",
        "    trigger OnOpenPage()\n    begin\n        CurrPage.SaveRecord();\n    end;\n\n    procedure SetMessage(NewMessage: Text)\n    begin\n        \
         MessageText := NewMessage;\n        CurrPage.Update(false);",
    );
    let (outcome, marks) = only_test_in(&part_saved, &with_action(HAND_OVER), SIB);
    assert_refused_by_the_gate("asking part SaveRecord before", &outcome, &marks);
    let saving = changed("CurrPage.Update(false);", "CurrPage.Update(true);");
    let (outcome, marks) = only_test_in(&saving, &with_action(HAND_OVER), SIB);
    assert_refused_by_the_gate("Update(true) from an action", &outcome, &marks);
    // The sibling's source holds another number of rows than one: deleted or inserted before the ask, in the action or
    // before the host moved onto the row.
    for (label, body) in [
        (
            "deleted",
            "Line.Get(Rec.\"No.\", 1);\n                    Line.Delete();",
        ),
        (
            "inserted",
            "Line.\"No.\" := Rec.\"No.\";\n                    Line.\"Line No.\" := 2;\n                    Line.Insert();",
        ),
    ] {
        let changed = changed_in(
            &with_action(&format!("{body}\n                    {HAND_OVER}")),
            "                trigger OnAction()\n                begin\n                    Line",
            "                trigger OnAction()\n                var\n                    Line: Record \"NSP Line\";\n                begin\n                    Line",
        );
        let (outcome, marks) = only_test_in(PAGES, &changed, SIB);
        assert_refused_by_the_gate(label, &outcome, &marks);
    }
    for (label, from, to) in [
        (
            "the row moved to has two lines",
            "        Line.\"No.\" := 'R2';\n        Line.Insert();",
            "        Line.\"No.\" := 'R2';\n        Line.Insert();\n        Line.\"Line No.\" := 2;\n        Line.Insert();",
        ),
        (
            "the row moved to has no line",
            "        Line.\"No.\" := 'R2';\n        Line.Insert();\n",
            "",
        ),
    ] {
        let (outcome, marks) = only_test_in(PAGES, &changed_in(SIBLINGS, from, to), SIB);
        assert_refused_by_the_gate(label, &outcome, &marks);
    }
    for (label, changed) in [
        ("host update after", host_update_after),
        ("host SaveRecord after", saved_after),
    ] {
        let (outcome, _) = only_test_in(PAGES, &changed, SIB);
        assert!(
            matches!(&outcome, Outcome::NotRun(why) if why.contains("beside row triggers")),
            "{label}: {outcome:?}"
        );
    }
}

/// The host's own OnAfterGetRecord hands the part the row: BC shows that part later than this runner does.
#[test]
fn an_update_asked_in_the_hosts_after_get_record_is_refused() {
    let asking = changed_in(
        SIBLINGS,
        "    trigger OnAfterGetRecord()\n    begin\n    end;\n}\n\npageextension",
        "    trigger OnAfterGetRecord()\n    begin\n        CurrPage.Added.Page.SetMessage(Rec.Message);\n    end;\n}\n\npageextension",
    );
    assert_refused_in(PAGES, &asking, SIB);
}

/// A stand-in for the corpus fixture table "ALT Universal" with the code it has in a corpus run: no code of its own, one
/// table extension whose field has an OnValidate (corpus:tableextension:"ALT Universal Validated Ext"), and a manual
/// OnAfterInsertEvent subscriber no test binds (corpus:"ALT Manual Table Event Sub"), when `subscriber`.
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
    assert_refused_by_the_gate("used RunModal", &outcome, &marks);
}

/// A part with a part of its own (no cell: BC's compiler rejects a part in a CardPart, AL0215).
#[test]
fn a_part_with_parts_is_refused() {
    let pages = changed(
        "                Caption = 'Message Text';\n            }\n",
        "                Caption = 'Message Text';\n            }\n            part(Child; \"NSP Quiet Part\") { ApplicationArea = All; }\n",
    );
    assert_refused_in(&pages, "", REPORTER);
}

/// Shapes next to the measured one: a ListPart, a trigger on another part of the host, the host's OnAfterGetRecord, an
/// OnAfterGetCurrRecord a page extension gives a List host, and a subscriber to the host's event.
#[test]
fn a_shape_beside_the_measured_one_is_refused() {
    let list_part = changed(
        "page 79901 \"NSP Message Part\"\n{\n    PageType = CardPart;",
        "page 79901 \"NSP Message Part\"\n{\n    PageType = ListPart;",
    );
    assert_refused_in(
        &changed_in(
            &list_part,
            "    PageType = List;\n    SourceTable = \"NSP Row\";",
            "    PageType = Card;\n    SourceTable = \"NSP Row\";",
        ),
        "",
        REPORTER,
    );
    let sibling = changed(
        "            part(MessagePart; \"NSP Message Part\")",
        "            part(Sibling; \"NSP Quiet Part\") { ApplicationArea = All; }\n            part(MessagePart; \"NSP Message Part\")",
    );
    const SIBLING_TRIGGER: &str = r#"
pageextension 79925 "NSP Quiet Part Ext" extends "NSP Quiet Part"
{
    trigger OnAfterGetCurrRecord()
    begin
    end;
}
"#;
    assert_refused_in(&sibling, SIBLING_TRIGGER, REPORTER);
    let host_agr = changed(
        "}\n\npage 79903",
        "\n    trigger OnAfterGetRecord()\n    begin\n    end;\n}\n\npage 79903",
    );
    assert_refused_in(&host_agr, "", REPORTER);
    const HOST_EXTENSION: &str = r#"
pageextension 79921 "NSP Row List Ext" extends "NSP Row List"
{
    trigger OnAfterGetCurrRecord()
    begin
    end;
}
"#;
    const HOST_SUBSCRIBER: &str = r#"
codeunit 79926 "NSP Host Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NSP Row List", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure OnHostAfterGetCurrRecord()
    begin
    end;
}
"#;
    assert_refused_in(PAGES, HOST_EXTENSION, REPORTER);
    assert_refused_in(PAGES, HOST_SUBSCRIBER, REPORTER);
}

/// A control's OnValidate is served on a measured cell's pages only: the reporter's host with an OnValidate that calls the
/// part, on the field of its Rec, is refused.
#[test]
fn a_controls_validate_on_other_pages_is_refused() {
    let pages = changed(
        "                field(Message; Rec.Message) { ApplicationArea = All; }\n",
        "                field(Message; Rec.Message)\n                {\n                    ApplicationArea = All;\n\n                    trigger OnValidate()\n                    begin\n                        CurrPage.MessagePart.Page.SetMessage(Rec.Message);\n                    end;\n                }\n",
    );
    let extra = reporter_route(
        79927,
        "NSP Validate",
        "RowList: TestPage \"NSP Row List\";",
        "RowList.OpenEdit();\n        RowList.First();\n        RowList.Message.SetValue('x');",
        "",
        "",
    );
    assert_refused_in(&pages, &extra, "NSP Validate");
}

/// A part with its own OnAfterGetCurrRecord on the pages of its measured cell (PartWithAGCR_ActionPartUpdateFalse_
/// AGCROnceAfterAction).
#[test]
fn a_triggered_part_on_its_measured_pages_is_served() {
    const CELL: &str = include_str!("../fixtures/10372-sourceless-part-update/AgcrCell.al");
    const RUN: &str = r#"
codeunit 79936 "NSP Agcr Run"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Run()
    var
        Row: Record "ALT Universal";
        Host: TestPage "TP NSU AGCR Host";
    begin
        Row."Entry No." := 1;
        Row."Text Field" := 'R1';
        Row.Insert();
        Host.OpenView();
        Host.First();
        Host.ShowMsg.Invoke();
        if Host.MessagePart.MsgText.Value() <> 'R1' then
            Error('part shows %1', Host.MessagePart.MsgText.Value());
    end;
}
"#;
    let source = format!("{}{CELL}{RUN}", universal(true));
    let mut outcomes = al_testkit::outcomes_and_marks_in(&source, "NSP Agcr Run");
    let (_, outcome, marks) = outcomes.remove(0);
    assert!(matches!(outcome, Outcome::Pass), "{outcome:?}");
    assert!(marks.contains(&A), "{marks:?}");
}

/// A triggered part nested in another part of the host refuses as a direct one does.
#[test]
fn a_triggered_part_nested_in_a_sibling_is_refused() {
    let pages = changed(
        "            part(MessagePart; \"NSP Message Part\")",
        "            part(Sibling; \"NSP Outer\") { ApplicationArea = All; }\n            part(MessagePart; \"NSP Message Part\")",
    );
    const NESTED: &str = r#"
page 79928 "NSP Outer"
{
    PageType = CardPart;

    layout
    {
        area(Content)
        {
            part(Inner; "NSP Quiet Part") { ApplicationArea = All; }
        }
    }
}

pageextension 79925 "NSP Quiet Part Ext" extends "NSP Quiet Part"
{
    trigger OnAfterGetCurrRecord()
    begin
    end;
}
"#;
    assert_refused_in(&pages, NESTED, REPORTER);
}

/// The same shape after OpenView and on a Card: the routes and hosts of the Sib_* cells. A Card opened with OpenView has
/// no cell.
#[test]
fn a_part_shown_by_the_hosts_row_trigger_on_the_sibling_cells_routes_and_hosts() {
    const SHOWN_LATER: &str = include_str!("../fixtures/10340-sourceless-part-kept-view/ShownLater.al");
    let view = changed_in(SHOWN_LATER, "        Card.OpenEdit();", "        Card.OpenView();");
    let card = changed_in(SHOWN_LATER, "    PageType = Document;", "    PageType = Card;");
    assert_served(PAGES, &view, "NSP Shown Later");
    assert_served(PAGES, &card, "NSP Shown Later");
    let card_view = changed_in(&card, "        Card.OpenEdit();", "        Card.OpenView();");
    assert_refused_in(PAGES, &card_view, "NSP Shown Later");
}

/// A second hidden part with a source table, a link over a type no cell changes, and the part's own SaveRecord after
/// its ask: each keeps the refusal.
#[test]
fn a_hidden_part_with_a_source_a_date_link_and_a_save_after_the_ask_are_refused() {
    let sourced = format!(
        "{}\npage 79947 \"NSP Src Card\"\n{{\n    PageType = CardPart;\n    SourceTable = \"NSP Row\";\n}}\n",
        changed_in(
            &with_second_hidden("false"),
            "part(Other; \"NSP Message Part\")",
            "part(Other; \"NSP Src Card\")"
        )
    );
    assert_refused_in(PAGES, &sourced, SIB);
    let date_link = changed_in(
        &changed_in(
            SIBLINGS,
            BOX_LINK,
            &BOX_LINK.replace("\"No.\" = field(\"No.\")", "Day = field(Day)"),
        ),
        "        SeedLines();\n",
        "        SeedLines();\n        Row.Get('R1');\n        Row.Day := 20260101D;\n        Row.Modify();\n        \
         Row.Get('R2');\n        Row.Day := 20260102D;\n        Row.Modify();\n",
    );
    assert_refused_in(PAGES, &date_link, SIB);
    let saving = changed(
        "CurrPage.Update(false);",
        "CurrPage.Update(false);\n        CurrPage.SaveRecord();",
    );
    let (outcome, _) = only_test_in(&saving, SIBLINGS, SIB);
    assert!(
        matches!(&outcome, Outcome::NotRun(why) if why.contains("10372")),
        "own SaveRecord: {outcome:?}"
    );
}

/// An action that sorts `"No."` down for itself, hands the row to the part and then reads in the same trigger: the gate's
/// reads of the parts' `Visible` expressions leave the per-field `SetAscending` in place
/// (corpus:"SPR Tests"/Action_SetAscending_ReadInTheSameTrigger_IsDescending).
#[test]
fn reading_a_parts_visible_keeps_the_actions_sort_direction() {
    let body = format!(
        "Rec.SetAscending(\"No.\", false);\n                    {HAND_OVER}\n                    Rec.Find('-');\n                    \
         if Rec.\"No.\" <> 'R2' then\n                        Error('ascending: %1', Rec.\"No.\");"
    );
    let shown = changed_in(
        SIBLINGS,
        LINES_LINK,
        &format!("{LINES_LINK};\n                Visible = not LinesHidden"),
    );
    let shown = changed_in(
        &shown,
        HOST_AGR,
        "    trigger OnAfterGetRecord()\n    begin\n    end;\n\n    var\n        LinesHidden: Boolean;\n}\n\npageextension",
    );
    for (label, base) in [
        ("asking part", SIBLINGS.to_string()),
        ("shown part", shown),
        ("other hidden part", with_second_hidden("false")),
    ] {
        let (outcome, marks) = only_test_in(PAGES, &with_action_in(&base, &body), SIB);
        assert!(matches!(outcome, Outcome::Pass), "{label}: {outcome:?}");
        assert_eq!(marks, vec![A], "{label}");
    }
}
