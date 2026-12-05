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
    only_test_with("", codeunit)
}

/// The one test of `codeunit` in the neighbor app with `extra` objects, with its outcome and marks.
fn only_test_with(extra: &str, codeunit: &str) -> (Outcome, Vec<al_builtins::assumptions::Assumption>) {
    let mut outcomes = al_testkit::outcomes_and_marks_in(&format!("{PAGES}{TESTS}{extra}"), codeunit);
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

/// The neighbor's sourceless part as page `id` `name` of `page_type`, with `trigger` declared after its procedures.
fn message_part(id: u32, name: &str, page_type: &str, trigger: &str) -> String {
    PAGES[PAGES.find("page 79901").unwrap()..PAGES.find("page 79902").unwrap()]
        .replace("page 79901 \"NSP Message Part\"", &format!("page {id} \"{name}\""))
        .replace("PageType = CardPart;", &format!("PageType = {page_type};"))
        .replace(
            "    var\n        MessageText: Text;",
            &format!("{trigger}\n    var\n        MessageText: Text;"),
        )
}

/// A host over no table of `page_type` with the sourceless FactBox and an action that calls its Update(false), and the test
/// codeunit `test_id` `test` whose one test opens it with `open` and invokes the action (a page over no table has no row
/// to move to).
fn no_source_host(id: u32, name: &str, page_type: &str, test_id: u32, test: &str, open: &str) -> String {
    format!(
        r#"
page {id} "{name}"
{{
    PageType = {page_type};
    UsageCategory = None;

    layout
    {{
        area(Content)
        {{
            group(General)
            {{
                field(HostNote; HostNote) {{ ApplicationArea = All; }}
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
                    CurrPage.MessagePart.Page.SetMessage('Hello from the host');
                end;
            }}
        }}
    }}

    var
        HostNote: Text;
}}

codeunit {test_id} "{test}"
{{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NoSrcHost_Action_UpdateFalse()
    var
        Host: TestPage "{name}";
    begin
        Host.{open}();
        Host.ShowMessage.Invoke();
    end;
}}
"#
    )
}

/// A test codeunit whose one test opens `host` with OpenView, moves to the first row and invokes ShowMessage.
fn open_view_test(id: u32, name: &str, host: &str) -> String {
    opened_test(id, name, host, "OpenView")
}

/// A test codeunit whose one test opens `host` with `open`, moves to the first row and invokes ShowMessage.
fn opened_test(id: u32, name: &str, host: &str, open: &str) -> String {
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
        Host.{open}();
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
    let part = message_part(79940, "NSP List Message Part", "List", "");
    let host = host_with(79941, "NSP List Part Host", "").replace("\"NSP Message Part\"", "\"NSP List Message Part\"");
    let extra = part + &host + &open_view_test(79942, "NSP List Part Refused", "NSP List Part Host");
    assert_refused(&extra, "NSP List Part Refused");
}

/// A host of a page type the probe does not measure over no table: a ListPlus.
#[test]
fn a_host_of_an_unmeasured_page_type_is_refused() {
    let extra = no_source_host(
        79943,
        "NSP NoSrc ListPlus Host",
        "ListPlus",
        79944,
        "NSP ListPlus Refused",
        "OpenView",
    );
    assert_refused(&extra, "NSP ListPlus Refused");
}

/// A host of a page type the probe does not measure over a table: a NavigatePage.
#[test]
fn a_host_over_a_table_of_an_unmeasured_page_type_is_refused() {
    let host = PAGES[PAGES.find("page 79904").unwrap()..]
        .replace("page 79904 \"NSP Row Card\"", "page 79960 \"NSP Row Navigate\"")
        .replace("PageType = Card;", "PageType = NavigatePage;");
    const TEST: &str = r#"
codeunit 79961 "NSP Navigate Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NavigateHost_Action_UpdateFalse()
    var
        Check: Codeunit "NSP Check";
        Host: TestPage "NSP Row Navigate";
    begin
        Check.SeedRows();
        Host.OpenView();
        Host.ShowMessage.Invoke();
    end;
}
"#;
    assert_refused(&(host + TEST), "NSP Navigate Refused");
}

