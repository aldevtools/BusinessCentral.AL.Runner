//! A TestPage local to the test method that is still open when the test ends closes then: OnQueryClosePage runs with the
//! action OK and then OnClosePage, a Confirm in it goes to the test's ConfirmHandler, and a veto (the trigger answers false)
//! does not fail the test; a global TestPage is not closed (corpus:"LT Y47 QC Left Open";
//! al-runner issue 6587). Two pages left open close in reverse order of their declaration.

use al_sema::workspace::AppSource;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};
use al_testrun::{CaseId, Outcome};

const SRC: &str = r#"
table 50570 "TEC Card" { fields { field(1; "Code"; Code[10]) { } field(2; Enabled; Boolean) { } } keys { key(PK; "Code") { Clustered = true; } } }
codeunit 50571 "TEC Log"
{
    SingleInstance = true;
    var Log: Text;
    procedure Add(T: Text) begin Log += T + ';'; end;
    procedure Get(): Text begin exit(Log); end;
}
page 50570 "TEC Card"
{
    PageType = Card;
    SourceTable = "TEC Card";
    UsageCategory = None;
    layout { area(Content) { field("Code"; Rec."Code") { } field(Enabled; Rec.Enabled) { } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var L: Codeunit "TEC Log";
    begin
        L.Add('qcp:' + Format(CloseAction));
        if not Rec.Enabled then
            if not Confirm('The card is not enabled. Are you sure you want to exit?', true) then
                exit(false);
    end;
    trigger OnClosePage()
    var L: Codeunit "TEC Log";
    begin
        L.Add('close');
    end;
}
page 50571 "TEC Card Two"
{
    PageType = Card;
    SourceTable = "TEC Card";
    UsageCategory = None;
    layout { area(Content) { field("Code"; Rec."Code") { } } }
    trigger OnClosePage()
    var L: Codeunit "TEC Log";
    begin
        L.Add('close2');
    end;
}
codeunit 50570 "TEC Test"
{
    Subtype = Test;
    var Reply: Boolean; GlobalPage: TestPage "TEC Card";

    [Test]
    [HandlerFunctions('ConfirmHandler')]
    procedure A_ClosingAtEndOfTestAsksToConfirm()
    var R: Record "TEC Card"; P: TestPage "TEC Card";
    begin
        Reply := true;
        R."Code" := 'A'; R.Insert();
        P.OpenEdit();
        P.GoToRecord(R);
    end;

    [Test]
    procedure B_TheCloseRanAfterTheEarlierTest()
    var L: Codeunit "TEC Log";
    begin
        if L.Get() <> 'qcp:OK;close;' then Error('log %1', L.Get());
    end;

    [Test]
    [HandlerFunctions('ConfirmHandler')]
    procedure C_AVetoAtTheEndDoesNotFailTheTest()
    var R: Record "TEC Card"; P: TestPage "TEC Card";
    begin
        Reply := false;
        R."Code" := 'C'; R.Insert();
        P.OpenView();
        P.GoToRecord(R);
    end;

    [Test]
    procedure D_AGlobalTestPageStaysOpen()
    var R: Record "TEC Card";
    begin
        R."Code" := 'D'; R.Enabled := true; R.Insert();
        GlobalPage.OpenView();
        GlobalPage.GoToRecord(R);
    end;

    [Test]
    procedure E_TheGlobalTestPageIsStillOpen()
    var L: Codeunit "TEC Log";
    begin
        if GlobalPage."Code".Value <> 'D' then Error('code %1', GlobalPage."Code".Value);
        if L.Get() <> 'qcp:OK;close;qcp:OK;' then Error('log %1', L.Get());
        GlobalPage.Close();
    end;

    [Test]
    procedure F_TwoOpenPagesAtTheEndCloseInReverseDeclarationOrder()
    var R: Record "TEC Card"; P: TestPage "TEC Card"; Q: TestPage "TEC Card Two";
    begin
        R."Code" := 'F'; R.Enabled := true; R.Insert();
        P.OpenView();
        P.GoToRecord(R);
        Q.OpenView();
    end;

    [Test]
    procedure G_TheTwoPagesClosedInReverseOrderOfDeclaration()
    var L: Codeunit "TEC Log";
    begin
        if not L.Get().EndsWith('close2;qcp:OK;close;') then Error('log %1', L.Get());
    end;

    [ConfirmHandler]
    procedure ConfirmHandler(Question: Text; var R: Boolean)
    begin
        R := Reply;
    end;
}
"#;

fn run(src: &str) -> CorpusRuntime {
    CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "main".into(),
            name: "main".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), src.into())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions::default(),
    )
}

