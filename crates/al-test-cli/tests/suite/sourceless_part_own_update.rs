//! A part without a source table whose procedure, called from its host, runs `CurrPage.Update` (al-runner issue 10340,
//! `pages::part_kept_view` → `pages::no_source_events::no_source_part_own_update`). The runner panicked reading the part's
//! Rec, and the panic stopped every later test in its codeunit. The shapes the corpus probe measures run under assumption
//! `sourceless-part-own-update`; a shape it does not measure is refused, and the tests after it still run. The objects are
//! the neighbor app's (tests/neighbors/10340-sourceless-part-kept-view).

use al_builtins::assumptions::Assumption::SourcelessPartOwnUpdate as A;
use al_testrun::Outcome;

const PAGES: &str = include_str!("../../../../tests/neighbors/10340-sourceless-part-kept-view/src/Pages.al");
const TESTS: &str = include_str!("../../../../tests/neighbors/10340-sourceless-part-kept-view/src/Tests.al");

/// The one test of `codeunit`, with its outcome and marks.
fn only_test(codeunit: &str) -> (Outcome, Vec<al_builtins::assumptions::Assumption>) {
    let mut outcomes = al_testkit::outcomes_and_marks_in(&format!("{PAGES}{TESTS}"), codeunit);
    assert_eq!(outcomes.len(), 1, "{codeunit}: {outcomes:?}");
    let (_, outcome, marks) = outcomes.remove(0);
    (outcome, marks)
}

/// The reporter's shape, the part's Update(true), a host control's OnValidate, a Card host with OnAfterGetCurrRecord that
/// moves after the Update, and a host a Page variable's Run() opened, trapped.
#[test]
fn measured_shapes_show_the_text_under_the_assumption() {
    for codeunit in [
        "NSP Action Update",
        "NSP Action Update Saved",
        "NSP Validate Update",
        "NSP Move After Update",
        "NSP Trapped Variable Run",
    ] {
        let (outcome, marks) = only_test(codeunit);
        assert!(matches!(outcome, Outcome::Pass), "{codeunit}: {outcome:?}");
        assert_eq!(marks, vec![A], "{codeunit}");
    }
}

/// The one test of `codeunit` in the neighbor app with `extra` objects is refused by the gate of al-runner issue 10340,
/// and no test is marked with the assumption.
fn assert_refused(extra: &str, codeunit: &str) {
    let mut outcomes = al_testkit::outcomes_and_marks_in(&format!("{PAGES}{TESTS}{extra}"), codeunit);
    assert_eq!(outcomes.len(), 1, "{codeunit}: {outcomes:?}");
    let (_, outcome, marks) = outcomes.remove(0);
    assert!(
        matches!(&outcome, Outcome::NotRun(why) if why.contains("al-runner issue 10340")),
        "{codeunit}: {outcome:?}"
    );
    assert!(!marks.contains(&A), "{codeunit}: {marks:?}");
}

/// A List host over a table with `trigger`, the sourceless FactBox and the action that calls its Update(false).
fn host_with(id: u32, name: &str, trigger: &str) -> String {
    format!(
        r#"
page {id} "{name}"
{{
    PageType = List;
    SourceTable = "NSP Row";
    UsageCategory = None;

    layout
    {{
        area(Content)
        {{
            repeater(Rows)
            {{
                field("No."; Rec."No.") {{ ApplicationArea = All; }}
            }}
        }}
        area(FactBoxes)
        {{
            part(MessagePart; "NSP Message Part") {{ ApplicationArea = All; }}
        }}
    }}

    actions
    {{
        area(Processing)
        {{
            action(ShowMessage)
            {{
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.MessagePart.Page.SetMessage(Rec.Message);
                end;
            }}
        }}
    }}
{trigger}
}}
"#
    )
}

/// A test codeunit whose one test opens `host` with OpenView, moves to the first row and invokes ShowMessage.
fn open_view_test(id: u32, name: &str, host: &str) -> String {
    format!(
        r#"
codeunit {id} "{name}"
{{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Host_Action_UpdateFalse()
    var
        Check: Codeunit "NSP Check";
        Host: TestPage "{host}";
    begin
        Check.SeedRows();
        Host.OpenView();
        Host.First();
        Host.ShowMessage.Invoke();
    end;
}}
"#
    )
}

/// A host that serves its rows from its own OnFindRecord: no fixture of the probe declares it.
#[test]
fn a_host_with_on_find_record_is_refused() {
    let trigger = "
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;";
    let extra =
        host_with(79930, "NSP Find Host", trigger) + &open_view_test(79931, "NSP Find Refused", "NSP Find Host");
    assert_refused(&extra, "NSP Find Refused");
}

/// A host with OnNextRecord, the other trigger by which a page serves its rows from its own code.
#[test]
fn a_host_with_on_next_record_is_refused() {
    let trigger = "
    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;";
    let extra =
        host_with(79932, "NSP Next Host", trigger) + &open_view_test(79933, "NSP Next Refused", "NSP Next Host");
    assert_refused(&extra, "NSP Next Refused");
}