/// A route other than OpenView on a host over no table: OpenEdit on a Card over no table.
#[test]
fn a_route_other_than_open_view_on_a_host_over_no_table_is_refused() {
    let extra = no_source_host(
        79962,
        "NSP NoSrc Card Host",
        "Card",
        79963,
        "NSP NoSrc OpenEdit Refused",
        "OpenEdit",
    );
    assert_refused(&extra, "NSP NoSrc OpenEdit Refused");
}

/// A part with PageType = Card: the probe observes it but asserts nothing yet.
#[test]
fn a_card_type_part_is_refused() {
    let part = message_part(79951, "NSP Card Message Part", "Card", "");
    let host = host_with(79952, "NSP Card Part Host", "").replace("\"NSP Message Part\"", "\"NSP Card Message Part\"");
    let extra = part + &host + &open_view_test(79953, "NSP Card Part Refused", "NSP Card Part Host");
    assert_refused(&extra, "NSP Card Part Refused");
}

/// The ListPart `name` (page `id`) with `trigger`, on a List host over a table (page `id + 1`, `name` + " Host").
fn list_part_on_list_host(id: u32, name: &str, trigger: &str) -> String {
    let host = host_with(id + 1, &format!("{name} Host"), "").replace("\"NSP Message Part\"", &format!("\"{name}\""));
    message_part(id, name, "ListPart", trigger) + &host
}

/// A ListPart is measured once: its field outside a repeater, no trigger, on a List over a table after OpenView.
#[test]
fn a_list_part_in_its_measured_shape_shows_the_text_under_the_assumption() {
    const TEST: &str = r#"
codeunit 79950 "NSP ListPart Served"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ListPartHost_Action_UpdateFalse()
    var
        Check: Codeunit "NSP Check";
        Host: TestPage "NSP Msg ListPart Host";
    begin
        Check.SeedRows();
        Host.OpenView();
        Host.First();
        Host.ShowMessage.Invoke();
        Check.Expect(Host.MessagePart.MessageText.Value(), 'Hello from R1');
    end;
}
"#;
    let extra = list_part_on_list_host(79948, "NSP Msg ListPart", "") + TEST;
    let (outcome, marks) = only_test_with(&extra, "NSP ListPart Served");
    assert!(matches!(outcome, Outcome::Pass), "{outcome:?}");
    assert_eq!(marks, vec![A]);
}

/// A ListPart outside its measured shape: with a trigger, or on a route other than OpenView.
#[test]
fn a_list_part_outside_its_measured_shape_is_refused() {
    let trigger = "
    trigger OnAfterGetCurrRecord()
    begin
        MessageText := MessageText;
    end;
";
    let extra = list_part_on_list_host(79954, "NSP Trig ListPart", trigger)
        + &open_view_test(79956, "NSP Trig ListPart Refused", "NSP Trig ListPart Host");
    assert_refused(&extra, "NSP Trig ListPart Refused");
    let extra = list_part_on_list_host(79957, "NSP Edit ListPart", "")
        + &opened_test(79959, "NSP Edit ListPart Refused", "NSP Edit ListPart Host", "OpenEdit");
    assert_refused(&extra, "NSP Edit ListPart Refused");
}

/// A sourceless part inside a part asks to keep no view (`keep_part_view` stops at a part of a part), so it never reaches
/// the gate: it is neither refused by it nor marked with the assumption.
#[test]
fn a_part_of_a_part_stays_off_the_gate() {
    const EXTRA: &str = r#"
page 79964 "NSP Outer Part"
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
    let host = host_with(79965, "NSP Outer Host", "").replace("\"NSP Message Part\"", "\"NSP Outer Part\"");
    let extra = EXTRA.to_string() + &host + &open_view_test(79966, "NSP Outer Test", "NSP Outer Host");
    let (outcome, marks) = only_test_with(&extra, "NSP Outer Test");
    assert!(
        !matches!(&outcome, Outcome::NotRun(why) if why.contains("10340") || why.contains("panic")),
        "{outcome:?}"
    );
    assert!(!marks.contains(&A), "{marks:?}");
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