#[test]
fn an_open_local_testpage_closes_when_the_test_ends() {
    let rt = run(SRC);
    for name in [
        "A_ClosingAtEndOfTestAsksToConfirm",
        "B_TheCloseRanAfterTheEarlierTest",
        "C_AVetoAtTheEndDoesNotFailTheTest",
        "D_AGlobalTestPageStaysOpen",
        "E_TheGlobalTestPageIsStillOpen",
    ] {
        let o = rt.first_outcome(&CaseId {
            codeunit: 50570,
            name: name.into(),
        });
        assert_eq!(o, Outcome::Pass, "{name}: {o:?}");
    }
    // A veto of the pinned close (corpus:"LT Y47 QC Left Open") stays a clean pass.
    let c = CaseId {
        codeunit: 50570,
        name: "C_AVetoAtTheEndDoesNotFailTheTest".into(),
    };
    assert!(rt.assumptions_in("", &c).is_empty(), "{:?}", rt.assumptions_in("", &c));
    // Two pages left open close in reverse order of their declaration (corpus:"LT Y86 Close Order"
    // Y86_T01..): the test is a clean pass and the next test reads the log.
    for name in [
        "F_TwoOpenPagesAtTheEndCloseInReverseDeclarationOrder",
        "G_TheTwoPagesClosedInReverseOrderOfDeclaration",
    ] {
        let f = CaseId {
            codeunit: 50570,
            name: name.into(),
        };
        assert_eq!(rt.first_outcome(&f), Outcome::Pass, "{name}");
        assert!(
            rt.assumptions_in("", &f).is_empty(),
            "{name}: {:?}",
            rt.assumptions_in("", &f)
        );
    }
}

/// What only the held-host rule does is flagged: closing a page the pinned rules leave open, and swallowing an error of an
/// OnQueryClosePageEvent subscriber.
const HELD: &str = r#"
table 50580 "TEH Row" { fields { field(1; "Code"; Code[10]) { } } keys { key(PK; "Code") { Clustered = true; } } }
page 50580 "TEH Trigger Card"
{
    PageType = Card;
    SourceTable = "TEH Row";
    UsageCategory = None;
    layout { area(Content) { field("Code"; Rec."Code") { } } }
    trigger OnClosePage()
    begin
    end;
}
page 50581 "TEH Bare Card"
{
    PageType = Card;
    SourceTable = "TEH Row";
    UsageCategory = None;
    layout { area(Content) { field("Code"; Rec."Code") { } } }
}
codeunit 50581 "TEH Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"TEH Trigger Card", OnQueryClosePageEvent, '', false, false)]
    local procedure Raise()
    begin
        Error('from the subscriber');
    end;
}
codeunit 50580 "TEH Test"
{
    Subtype = Test;

    [Test]
    procedure A_ErrorOfAQueryCloseSubscriber()
    var P: TestPage "TEH Trigger Card";
    begin
        P.OpenView();
    end;

    [Test]
    procedure B_PageOnlyTheHeldRuleCloses()
    var P: TestPage "TEH Bare Card";
    begin
        P.OpenView();
    end;
}
"#;

#[test]
fn the_held_host_rule_flags_what_only_it_does() {
    let rt = run(HELD);
    for name in ["A_ErrorOfAQueryCloseSubscriber", "B_PageOnlyTheHeldRuleCloses"] {
        let c = CaseId {
            codeunit: 50580,
            name: name.into(),
        };
        assert_eq!(rt.first_outcome(&c), Outcome::Pass, "{name}");
        assert!(!rt.assumptions_in("", &c).is_empty(), "{name}");
    }
}

/// A `TestPage.Close()` that raised ends the page for the client: the test end runs no trigger of it, also on a page the
/// pinned rules close (corpus-pr2432:"R2 H5 Parts" `Doc_tpclose_value_p_mod`, `Card_tpclose_value_p_mod`).
const RAISED: &str = r#"
table 50590 "TER Row" { fields { field(1; "Code"; Code[10]) { } field(2; Name; Text[30]) { } } keys { key(PK; "Code") { Clustered = true; } } }
codeunit 50592 "TER Log"
{
    SingleInstance = true;
    var T: Text;
    procedure Add(S: Text) begin T += S + ';'; end;
    procedure Get(): Text begin exit(T); end;
}
page 50590 "TER Doc"
{
    PageType = Document;
    SourceTable = "TER Row";
    UsageCategory = None;
    layout { area(Content) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { } } }
    trigger OnModifyRecord(): Boolean
    var L: Codeunit "TER Log";
    begin
        L.Add('mod');
        Error('no');
    end;

    trigger OnClosePage()
    var L: Codeunit "TER Log";
    begin
        L.Add('close');
    end;
}
codeunit 50590 "TER Test"
{
    Subtype = Test;

    [Test]
    procedure A_CloseRaises()
    var R: Record "TER Row"; P: TestPage "TER Doc";
    begin
        R."Code" := 'A'; R.Insert();
        P.OpenEdit();
        P.GoToRecord(R);
        P.Name.SetValue('x');
        asserterror P.Close();
    end;

    [Test]
    procedure B_NothingRanAtTheEnd()
    var L: Codeunit "TER Log";
    begin
        if L.Get() <> 'mod;' then Error('log %1', L.Get());
    end;
}
"#;

#[test]
fn a_page_whose_test_close_raised_does_not_close_again() {
    let rt = run(RAISED);
    for name in ["A_CloseRaises", "B_NothingRanAtTheEnd"] {
        let c = CaseId {
            codeunit: 50590,
            name: name.into(),
        };
        assert_eq!(
            rt.first_outcome(&c),
            Outcome::Pass,
            "{name}: {:?}",
            rt.first_outcome(&c)
        );
    }
    let a = CaseId {
        codeunit: 50590,
        name: "A_CloseRaises".into(),
    };
    assert!(!rt.assumptions_in("", &a).is_empty());
}