/// The sourceless part that runs the Update has a part of its own.
#[test]
fn a_part_with_parts_is_refused() {
    const EXTRA: &str = r#"
page 79937 "NSP Parent Part"
{
    PageType = CardPart;
    Editable = false;

    layout
    {
        area(Content)
        {
            field(MessageText; MessageText) { ApplicationArea = All; }
            part(Child; "NSP Message Part") { ApplicationArea = All; }
        }
    }

    procedure SetMessage(NewMessage: Text)
    begin
        MessageText := NewMessage;
        CurrPage.Update(false);
    end;

    var
        MessageText: Text;
}
"#;
    let host = host_with(79938, "NSP Parent Host", "").replace("\"NSP Message Part\"", "\"NSP Parent Part\"");
    let extra = EXTRA.to_string() + &host + &open_view_test(79939, "NSP Parent Refused", "NSP Parent Host");
    assert_refused(&extra, "NSP Parent Refused");
}

/// A part of a page type the probe does not measure: a List over no table.
#[test]
fn a_part_of_an_unmeasured_page_type_is_refused() {
    let part = PAGES[PAGES.find("page 79901").unwrap()..PAGES.find("page 79902").unwrap()]
        .replace(
            "page 79901 \"NSP Message Part\"",
            "page 79940 \"NSP List Message Part\"",
        )
        .replace("PageType = CardPart;", "PageType = List;");
    let host = host_with(79941, "NSP List Part Host", "").replace("\"NSP Message Part\"", "\"NSP List Message Part\"");
    let extra = part + &host + &open_view_test(79942, "NSP List Part Refused", "NSP List Part Host");
    assert_refused(&extra, "NSP List Part Refused");
}

/// A host of a page type the probe does not measure over no table: a ListPlus.
#[test]
fn a_host_of_an_unmeasured_page_type_is_refused() {
    const EXTRA: &str = r#"
page 79943 "NSP NoSrc ListPlus Host"
{
    PageType = ListPlus;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(HostNote; HostNote) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(MessagePart; "NSP Message Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ShowMessage)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.MessagePart.Page.SetMessage('Hello from the host');
                end;
            }
        }
    }

    var
        HostNote: Text;
}

codeunit 79944 "NSP ListPlus Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NoSrcListPlusHost_Action_UpdateFalse()
    var
        Host: TestPage "NSP NoSrc ListPlus Host";
    begin
        Host.OpenView();
        Host.ShowMessage.Invoke();
    end;
}
"#;
    assert_refused(EXTRA, "NSP ListPlus Refused");
}

/// OpenEdit is measured on the List over a table only, not on the Card host.
#[test]
fn a_measured_route_on_a_host_it_is_not_measured_on_is_refused() {
    const EXTRA: &str = r#"
codeunit 79945 "NSP Card OpenEdit Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CardHostOpenEdit_Action_UpdateFalse()
    var
        Check: Codeunit "NSP Check";
        RowCard: TestPage "NSP Row Card";
    begin
        Check.SeedRows();
        RowCard.OpenEdit();
        RowCard.First();
        RowCard.ShowMessage.Invoke();
    end;
}
"#;
    assert_refused(EXTRA, "NSP Card OpenEdit Refused");
}

/// A route the probe does not measure: a Page variable's RunModal in lookup mode, answered by a ModalPageHandler.
#[test]
fn a_host_on_an_unmeasured_route_is_refused() {
    const EXTRA: &str = r#"
codeunit 79946 "NSP Lookup Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('RowListHandler')]
    procedure LookupModalHost_Action_UpdateFalse()
    var
        Check: Codeunit "NSP Check";
        RowListPage: Page "NSP Row List";
    begin
        Check.SeedRows();
        RowListPage.LookupMode(true);
        RowListPage.RunModal();
    end;

    [ModalPageHandler]
    procedure RowListHandler(var RowList: TestPage "NSP Row List")
    begin
        RowList.First();
        RowList.ShowMessage.Invoke();
    end;
}
"#;
    assert_refused(EXTRA, "NSP Lookup Refused");
}

/// The Card host's mode was switched by its Edit action after OpenView: the host is no longer as it opened.
#[test]
fn a_host_whose_mode_switched_since_the_open_is_refused() {
    const EXTRA: &str = r#"
codeunit 79947 "NSP Switched Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SwitchedCardHost_Action_UpdateFalse()
    var
        Check: Codeunit "NSP Check";
        RowCard: TestPage "NSP Row Card";
    begin
        Check.SeedRows();
        RowCard.OpenView();
        RowCard.First();
        RowCard.Edit().Invoke();
        RowCard.ShowMessage.Invoke();
    end;
}
"#;
    assert_refused(EXTRA, "NSP Switched Refused");
}

/// A refused Update stops only its own test: the next test of the codeunit runs.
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
        RowCard: TestPage "NSP Row Card";
    begin
        Check.SeedRows();
        RowCard.OpenEdit();
        RowCard.First();
        RowCard.ShowMessage.Invoke();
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
    assert!(matches!(outcomes[0].1, Outcome::NotRun(_)), "{:?}", outcomes[0].1);
    assert!(matches!(outcomes[1].1, Outcome::Pass), "{:?}", outcomes[1].1);
    assert!(outcomes[1].2.contains(&A), "{:?}", outcomes[1].2);
}

/// The controls never reach the gate: no Update in the part, and a part with a source table that keeps its view.
#[test]
fn the_controls_pass_unmarked() {
    let outcomes = al_testkit::outcomes_and_marks_in(&format!("{PAGES}{TESTS}"), "NSP Controls");
    assert_eq!(outcomes.len(), 2, "{outcomes:?}");
    for (name, outcome, marks) in outcomes {
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
        assert!(!marks.contains(&A), "{name}: {marks:?}");
    }
}
