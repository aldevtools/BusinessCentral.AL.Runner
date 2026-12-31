//! Repros from outside users' issues, kept as regression tests. Each test names the issue and the corpus pin it relies on.

use al_sema::workspace::{AppKind, AppSource};
use al_test_cli::report::Outcome;
use al_test_cli::runtime::run_codeunit;
use al_vm::Engine;

/// Runs the test codeunit `T` of the workspace app `objects`. `apps` are dependency apps in order, each one
/// depending on the ones before it; the workspace app depends on all of them.
pub(crate) fn run_with_deps(apps: &[&str], objects: &str) -> Vec<(String, Outcome)> {
    let mut sources = Vec::new();
    let mut kinds = Vec::new();
    let mut ids: Vec<String> = Vec::new();
    for (i, src) in apps.iter().chain([&objects]).enumerate() {
        let id = format!("app{i}");
        sources.push(AppSource {
            id: id.clone(),
            name: id.clone(),
            dependencies: ids.clone(),
            files: vec![(format!("{id}.al"), src.to_string())],
        });
        kinds.push(if i < apps.len() {
            AppKind::Dependency
        } else {
            AppKind::Workspace
        });
        ids.push(id);
    }
    report_outcomes(sources, kinds, 0)
}

fn report_outcomes(sources: Vec<AppSource>, kinds: Vec<AppKind>, cached: usize) -> Vec<(String, Outcome)> {
    let (ws, l) = if cached > 0 {
        let set = al_sema::lower::lower_for_cache(sources[..cached].to_vec(), &Default::default(), None);
        al_sema::lower::compile_apps_cached(
            sources,
            kinds,
            &Default::default(),
            None,
            Default::default(),
            std::sync::Arc::new(set),
        )
        .unwrap_or_else(|error| panic!("the cached dependency reports can be linked: {}", error.1))
    } else {
        al_sema::lower::compile_apps(sources, kinds, &Default::default())
    };
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let oi = l.program.objects.iter().position(|o| o.name == "T").unwrap();
    let blocked = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let engine = Engine::new(l.program.clone(), blocked);
    run_codeunit(&engine, &l, oi)
}

pub(crate) fn all_pass(results: Vec<(String, Outcome)>) {
    assert!(!results.is_empty());
    for (name, outcome) in results {
        assert_eq!(outcome, Outcome::Pass, "{name}");
    }
}

/// Issue 250: the enum field that a table extension of another app adds,
/// read from a TEMPORARY record after Insert and Get, is an enum value in a Variant, also before any value is
/// assigned (that default read as no type at all before PR 260), so `IsOption` is true (the
/// type test Library Assert's AreEqual makes) and it equals the enum constant. Pins: corpus:"Test Variant Extended"/Variant_IsOption_ReturnsTrue_WhenAssignedEnum
/// (an enum in a Variant reports IsOption).
#[test]
fn issue_250_enum_field_of_extension_on_temporary_record_is_an_option() {
    let base = "table 69500 \"UR Base\" { fields { field(1; \"Document No.\"; Code[20]) { } field(2; \"Line No.\"; Integer) { } } keys { key(PK; \"Document No.\", \"Line No.\") { Clustered = true; } } }";
    {
        let fixture = "
enum 69501 \"UR Kind\" { Extensible = false; value(0; Normal) { } value(1; Other) { } }
tableextension 69501 \"UR Ext\" extends \"UR Base\" { fields { field(69501; \"UR Kind\"; Enum \"UR Kind\") { } } }";
        let main = "
codeunit 69502 T { Subtype = Test;
  [Test] procedure P() var Line: Record \"UR Base\" temporary; Kind: Enum \"UR Kind\"; V: Variant; begin
    Line.\"Document No.\" := 'REPRO'; Line.\"Line No.\" := 10000; Line.Insert();
    Line.Get('REPRO', 10000);
    V := Line.\"UR Kind\"; if not V.IsOption() then Error('default field value is not an option');
    Line.\"UR Kind\" := Kind::Other; Line.Modify(); Line.Get('REPRO', 10000);
    V := Line.\"UR Kind\"; if not V.IsOption() then Error('field is not an option');
    V := Kind::Normal; if not V.IsOption() then Error('constant is not an option');
    if Line.\"UR Kind\" <> Kind::Other then Error('not equal');
  end; }";
        all_pass(run_with_deps(&[base, fixture], main));
    }
}

/// Issue 255: `Info.SystemId(Value)` in method form sets the SystemId and `Info.SystemId()` reads it back.
/// Pin: corpus:"LT EnT ErrorInfo Props"/Create_FullOverload, corpus:"LT EnT ErrorInfo Props"/Properties_RecordId_SystemId (a SystemId round-trips).
#[test]
fn issue_255_error_info_system_id_method_form_round_trips() {
    let main = "
codeunit 69511 T { Subtype = Test;
  local procedure RoundTrip(Value: Guid): Guid var Info: ErrorInfo; begin
    Info := ErrorInfo.Create('Repro'); Info.SystemId(Value); exit(Info.SystemId());
  end;
  [Test] procedure P() var Value: Guid; begin
    Value := CreateGuid();
    if RoundTrip(Value) <> Value then Error('The error SystemId did not round-trip.');
  end; }";
    all_pass(run_with_deps(&[], main));
}

/// Issue 292: a procedure of a Page variable that never ran calls `CurrPage.Update(false)`; the call does nothing and the
/// procedure goes on. Pin: corpus:"LT Closed Update Tests"/Update_NeverRun (Update_NeverRun).
#[test]
fn issue_292_currpage_update_false_on_a_page_variable_that_never_ran_returns() {
    let main = "
table 69526 \"UR Row\" { fields { field(1; Number; Integer) { } } keys { key(PK; Number) { Clustered = true; } } }
page 69520 \"UR Unopened Part\" { PageType = ListPart; SourceTable = \"UR Row\"; SourceTableTemporary = true;
  layout { area(Content) { repeater(Rows) { field(Number; Rec.Number) { ApplicationArea = All; } } } }
  procedure RefreshBeforeOpen(): Boolean begin CurrPage.Update(false); exit(true); end; }
codeunit 69521 T { Subtype = Test;
  [Test] procedure P() var Part: Page \"UR Unopened Part\"; begin
    if not Part.RefreshBeforeOpen() then Error('The page procedure did not return.');
  end; }";
    all_pass(run_with_deps(&[], main));
}

/// Issues 293 and 5580: `SessionInformation.SqlStatementsExecuted()` answers whether it is negative (no: corpus:"Test Misc Types"/SessionInformation_SqlStatementsExecuted_NonNegative, corpus:"Test Misc Types"/SessionInformation_SqlRowsRead_NonNegative,
/// corpus:"LT BL Sql Counters"/Counters_NotNegative); an exact count is not pinned and refuses the test.
#[test]
fn issue_293_sql_statements_executed_answers_only_the_pinned_comparisons() {
    let main = "
codeunit 69522 T { Subtype = Test;
  [Test] procedure P() begin
    if SessionInformation.SqlStatementsExecuted() < 0 then Error('The SQL statement count must not be negative.');
  end;
  [Test] procedure Q() begin
    if SessionInformation.SqlStatementsExecuted() <> 3 then Error('Three statements were expected.');
  end; }";
    let results = run_with_deps(&[], main);
    assert!(
        matches!(&results[..], [(_, Outcome::Pass), (_, Outcome::NotRun(why))] if why.contains("SQL counter")),
        "{results:?}"
    );
}

/// al-runner issue 5761: the reporter's statement budget, 10 inserts and a Count right after a Commit, within (0, 100].
/// Pin: corpus:"LT BL Sql Counters"/RoSeries, corpus:"LT BL Sql Counters"/RO_Counters_StatementBudget_Repro (RO_Counters_StatementBudget_Repro, 3 statements); 11 inserts
/// are not measured and refuse.
#[test]
fn issue_5761_statement_budget_of_inserts_and_count() {
    let test = |n: u32| {
        format!(
            "
table 50124 \"Repro Row 50124\" {{ fields {{ field(1; Id; Integer) {{ }} field(2; Name; Text[30]) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
codeunit 50125 T {{ Subtype = Test; TestPermissions = Disabled;
  [Test] procedure P() var Row: Record \"Repro Row 50124\"; Before: BigInteger; After: BigInteger; Executed: BigInteger; i: Integer;
  begin
    Row.DeleteAll();
    Commit();
    Before := SessionInformation.SqlStatementsExecuted();
    for i := 1 to {n} do begin Row.Init(); Row.Id := i; Row.Name := 'Row'; Row.Insert(); end;
    if Row.Count() <> {n} then Error('Expected {n} rows.');
    After := SessionInformation.SqlStatementsExecuted();
    Executed := After - Before;
    if not ((Executed > 0) and (Executed <= 100)) then Error('The statements executed are outside the budget of 1 to 100.');
  end; }}"
        )
    };
    all_pass(run_with_deps(&[], &test(10)));
    let results = run_with_deps(&[], &test(11));
    assert!(
        matches!(&results[..], [(_, Outcome::NotRun(why))] if why.contains("SQL counter")),
        "{results:?}"
    );
}

/// Issue 297: a page extension adds to the `Creation` action area of a page that declares no actions, and a TestPage of
/// the page opens and closes. Pin: corpus:pageextension:"W1 No Actions Ext", corpus:"W1 Area Tests"/ExtensionActions_InImplicitAreas_Run (ExtensionActions_InImplicitAreas_Run: the
/// extension adds to Navigation, Creation, Reporting, Processing and Prompting of a page with no actions).
#[test]
fn issue_297_extension_adds_to_the_implicit_creation_area() {
    let main = "
table 69527 \"UR Creation Row\" { fields { field(1; Number; Integer) { } } keys { key(PK; Number) { Clustered = true; } } }
page 69523 \"UR Creation List\" { PageType = List; SourceTable = \"UR Creation Row\"; SourceTableTemporary = true;
  layout { area(Content) { repeater(Rows) { field(Number; Rec.Number) { ApplicationArea = All; } } } } }
pageextension 69524 \"UR Creation Ext\" extends \"UR Creation List\" {
  actions { addlast(Creation) { action(ProbeAction) { ApplicationArea = All; Caption = 'Probe'; } } } }
codeunit 69525 T { Subtype = Test;
  [Test] procedure P() var List: TestPage \"UR Creation List\"; begin
    List.OpenView(); List.Close();
  end; }";
    all_pass(run_with_deps(&[], main));
}

/// Found next to issue 292: `CurrPage.Close()` in a procedure of a Page variable that never ran does nothing either.
/// Pin: corpus:"LT Closed Close Tests"/Close_NeverRun (Close_NeverRun).
#[test]
fn issue_292_currpage_close_on_a_page_variable_that_never_ran_returns() {
    let main = "
table 69529 \"UR Close Row\" { fields { field(1; Number; Integer) { } } keys { key(PK; Number) { Clustered = true; } } }
page 69530 \"UR Unopened Close\" { PageType = List; SourceTable = \"UR Close Row\";
  layout { area(Content) { repeater(Rows) { field(Number; Rec.Number) { ApplicationArea = All; } } } }
  procedure CloseBeforeOpen(): Boolean begin CurrPage.Close(); exit(true); end; }
codeunit 69531 T { Subtype = Test;
  [Test] procedure P() var Pg: Page \"UR Unopened Close\"; begin
    if not Pg.CloseBeforeOpen() then Error('The page procedure did not return.');
  end; }";
    all_pass(run_with_deps(&[], main));
}

/// Issue 6043: a page extension of another app declares a `local procedure` with the name and parameter types of a
/// `protected procedure` of its base page (Customer Card's ActivateFields). alc compiles it: only an extension procedure
/// that code outside the extension can reach clashes (AL0440, must-not-compile 0003 and 0042, public against
/// protected). The reporter's repro: the extension compiles and its test runs.
#[test]
fn issue_6043_extension_local_procedure_named_like_a_protected_base_procedure_compiles() {
    let base = "table 50200 \"Repro Rec\" { fields { field(1; \"No.\"; Code[10]) { } } keys { key(PK; \"No.\") { Clustered = true; } } }
page 50201 \"Repro Card\" { PageType = Card; SourceTable = \"Repro Rec\";
    layout { area(Content) { field(\"No.\"; Rec.\"No.\") { } } }
    protected procedure ActivateFields() begin end; }";
    let ext =
        "pageextension 50300 \"Repro Card Ext\" extends \"Repro Card\" { local procedure ActivateFields() begin end; }
codeunit 50301 T { Subtype = Test; [Test] procedure Compiles() begin end; }";
    all_pass(run_with_deps(&[base], ext));
}

/// Issue 6043: which body runs. In the extension's code a bare call runs the extension's own local procedure, in the
/// base page's code the base page's protected one; a call from outside on a page variable runs the base page's public
/// procedure, as the extension's local one is not visible there. alc binds the calls that way (a probe with alc: the extension's
/// local `F(): Text` next to the base's protected `F(): Integer` makes `I := F()` in the extension a Text-to-Integer
/// error); corpus:"LT TI Same Name Tests"/TI_PageExt_LocalSameName_OpenPage, corpus:"LT TI Same Name Tests"/TI_PageExt_LocalSameName_BaseOwnCalls pins it on real BC.
#[test]
fn issue_6043_a_bare_call_runs_the_procedure_of_the_calling_object() {
    let base = "table 50200 \"Repro Rec\" { fields { field(1; \"No.\"; Code[10]) { } } keys { key(PK; \"No.\") { Clustered = true; } } }
codeunit 50202 \"Repro Log\" { SingleInstance = true; var L: Text;
    procedure Add(T: Text) begin L += T + ';'; end; procedure Take(): Text begin exit(L); end; }
page 50201 \"Repro Card\" { PageType = Card; SourceTable = \"Repro Rec\";
    protected procedure ActivateFields() var Log: Codeunit \"Repro Log\"; begin Log.Add('base'); end;
    procedure FromBase() begin ActivateFields(); end;
    procedure Shared() var Log: Codeunit \"Repro Log\"; begin Log.Add('base-shared'); end; }";
    let ext = "pageextension 50300 \"Repro Card Ext\" extends \"Repro Card\" {
    local procedure ActivateFields() var Log: Codeunit \"Repro Log\"; begin Log.Add('ext'); end;
    local procedure Shared() var Log: Codeunit \"Repro Log\"; begin Log.Add('ext-shared'); end;
    procedure FromExt() begin ActivateFields(); Shared(); end; }
codeunit 50301 T { Subtype = Test;
    [Test] procedure Calls() var P: Page \"Repro Card\"; Log: Codeunit \"Repro Log\"; begin
        P.FromBase(); P.FromExt(); P.Shared();
        if Log.Take() <> 'base;ext;ext-shared;base-shared;' then Error('got %1', Log.Take());
    end; }";
    all_pass(run_with_deps(&[base], ext));
}

/// Compiles like `run_with_deps` and returns the AL codes of the must-not-compile checks (`alcodes`) with the outcomes
/// (none when there is a code: alc does not compile the app).
fn codes_and_outcomes(apps: &[&str], objects: &str) -> (Vec<&'static str>, Vec<(String, Outcome)>) {
    let mut sources = Vec::new();
    let mut kinds = Vec::new();
    let mut ids: Vec<String> = Vec::new();
    for (i, src) in apps.iter().chain([&objects]).enumerate() {
        let id = format!("app{i}");
        sources.push(AppSource {
            id: id.clone(),
            name: id.clone(),
            dependencies: ids.clone(),
            files: vec![(format!("{id}.al"), src.to_string())],
        });
        kinds.push(if i < apps.len() {
            AppKind::Dependency
        } else {
            AppKind::Workspace
        });
        ids.push(id);
    }
    let (ws, l) = al_sema::lower::compile_apps(sources, kinds, &Default::default());
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let codes: Vec<&'static str> = al_sema::alcodes::check_workspace(&ws).iter().map(|d| d.code).collect();
    if !codes.is_empty() {
        return (codes, Vec::new());
    }
    let oi = l.program.objects.iter().position(|o| o.name == "T").unwrap();
    let blocked = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let engine = Engine::new(l.program.clone(), blocked);
    (codes, run_codeunit(&engine, &l, oi))
}

const TWIN_TABLE: &str = "table 50200 \"Repro Rec\" { fields { field(1; \"No.\"; Code[10]) { } } keys { key(PK; \"No.\") { Clustered = true; } } }
codeunit 50202 \"Repro Log\" { SingleInstance = true; var L: Text;
    procedure Add(T: Text) begin L += T + ';'; end; procedure Take(): Text begin exit(L); end; }";

/// A page (and a report) with procedure `ActivateFields` of access `base`, and the code that calls it from the base.
fn twin_base(base: &str) -> String {
    format!(
        "{TWIN_TABLE}
page 50201 \"Repro Card\" {{ PageType = Card; SourceTable = \"Repro Rec\";
    {base} procedure ActivateFields() var Log: Codeunit \"Repro Log\"; begin Log.Add('base'); end;
    procedure FromBase() begin ActivateFields(); end; }}
report 50203 \"Repro Rep\" {{ ProcessingOnly = true; dataset {{ dataitem(R; \"Repro Rec\") {{ }} }}
    {base} procedure ActivateFields() begin end; }}"
    )
}

/// Issue 6043 (the part PR 6052 left): a page extension procedure with the name and parameter types of a procedure of
/// the page it extends. alc, every access pair (`public` is no keyword), page and report extension:
/// - another app, both public or protected: the page extension compiles with warning AL0523; the report extension is
///   error AL0440;
/// - another app, `internal` on either side: both compile;
/// - the same app, both public or protected: AL0440, page and report;
/// - the same app, `internal` on either side: the declarations compile, a bare call in the extension is AL0196.
///
/// Which body a call runs is pinned only for an internal extension procedure beside a public or protected page procedure
/// of another app (corpus:"LT WD PageExt Internal Twin"); in the other shapes that compile every call of the name
/// refuses: a bare call in the base and in the extension, and a call on a page variable from outside.
#[test]
fn issue_6043_extension_procedure_named_like_a_base_procedure_compiles_as_alc_does_and_its_calls_refuse() {
    let refused = |r: &[(String, Outcome)], name: &str| {
        let o = &r
            .iter()
            .find(|(n, _)| n.ends_with(name))
            .unwrap_or_else(|| panic!("{name}: {r:?}"))
            .1;
        assert!(
            matches!(o, Outcome::NotRun(why) if why.contains("ActivateFields") && why.contains("not pinned")),
            "{name}: {o:?}"
        );
    };
    let passes = |r: &[(String, Outcome)], name: &str| {
        let o = &r
            .iter()
            .find(|(n, _)| n.ends_with(name))
            .unwrap_or_else(|| panic!("{name}: {r:?}"))
            .1;
        assert_eq!(o, &Outcome::Pass, "{name}");
    };
    // Another app.
    for (ext, base, outside) in [
        ("", "", true),
        ("", "protected", true),
        ("protected", "", true),
        ("protected", "protected", false),
        ("", "internal", true),
        ("protected", "internal", false),
        ("internal", "", true),
        ("internal", "protected", true),
        ("internal", "internal", true),
    ] {
        let both_visible = !ext.contains("internal") && !base.contains("internal");
        let page_ext = format!(
            "pageextension 50300 \"Repro Card Ext\" extends \"Repro Card\" {{
    {ext} procedure ActivateFields() var Log: Codeunit \"Repro Log\"; begin Log.Add('ext'); end;
    procedure FromExt() begin ActivateFields(); end; }}"
        );
        let outside_test = if outside {
            "[Test] procedure Outside() var P: Page \"Repro Card\"; begin P.ActivateFields(); end;"
        } else {
            ""
        };
        let tests = format!(
            "codeunit 50301 T {{ Subtype = Test;
    [Test] procedure Base() var P: Page \"Repro Card\"; begin P.FromBase(); end;
    [Test] procedure Ext() var P: Page \"Repro Card\"; begin P.FromExt(); end;
    {outside_test}
    [Test] procedure Other() begin end; }}"
        );
        let label = format!("another app, ext `{ext}`, base `{base}`");
        let (codes, r) = codes_and_outcomes(&[&twin_base(base)], &format!("{page_ext}\n{tests}"));
        assert!(codes.is_empty(), "{label}: {codes:?}");
        // An internal extension procedure beside a public or protected page procedure: the base's own call runs the base's,
        // the extension's own call its own (corpus:"LT WD PageExt Internal Twin", al-runner issue 6294). A Page variable
        // call from the extension's own app is not pinned.
        if ext == "internal" && base != "internal" {
            passes(&r, "Base");
            passes(&r, "Ext");
        } else {
            refused(&r, "Base");
            refused(&r, "Ext");
        }
        if outside {
            refused(&r, "Outside");
        }
        passes(&r, "Other");
        // The report extension of another app: AL0440 where both are visible, else it compiles.
        let rep_ext = format!(
            "reportextension 50302 \"Repro Rep Ext\" extends \"Repro Rep\" {{ {ext} procedure ActivateFields() begin end; }}"
        );
        let (codes, _) = codes_and_outcomes(&[&twin_base(base)], &format!("{rep_ext}\n{tests}"));
        let want: Vec<&str> = if both_visible { vec!["AL0440"] } else { vec![] };
        assert_eq!(codes, want, "report, {label}");
    }
    // The same app.
    for (ext, base) in [
        ("", ""),
        ("", "protected"),
        ("protected", ""),
        ("protected", "protected"),
        ("", "internal"),
        ("protected", "internal"),
        ("internal", ""),
        ("internal", "protected"),
        ("internal", "internal"),
    ] {
        let both_visible = !ext.contains("internal") && !base.contains("internal");
        let src = format!(
            "{}
pageextension 50300 \"Repro Card Ext\" extends \"Repro Card\" {{
    {ext} procedure ActivateFields() var Log: Codeunit \"Repro Log\"; begin Log.Add('ext'); end; }}
reportextension 50302 \"Repro Rep Ext\" extends \"Repro Rep\" {{ {ext} procedure ActivateFields() begin end; }}
codeunit 50301 T {{ Subtype = Test;
    [Test] procedure Base() var P: Page \"Repro Card\"; begin P.FromBase(); end;
    [Test] procedure Other() begin end; }}",
            twin_base(base)
        );
        let label = format!("same app, ext `{ext}`, base `{base}`");
        let (codes, r) = codes_and_outcomes(&[], &src);
        if both_visible {
            assert_eq!(codes, vec!["AL0440", "AL0440"], "{label}");
        } else {
            assert!(codes.is_empty(), "{label}: {codes:?}");
            refused(&r, "Base");
            passes(&r, "Other");
        }
    }
}

/// Outcomes of the test codeunit `codeunit` of a reporter's repro in fixtures/outside-fb, with the stand-in Library Assert.
fn repro_outcomes(file: &str, codeunit: &str) -> Vec<(String, Outcome)> {
    let src = format!("{}\n{}", file, include_str!("../fixtures/outside-fb/LibraryAssert.al"));
    let o = al_testkit::outcomes_in(&src, codeunit);
    assert!(!o.is_empty());
    o
}

/// Issue 6139: on a worksheet in its primary key with a ListPart and the row triggers, a second marking (from the OnDrillDown
/// or from an action, both with CurrPage.Update(false)) after row 2 lost its flag: GoToRecord of row 2 answers false and the
/// page shows row 1, the row the marking left Rec on. Measured by the reporter on BC 29; pinned by corpus writer UD
/// (pages/onopenpage-moves-rec/SuRefillKey.al:722, :753, :784 on branch al-runtime-rs-staging-ud).
#[test]
fn issue_6139_second_marking_after_the_row_lost_its_flag() {
    all_pass(repro_outcomes(
        include_str!("../fixtures/outside-fb/Issue6139.al"),
        "Reapply Probe Tests",
    ));
}

/// Issue 6141: on a worksheet in the key ByName with a ListPart and the row triggers, GoToRecord of an unmarked row after a
/// marking OnDrillDown answers false and the page stays on row 1, the row the drilldown left Rec on, after a walk over the
/// marked rows (corpus pages/onopenpage-moves-rec/SuRefillKey.al:541 TW_NameKeyWithPart_GoToRecordOfUnmarkedRow on
/// corpus master). The control, GoToRecord of Rec's row, answers true.
#[test]
fn issue_6141_goto_record_of_an_unmarked_row_with_a_part() {
    all_pass(repro_outcomes(
        include_str!("../fixtures/outside-fb/Issue6141.al"),
        "GoTo Other Row Tests",
    ));
}

/// Issue 6116: the reporter's repro (fixtures/outside-fb/Issue6116.al, with a stand-in for Library Assert) and a second test
/// codeunit that checks the exact differences BC gave the reporter. Pins: session-system/session/SkSqlBudget.al, writer TW
/// (TW_*_Counts: 1/1, 1/11, 10/10, 11/5 for the reporter's shapes) and writer TX (TX_*: the cost of each record method alone).
fn issue_6116_outcomes(exact: &str) -> Vec<(String, Outcome)> {
    let src = format!(
        "{}\n{}\n{}",
        include_str!("../fixtures/outside-fb/Issue6116.al"),
        include_str!("../fixtures/outside-fb/LibraryAssert.al"),
        ISSUE_6116_EXACT
    );
    al_testkit::outcomes_in(&src, exact)
}

const ISSUE_6116_EXACT: &str = "
// Stands in for Base Application's setup subscriber (Global Triggers asked on the first write to a table, enabling nothing for it).
codeunit 50111 \"Repro Trigger Setup\"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
    end;
}

codeunit 50110 \"Repro Exact Counts\"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        StmtsBefore: BigInteger;
        RowsBefore: BigInteger;

    local procedure Mark()
    begin
        StmtsBefore := SessionInformation.SqlStatementsExecuted();
        RowsBefore := SessionInformation.SqlRowsRead();
    end;

    local procedure Check(Stmts: BigInteger; Rows: BigInteger)
    var
        StmtsDelta: BigInteger;
        RowsDelta: BigInteger;
    begin
        StmtsDelta := SessionInformation.SqlStatementsExecuted() - StmtsBefore;
        RowsDelta := SessionInformation.SqlRowsRead() - RowsBefore;
        if (StmtsDelta <> Stmts) or (RowsDelta <> Rows) then
            Error('%1/%2, expected %3/%4', StmtsDelta, RowsDelta, Stmts, Rows);
    end;

    local procedure InsertLines(GroupCode: Code[20]; LineCount: Integer)
    var
        RuleLine: Record \"Repro Rule Line\";
        i: Integer;
    begin
        for i := 1 to LineCount do begin
            RuleLine.Init();
            RuleLine.\"Group Code\" := GroupCode;
            RuleLine.\"Line No.\" := i;
            RuleLine.Value := 'Value';
            RuleLine.Weight := i;
            RuleLine.Insert();
        end;
    end;

    [Test]
    procedure GetOfOneRow()
    var
        RuleStore: Codeunit \"Repro Rule Store\";
    begin
        InsertLines('READ1', 10);
        Mark();
        if RuleStore.ReadWeight('READ1', 5) <> 5 then Error('weight');
        Check(1, 1);
    end;

    [Test]
    procedure FilteredFindSet()
    var
        RuleStore: Codeunit \"Repro Rule Store\";
    begin
        InsertLines('READ2', 10);
        Mark();
        if RuleStore.SumWeights('READ2') <> 55 then Error('sum');
        Check(1, 11);
    end;

    [Test]
    procedure GetAndModify()
    var
        RuleStore: Codeunit \"Repro Rule Store\";
    begin
        InsertLines('WRITE1', 10);
        Mark();
        RuleStore.RaiseWeights('WRITE1', 5);
        Check(10, 10);
    end;

    [Test]
    procedure FindFirstOrInsert()
    var
        RuleStore: Codeunit \"Repro Rule Store\";
    begin
        Mark();
        if RuleStore.BuildPath('TREE1', 5) = 0 then Error('node');
        Check(11, 5);
    end;

    // Not pinned (SkSqlBudget.al TX notes): a FindSet that finds rows right after the same query found none costs one statement more
    // the first time on BC 29 SaaS. Stays refused.
    [Test]
    procedure FindSetAfterTheSameQueryFoundNothing()
    var
        RuleStore: Codeunit \"Repro Rule Store\";
    begin
        InsertLines('READ3', 10);
        if RuleStore.SumWeights('NONE') <> 0 then Error('sum');
        Mark();
        if RuleStore.SumWeights('READ3') <> 55 then Error('sum');
        Check(1, 11);
    end;
}
";

fn issue_6116_outcome(name: &str) -> Outcome {
    let o = issue_6116_outcomes("Repro Exact Counts");
    o.into_iter()
        .find(|(n, _)| n == name)
        .unwrap_or_else(|| panic!("no test {name}"))
        .1
}

#[test]
fn issue_6116_reporter_repro_passes() {
    let o = issue_6116_outcomes("Repro Sql Budget Tests");
    assert_eq!(o.len(), 4);
    for (name, outcome) in o {
        assert_eq!(outcome, Outcome::Pass, "{name}");
    }
}

#[test]
fn issue_6116_get_with_load_fields_counts() {
    assert_eq!(issue_6116_outcome("GetOfOneRow"), Outcome::Pass);
}

#[test]
fn issue_6116_filtered_find_set_counts() {
    assert_eq!(issue_6116_outcome("FilteredFindSet"), Outcome::Pass);
}

#[test]
fn issue_6116_get_and_modify_loop_counts() {
    assert_eq!(issue_6116_outcome("GetAndModify"), Outcome::Pass);
}

#[test]
fn issue_6116_find_first_or_insert_counts() {
    assert_eq!(issue_6116_outcome("FindFirstOrInsert"), Outcome::Pass);
}

#[test]
fn issue_6116_find_set_after_the_same_query_found_nothing_stays_refused() {
    let o = issue_6116_outcome("FindSetAfterTheSameQueryFoundNothing");
    assert!(
        matches!(&o, Outcome::NotRun(why) if why.contains("SQL counter")),
        "{o:?}"
    );
}

/// Issue 6129: `X::Value` where the implicit Rec has a field `X` and an enum type `X` exists too. The objects of the
/// corpus pin corpus:"LT UB Enum Type Test" (corpus branch
/// al-runtime-rs-staging-ub, bump PR 793; not in the pinned corpus yet): `body` goes into the test procedure.
fn issue_6129_objects(body: &str) -> String {
    format!(
        "enum 90250 \"LT UB Field Enum\" {{ value(0; Zero) {{ }} value(1; Both) {{ }} value(10; OnlyA) {{ }} }}
enum 90251 \"LT UB X\" {{ value(0; Zero) {{ }} value(2; Both) {{ }} value(20; OnlyX) {{ }} }}
table 90252 \"LT UB Rec\" {{
    fields {{ field(1; Id; Integer) {{ }} field(2; \"LT UB X\"; Enum \"LT UB Field Enum\") {{ }} }}
    keys {{ key(PK; Id) {{ Clustered = true; }} }}
    procedure OnlyA(): Integer begin exit(\"LT UB X\"::OnlyA.AsInteger()); end;
    procedure OnlyAText(): Text begin exit(Format(\"LT UB X\"::OnlyA)); end;
    procedure Both(): Integer begin exit(\"LT UB X\"::Both.AsInteger()); end;
    trigger OnInsert() begin Id := \"LT UB X\"::Both.AsInteger(); end;
}}
page 90254 \"LT UB Page\" {{ SourceTable = \"LT UB Rec\"; layout {{ area(Content) {{ field(Id; Rec.Id) {{ }} }} }}
    procedure PgOnlyA(): Integer begin exit(\"LT UB X\"::OnlyA.AsInteger()); end;
    procedure PgBoth(): Integer begin exit(\"LT UB X\"::Both.AsInteger()); end;
}}
codeunit 90253 \"LT UB Table No\" {{ TableNo = \"LT UB Rec\";
    procedure OnlyX(): Integer begin exit(\"LT UB X\"::OnlyX.AsInteger()); end;
    procedure OnlyXText(): Text begin exit(Format(\"LT UB X\"::OnlyX)); end;
    procedure Both(): Integer begin exit(\"LT UB X\"::Both.AsInteger()); end;
    trigger OnRun() begin Rec.Id := \"LT UB X\"::Both.AsInteger(); end;
}}
codeunit 90256 \"LT UB Global Var\" {{ TableNo = \"LT UB Rec\";
    var \"LT UB X\": Enum \"LT UB Field Enum\";
    procedure OnlyA(): Integer begin exit(\"LT UB X\"::OnlyA.AsInteger()); end;
    procedure Both(): Integer begin exit(\"LT UB X\"::Both.AsInteger()); end;
    procedure LocalOnlyA(): Integer var \"LT UB X\": Enum \"LT UB Field Enum\"; begin exit(\"LT UB X\"::OnlyA.AsInteger()); end;
    procedure LocalBoth(): Integer var \"LT UB X\": Enum \"LT UB Field Enum\"; begin exit(\"LT UB X\"::Both.AsInteger()); end;
}}
codeunit 50503 T {{ Subtype = Test;
    local procedure Eq(Expected: Variant; Actual: Variant; What: Text) begin if Format(Expected) <> Format(Actual) then Error('%1: expected %2, got %3', What, Expected, Actual); end;
    [Test] procedure Run()
    var TableNoCu: Codeunit \"LT UB Table No\"; GlobalCu: Codeunit \"LT UB Global Var\"; R: Record \"LT UB Rec\"; Pg: Page \"LT UB Page\";
    begin {body} end; }}"
    )
}

/// Issue 6129, every context of the corpus pin (EnumTypeBeforeRecField.al:141-205): in a procedure of a TableNo
/// codeunit `X` is the enum type (:142-149); in its OnRun trigger (:152-158), a table procedure (:161-168) and
/// trigger (:171-177), a page procedure (:180-187), and with a global (:190-196) or local (:199-205) variable `X`,
/// `X` is the field or variable.
#[test]
fn issue_6129_enum_type_only_in_a_procedure_of_a_tableno_codeunit() {
    let body = "Eq(20, TableNoCu.OnlyX(), 'tableno only x'); Eq('OnlyX', TableNoCu.OnlyXText(), 'tableno text');
        Eq(2, TableNoCu.Both(), 'tableno both');
        Codeunit.Run(Codeunit::\"LT UB Table No\", R); Eq(1, R.Id, 'onrun');
        Eq(10, R.OnlyA(), 'table only a'); Eq('OnlyA', R.OnlyAText(), 'table text'); Eq(1, R.Both(), 'table both');
        R.Insert(true); Eq(1, R.Id, 'oninsert');
        Eq(10, Pg.PgOnlyA(), 'page only a'); Eq(1, Pg.PgBoth(), 'page both');
        Eq(10, GlobalCu.OnlyA(), 'global only a'); Eq(1, GlobalCu.Both(), 'global both');
        Eq(10, GlobalCu.LocalOnlyA(), 'local only a'); Eq(1, GlobalCu.LocalBoth(), 'local both');";
    all_pass(run_with_deps(&[], &issue_6129_objects(body)));
}

/// Compiles `src` as one workspace app: its diagnostics, and whether object `obj` marks the assumption.
fn issue_6129_compile(src: &str, obj: &str) -> (Vec<String>, bool) {
    let sources = vec![AppSource {
        id: "app".into(),
        name: "app".into(),
        dependencies: vec![],
        files: vec![("app.al".into(), src.into())],
    }];
    let (ws, l) = al_sema::lower::compile_apps(sources, vec![AppKind::Workspace], &Default::default());
    let diags = ws.diagnostics.iter().map(|d| format!("{d:?}")).collect();
    let marked = l
        .program
        .objects
        .iter()
        .find(|o| o.name == obj)
        .is_some_and(|o| format!("{o:?}").contains("EnumTypeBeforeRecField"));
    (diags, marked)
}

/// Issue 6129, the must-not-compile companions of the pin (corpus must-not-compile 2262 to 2267, branch
/// al-runtime-rs-staging-ub), run through the must-not-compile harness: a member only the other enum has is AL0132 in
/// each context.
#[test]
fn issue_6129_a_member_only_the_other_enum_has_does_not_compile() {
    let head = "enum 50000 \"MNC UB Field Enum\" { value(0; Zero) { } value(1; Both) { } value(10; OnlyA) { } }
enum 50001 \"MNC UB X\" { value(0; Zero) { } value(2; Both) { } value(20; OnlyX) { } }
table 50002 \"MNC UB Rec\" { fields { field(1; Id; Integer) { } field(2; \"MNC UB X\"; Enum \"MNC UB Field Enum\") { } }
    keys { key(PK; Id) { Clustered = true; } } TABLEPROC }
";
    let cases = [
        // 2262: TableNo codeunit procedure, a member only the field's enum has.
        (
            "OnlyA",
            "codeunit 50003 C { TableNo = \"MNC UB Rec\"; procedure P(): Integer begin exit(\"MNC UB X\"::OnlyA.AsInteger()); end; }",
        ),
        // 2263: the table's own procedure, a member only the enum type has.
        (
            "OnlyX",
            "TABLE procedure P(): Integer begin exit(\"MNC UB X\"::OnlyX.AsInteger()); end;",
        ),
        // 2264: a page on the table.
        (
            "OnlyX",
            "page 50004 C { SourceTable = \"MNC UB Rec\"; layout { area(Content) { field(Id; Rec.Id) { } } } procedure P(): Integer begin exit(\"MNC UB X\"::OnlyX.AsInteger()); end; }",
        ),
        // 2265: a global variable X.
        (
            "OnlyX",
            "codeunit 50003 C { TableNo = \"MNC UB Rec\"; var \"MNC UB X\": Enum \"MNC UB Field Enum\"; procedure P(): Integer begin exit(\"MNC UB X\"::OnlyX.AsInteger()); end; }",
        ),
        // 2266: a local variable X.
        (
            "OnlyX",
            "codeunit 50003 C { TableNo = \"MNC UB Rec\"; procedure P(): Integer var \"MNC UB X\": Enum \"MNC UB Field Enum\"; begin exit(\"MNC UB X\"::OnlyX.AsInteger()); end; }",
        ),
        // 2267: the OnRun trigger of a TableNo codeunit.
        (
            "OnlyX",
            "codeunit 50003 C { TableNo = \"MNC UB Rec\"; trigger OnRun() begin Rec.Id := \"MNC UB X\"::OnlyX.AsInteger(); end; }",
        ),
    ];
    let mut wrong = Vec::new();
    for (member, case) in cases {
        let body = match case.strip_prefix("TABLE ") {
            Some(p) => head.replace("TABLEPROC", p),
            None => format!("{}{case}", head.replace("TABLEPROC", "")),
        };
        let text = format!("// @expect AL0132 | '\"MNC UB X\"' does not contain a definition for '{member}'\n{body}");
        let parsed = al_test_cli::mnc::parse_case("issue-6129.al", &text).unwrap();
        let out = al_test_cli::mnc::run_case(&parsed, 29);
        if out.verdict != al_test_cli::mnc::Verdict::Match {
            wrong.push(format!("{case}: {:?} {:?}", out.verdict, out.got));
        }
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
}

/// Issue 6129: corpus master now pins the reading in a procedure of a TableNo codeunit
/// (corpus:"LT UB Enum Type Test"/TableNoCodeunit_ResolvesToEnumType), so the assumption is retired and no
/// reading marks it any more; the field readings stay unflagged as before.
#[test]
fn issue_6129_no_reading_is_flagged_once_pinned() {
    let (diags, marked) = issue_6129_compile(&issue_6129_objects(""), "LT UB Table No");
    assert!(diags.is_empty(), "{diags:?}");
    assert!(!marked);
    for obj in ["LT UB Rec", "LT UB Page", "LT UB Global Var"] {
        assert!(!issue_6129_compile(&issue_6129_objects(""), obj).1, "{obj}");
    }
}

/// Issue 6168: `FilterPageBuilder.RunModal` reaches the bound `[FilterPageHandler]`, which gets a RecordRef on the
/// builder's table; the filters it sets come back through `GetView`, and its answer is the result of `RunModal`.
/// Pins: corpus:"W3 FilterPage Probe"/ConfirmHandler, corpus:"W3 FilterPage Probe"/RunModal_WithAFilterPageHandler_Confirmed, corpus:"W3 FilterPage Probe"/RunModal_WithAFilterPageHandler_Cancelled (FieldRef.SetFilter in the handler, answer true and false),
/// corpus:"LT PlT FilterPageBuilder"/RunModal_HandlerSetsView (Record.SetView of the builder's view).
#[test]
fn issue_6168_filter_page_handler_answers_run_modal() {
    let objects = "
table 69620 \"UR Fp Row\" { fields { field(1; \"No.\"; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; \"No.\") { Clustered = true; } } }
codeunit 69621 \"UR Fp App\" {
    procedure SetFilterViaFilterPage(var MyRec: Record \"UR Fp Row\"): Boolean
    var
        FilterPageBuilder: FilterPageBuilder;
    begin
        FilterPageBuilder.AddRecord(MyRec.TableCaption(), MyRec);
        FilterPageBuilder.AddField(MyRec.TableCaption(), MyRec.\"No.\");
        if not FilterPageBuilder.RunModal() then
            exit(false);
        MyRec.SetView(FilterPageBuilder.GetView(MyRec.TableCaption()));
        exit(true);
    end;
}
codeunit 69622 T {
    Subtype = Test;
    var Answer: Boolean;
    [Test]
    [HandlerFunctions('MyFilterPageHandler')]
    procedure FilterIsApplied()
    var
        Row: Record \"UR Fp Row\";
        App: Codeunit \"UR Fp App\";
    begin
        Answer := true;
        if not App.SetFilterViaFilterPage(Row) then
            Error('RunModal answered false');
        if Row.GetFilter(\"No.\") <> 'A*' then
            Error('filter is %1', Row.GetFilter(\"No.\"));
    end;
    [Test]
    [HandlerFunctions('MyFilterPageHandler')]
    procedure CancelLeavesTheRecord()
    var
        Row: Record \"UR Fp Row\";
        App: Codeunit \"UR Fp App\";
    begin
        Answer := false;
        if App.SetFilterViaFilterPage(Row) then
            Error('RunModal answered true');
        if Row.GetFilter(\"No.\") <> '' then
            Error('filter is %1', Row.GetFilter(\"No.\"));
    end;
    [FilterPageHandler]
    procedure MyFilterPageHandler(var RecRef: RecordRef): Boolean
    begin
        RecRef.Field(1).SetFilter('A*');
        exit(Answer);
    end;
}";
    all_pass(run_with_deps(&[], objects));
}

/// al-runner issue 6179: a generic field-by-field copy compares `FieldRef.Length` of every field, a Media and a MediaSet field
/// included. Pin: corpus:"LT AD Media Find Empty"/FieldRef_Length_Media (Media 16, MediaSet 16).
#[test]
fn issue_6179_fieldref_length_of_media_and_mediaset() {
    let main = "
table 69540 \"UR Media Row\" { fields { field(1; Id; Integer) { } field(2; Pic; Media) { } field(3; Pics; MediaSet) { } }
  keys { key(PK; Id) { Clustered = true; } } }
codeunit 69541 T { Subtype = Test;
  [Test] procedure P() var RR: RecordRef; i: Integer; Total: Integer; begin
    RR.Open(Database::\"UR Media Row\");
    for i := 1 to RR.FieldCount() do Total += RR.FieldIndex(i).Length();
    if RR.Field(2).Length() <> 16 then Error('Media length');
    if RR.Field(3).Length() <> 16 then Error('MediaSet length');
  end; }";
    all_pass(run_with_deps(&[], main));
}

/// al-runner issue 6176: robust JSON parsing reads a property of the wrong type with `AsBoolean` inside a TryFunction; the
/// conversion error is caught and the TryFunction returns false. Pin: corpus:"LT JsT Value Getters"/TextGetters#'text_asboolean' (`text_asboolean`, a text of
/// letters raises "Unable to convert ... System.Boolean."); the reporter's text with blanks: record/
/// corpus:"LT Y70 Probes"/JsonValue_AsBooleanOtherText (JsonValue_AsBooleanOtherText).
#[test]
fn issue_6176_json_text_as_boolean_in_a_try_function() {
    let main = "
codeunit 69542 T { Subtype = Test;
  [TryFunction] local procedure TryBool(V: JsonValue; var B: Boolean) begin B := V.AsBoolean(); end;
  [Test] procedure P() var O: JsonObject; T: JsonToken; B: Boolean; begin
    O.ReadFrom('{\"successfully\":\"not a boolean\",\"other\":\"hello\",\"yes\":\"true\"}');
    O.Get('successfully', T);
    if TryBool(T.AsValue(), B) then Error('converted');
    if GetLastErrorText() <> 'Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonValue to System.Boolean.' then Error(GetLastErrorText());
    O.Get('other', T);
    if TryBool(T.AsValue(), B) then Error('converted letters');
    O.Get('yes', T);
    if not TryBool(T.AsValue(), B) then Error('true text');
    if not B then Error('not true');
  end; }";
    all_pass(run_with_deps(&[], main));
}

/// al-runner issue 6178: Microsoft's retention policy code calls `Dialog.HideSubsequentDialogs(true)` before it opens a progress
/// dialog (only under GuiAllowed); the call changes nothing a test sees. Pin: corpus:"LT EnT Dialog Session"
/// UJ_Dialog_HideSubsequent_OpenUpdateClose (corpus branch al-runtime-rs-staging-uj 1dc037a8; assumption
/// `dialog-hide-subsequent-dialogs-no-headless-effect` until the bump).
#[test]
fn issue_6178_hide_subsequent_dialogs_then_open_update_close() {
    let main = "
codeunit 69543 T { Subtype = Test;
  [Test] procedure P() var D: Dialog; begin
    D.HideSubsequentDialogs(true);
    D.Open('Applying #1######');
    D.Update(1, 'x');
    D.Close();
    if not D.HideSubsequentDialogs(true) then Error('not true');
  end; }";
    all_pass(run_with_deps(&[], main));
}

/// al-runner issue 6181: a part's `SubPageLink` with `const("Enum"::Value)` compiles and filters the part on that value.
/// Pin: corpus:"LT UJ SubPageLink Tests" UJ_SubPageLink_ConstEnum_Rows (corpus branch al-runtime-rs-staging-uj
/// 1dc037a8; former assumption `subpagelink-const-qualified-enum-value` (pinned on corpus master since bump 1030) until the bump).
#[test]
fn issue_6181_subpagelink_const_with_a_qualified_enum_value() {
    let main = "
enum 69544 \"UR Src\" { Extensible = true; value(0; Resource) { } value(1; Header) { } }
table 69545 \"UR Setup\" { fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 69546 \"UR Line\" { fields { field(1; \"Setup Code\"; Code[10]) { } field(2; \"UR Src\"; Enum \"UR Src\") { } field(3; N; Integer) { } }
  keys { key(PK; \"Setup Code\", \"UR Src\", N) { Clustered = true; } } }
page 69547 \"UR Part\" { PageType = ListPart; SourceTable = \"UR Line\";
  layout { area(Content) { repeater(R) { field(NCtl; Rec.N) { ApplicationArea = All; } } } } }
page 69548 \"UR Card\" { PageType = Card; SourceTable = \"UR Setup\";
  layout { area(Content) { field(CodeCtl; Rec.Code) { ApplicationArea = All; }
    part(Lines; \"UR Part\") { ApplicationArea = All; SubPageLink = \"Setup Code\" = field(Code), \"UR Src\" = const(\"UR Src\"::Header); } } } }
codeunit 69549 T { Subtype = Test;
  [Test] procedure P() var S: Record \"UR Setup\"; L: Record \"UR Line\"; Card: TestPage \"UR Card\"; begin
    S.Code := 'S1'; S.Insert();
    L.\"Setup Code\" := 'S1'; L.\"UR Src\" := L.\"UR Src\"::Resource; L.N := 1; L.Insert();
    L.\"UR Src\" := L.\"UR Src\"::Header; L.N := 2; L.Insert();
    Card.OpenView();
    if not Card.Lines.First() then Error('no row');
    if Card.Lines.NCtl.Value() <> '2' then Error('row %1', Card.Lines.NCtl.Value());
    if Card.Lines.Next() then Error('second row');
    Card.Close();
  end; }";
    all_pass(run_with_deps(&[], main));
}

/// al-runner issue 6182: a page extension declares OnPageBackgroundTaskCompleted (Microsoft's User Card Perf. Factboxes); the
/// TestPage opens and the page's trigger runs before the extension's. Pin: corpus:"LT UJ Page Ext Bg Tests"
/// UJ_PageExt_BgTask_Completed (corpus branch al-runtime-rs-staging-uj 1dc037a8; former assumption `pageext-background-task-triggers` (pinned on corpus master since bump 1030)).
#[test]
fn issue_6182_page_extension_background_task_completed() {
    let main = "
table 69550 \"UR Bg Row\" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 69551 \"UR Bg Log\" { SingleInstance = true; var L: Text;
  procedure Add(T: Text) begin L += T + ';'; end; procedure Take(): Text begin exit(L); end; }
codeunit 69552 \"UR Bg Worker\" { trigger OnRun() var R: Dictionary of [Text, Text]; begin R.Add('who', 'w'); Page.SetBackgroundTaskResult(R); end; }
page 69553 \"UR Bg Card\" { PageType = Card; SourceTable = \"UR Bg Row\";
  layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
  trigger OnPageBackgroundTaskCompleted(TaskId: Integer; Results: Dictionary of [Text, Text]) var Log: Codeunit \"UR Bg Log\"; begin Log.Add('base'); end; }
pageextension 69554 \"UR Bg Ext\" extends \"UR Bg Card\" {
  trigger OnAfterGetCurrRecord() var Args: Dictionary of [Text, Text]; TaskId: Integer; begin
    CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::\"UR Bg Worker\", Args, 1000); end;
  trigger OnPageBackgroundTaskCompleted(TaskId: Integer; Results: Dictionary of [Text, Text]) var Log: Codeunit \"UR Bg Log\"; begin Log.Add('ext'); end; }
codeunit 69555 T { Subtype = Test;
  [Test] procedure P() var Row: Record \"UR Bg Row\"; Log: Codeunit \"UR Bg Log\"; Card: TestPage \"UR Bg Card\"; begin
    Row.Id := 1; Row.Insert();
    Card.OpenView();
    Card.Close();
    if Log.Take() <> 'base;ext;' then Error(Log.Take());
  end; }";
    all_pass(run_with_deps(&[], main));
}

/// al-runner issue 6180: a history list over a temporary table without the new-row line, run modally; its action rebuilds the rows,
/// then the handler filters, goes to the first row and reads it. Pin: corpus:"LT UJ Temp List Tests"
/// UJ_Temp_List_Modal_FilterAfterRebuild (corpus branch al-runtime-rs-staging-uj 1dc037a8; former assumption `list-action-rebuilds-rows` (pinned on corpus master since bump 1030)).
#[test]
fn issue_6180_history_list_action_rebuilds_temporary_rows() {
    let main = "
table 69556 \"UR Hist\" { fields { field(1; \"Entry No.\"; Integer) { } field(2; \"Field No.\"; Integer) { } field(3; \"Old Value\"; Text[30]) { } }
  keys { key(PK; \"Entry No.\") { Clustered = true; } } }
page 69557 \"UR Hist List\" { PageType = List; SourceTable = \"UR Hist\"; SourceTableTemporary = true;
  InsertAllowed = false; ModifyAllowed = false; DeleteAllowed = false;
  layout { area(Content) { repeater(Rows) { field(FieldNoCtl; Rec.\"Field No.\") { ApplicationArea = All; }
    field(OldValueCtl; Rec.\"Old Value\") { ApplicationArea = All; } } } }
  actions { area(Processing) { action(ThisMonth) { ApplicationArea = All; trigger OnAction() begin
    Rec.Reset(); Rec.DeleteAll(); Add(21, 7, 'a'); Add(22, 8, 'b'); Add(23, 7, 'c'); Rec.FindFirst(); CurrPage.Update(false); end; } } }
  trigger OnOpenPage() begin Add(1, 7, 'old'); Rec.FindFirst(); end;
  trigger OnAfterGetRecord() begin end;
  trigger OnAfterGetCurrRecord() begin end;
  local procedure Add(No: Integer; F: Integer; V: Text[30]) begin
    Rec.Init(); Rec.\"Entry No.\" := No; Rec.\"Field No.\" := F; Rec.\"Old Value\" := V; Rec.Insert(); end; }
codeunit 69558 T { Subtype = Test; var Seen: Text;
  [ModalPageHandler] procedure Handler(var H: TestPage \"UR Hist List\") begin
    H.ThisMonth.Invoke();
    H.Filter.SetFilter(\"Field No.\", '8');
    H.First();
    Seen := H.OldValueCtl.Value();
    H.OK().Invoke();
  end;
  [Test] [HandlerFunctions('Handler')] procedure P() var H: Page \"UR Hist List\"; begin
    H.RunModal();
    if Seen <> 'b' then Error('seen %1', Seen);
  end; }";
    all_pass(run_with_deps(&[], main));
}

/// Issue 6173: reading a query `filter()` element (not a column) before a row is read raises the error a column
/// read without a row raises, before Open and after Open without a Read. After a Read BC returns the value of
/// another column or crashes, so that form stays refused. Pins: corpus branch al-runtime-rs-staging-uh (commit
/// ab6c6eb2, corpus PR 799) corpus:"LT P131 Query Outer" UH_Query_ReadFilter_BeforeOpen,
/// UH_Query_ReadFilter_OpenNoRead (assumption query-filter-element-read-without-row until that is pinned).
const ISSUE_6173_OBJECTS: &str = "
table 69630 \"UR Qf Addr\" { fields { field(1; \"No.\"; Code[20]) { } field(2; Country; Code[10]) { } field(3; \"Post Box\"; Text[30]) { } } keys { key(PK; \"No.\") { Clustered = true; } } }
query 69631 \"UR Qf Query\" {
    elements {
        dataitem(Addr; \"UR Qf Addr\") {
            column(No; \"No.\") { }
            column(CountryCode; Country) { }
            filter(PostBox; \"Post Box\") { }
        }
    }
}
codeunit 69632 T {
    Subtype = Test;
    local procedure Seed()
    var
        Addr: Record \"UR Qf Addr\";
    begin
        Addr.DeleteAll();
        Addr.\"No.\" := 'A1';
        Addr.Country := 'DE';
        Addr.\"Post Box\" := 'PB 7';
        Addr.Insert();
    end;
    local procedure GetFieldValue(MyQuery: Query \"UR Qf Query\"; FieldNo: Integer): Text
    begin
        case FieldNo of
            1:
                exit(MyQuery.No);
            2:
                exit(MyQuery.CountryCode);
            3:
                exit(Format(MyQuery.PostBox));
        end;
    end;
    [Test]
    procedure BeforeOpen()
    var
        Q: Query \"UR Qf Query\";
    begin
        Seed();
        asserterror GetFieldValue(Q, 3);
        if GetLastErrorText() <> 'You have not yet retrieved a data row for this query. The value for column ''PostBox'' can only be accessed after a row is retrieved with a call to the READ function.' then
            Error('got %1', GetLastErrorText());
    end;
    [Test]
    procedure OpenNoRead()
    var
        Q: Query \"UR Qf Query\";
        Txt: Text;
    begin
        Seed();
        Q.SetRange(PostBox, 'PB 7');
        Q.Open();
        asserterror Txt := Format(Q.PostBox);
        if GetLastErrorText() <> 'You have not yet retrieved a data row for this query. The value for column ''PostBox'' can only be accessed after a row is retrieved with a call to the READ function.' then
            Error('got %1', GetLastErrorText());
    end;
    [Test]
    procedure AfterRead()
    var
        Q: Query \"UR Qf Query\";
        Txt: Text;
    begin
        Seed();
        Q.Open();
        Q.Read();
        Txt := GetFieldValue(Q, 1) + GetFieldValue(Q, 3);
    end;
}";

#[test]
fn issue_6173_filter_element_read_without_a_row_raises() {
    let results = run_with_deps(&[], ISSUE_6173_OBJECTS);
    let get = |n: &str| {
        results
            .iter()
            .find(|(name, _)| name == n)
            .map(|(_, o)| o.clone())
            .unwrap()
    };
    assert_eq!(get("BeforeOpen"), Outcome::Pass);
    assert_eq!(get("OpenNoRead"), Outcome::Pass);
    match get("AfterRead") {
        Outcome::NotRun(why) => assert!(why.contains("filter element"), "{why}"),
        other => panic!("AfterRead: {other:?}"),
    }
}

/// Issue 6174: a query column over a Sum or Count FlowField of a LeftOuterJoin dataitem is calculated per joined
/// row, and is 0 for a parent row without a matching child. Pins:
/// queries/P130QueryOuterFlow.al:151-172 (P130_Query_FlowFieldOfOuterJoinedItem) and :210-229.
#[test]
fn issue_6174_flowfield_column_of_outer_joined_item() {
    let objects = "
table 69640 \"UR Of Header\" { fields { field(1; \"No.\"; Code[20]) { } } keys { key(PK; \"No.\") { Clustered = true; } } }
table 69641 \"UR Of Line\" {
    fields {
        field(1; \"Document No.\"; Code[20]) { }
        field(2; \"Line No.\"; Integer) { }
        field(3; \"Reserved Qty. (Base)\"; Decimal) { FieldClass = FlowField; CalcFormula = sum(\"UR Of Entry\".Qty where(\"Line No.\" = field(\"Line No.\"))); }
        field(4; Entries; Integer) { FieldClass = FlowField; CalcFormula = count(\"UR Of Entry\" where(\"Line No.\" = field(\"Line No.\"))); }
    }
    keys { key(PK; \"Document No.\", \"Line No.\") { Clustered = true; } }
}
table 69642 \"UR Of Entry\" { fields { field(1; Id; Integer) { } field(2; \"Line No.\"; Integer) { } field(3; Qty; Decimal) { } } keys { key(PK; Id) { Clustered = true; } } }
query 69643 \"UR Of Query\" {
    OrderBy = ascending(No);
    elements {
        dataitem(Header; \"UR Of Header\") {
            column(No; \"No.\") { }
            dataitem(Line; \"UR Of Line\") {
                DataItemLink = \"Document No.\" = Header.\"No.\";
                SqlJoinType = LeftOuterJoin;
                column(Reserved_Qty_Base; \"Reserved Qty. (Base)\") { }
                column(Entries; Entries) { }
            }
        }
    }
}
codeunit 69644 T {
    Subtype = Test;
    [Test]
    procedure Availability()
    var
        Header: Record \"UR Of Header\";
        Line: Record \"UR Of Line\";
        Entry: Record \"UR Of Entry\";
        Q: Query \"UR Of Query\";
        Res: Text;
    begin
        Header.\"No.\" := 'A';
        Header.Insert();
        Header.\"No.\" := 'B';
        Header.Insert();
        Line.\"Document No.\" := 'A';
        Line.\"Line No.\" := 10;
        Line.Insert();
        Entry.Id := 1;
        Entry.\"Line No.\" := 10;
        Entry.Qty := 2.5;
        Entry.Insert();
        Entry.Id := 2;
        Entry.\"Line No.\" := 10;
        Entry.Qty := 4;
        Entry.Insert();
        Q.Open();
        while Q.Read() do
            Res += '[' + Q.No + '|' + Format(Q.Reserved_Qty_Base) + '|' + Format(Q.Entries) + ']';
        if Res <> '[A|6.5|2][B|0|0]' then
            Error('got %1', Res);
    end;
}";
    all_pass(run_with_deps(&[], objects));
}

/// Issue 6177: `RecordRef.Field` reaches the user-name system FlowFields (SystemCreatedByUserName 2000000005,
/// SystemCreatedByFullName 2000000006, SystemModifiedByUserName 2000000007, SystemModifiedByFullName 2000000008):
/// class FlowField, and after `CalcField` the user name fields hold `UserId()` and the full name fields the User row's
/// Full Name (not blank, not the user name) on a normal record; all four are blank on a temporary record. Pin:
/// corpus:"W6 System Field Stamps"/UserNameSystemFields_NormalAndTemporaryRecord (UserNameSystemFields_NormalAndTemporaryRecord).
const ISSUE_6177_OBJECTS: &str = "
table 69650 \"UR Un Row\" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 69651 T {
    Subtype = Test;

    local procedure Collect(var RecRef: RecordRef): Text
    var
        FldRef: FieldRef;
        No: Integer;
        Res: Text;
    begin
        for No := 2000000005 to 2000000008 do begin
            FldRef := RecRef.Field(No);
            if FldRef.Class() = FieldClass::FlowField then
                FldRef.CalcField();
            Res += '[' + Format(FldRef.Number()) + '|' + Format(FldRef.Class()) + '|' + Format(FldRef.Type()) + '|' + Format(FldRef.Length())
                + '|user=' + Format(Format(FldRef.Value()) = UserId()) + '|blank=' + Format(Format(FldRef.Value()) = '') + ']';
        end;
        exit(Res);
    end;

    [Test]
    procedure NormalRecord()
    var
        Row: Record \"UR Un Row\";
        RecRef: RecordRef;
        Res: Text;
    begin
        Row.Id := 1;
        Row.Insert();
        Row.Get(1);
        RecRef.GetTable(Row);
        Res := Collect(RecRef);
        if Res <> '[2000000005|FlowField|Text|50|user=Yes|blank=No][2000000006|FlowField|Text|80|user=No|blank=No][2000000007|FlowField|Text|50|user=Yes|blank=No][2000000008|FlowField|Text|80|user=No|blank=No]' then
            Error('got %1', Res);
    end;

    [Test]
    procedure TemporaryRecord()
    var
        Row: Record \"UR Un Row\" temporary;
        RecRef: RecordRef;
        Res: Text;
    begin
        Row.Id := 1;
        Row.Insert();
        Row.Get(1);
        RecRef.GetTable(Row);
        Res := Collect(RecRef);
        if Res <> '[2000000005|FlowField|Text|50|user=No|blank=Yes][2000000006|FlowField|Text|80|user=No|blank=Yes][2000000007|FlowField|Text|50|user=No|blank=Yes][2000000008|FlowField|Text|80|user=No|blank=Yes]' then
            Error('got %1', Res);
    end;
}";

#[test]
fn issue_6177_user_name_system_flow_fields_through_record_ref() {
    all_pass(run_with_deps(&[], ISSUE_6177_OBJECTS));
}

/// Issue 6220: a bound `[HyperlinkHandler]` receives the URL `Hyperlink` opens; without one the call raises
/// `Unhandled UI: Hyperlink <url>`. Pins: corpus:"W3 Hyperlink Probe"/Hyperlink_WithHandler (Hyperlink_WithHandler), corpus:"W3 Hyperlink Probe"/Hyperlink_WithHandler, corpus:"W3 Hyperlink Probe"/Hyperlink_WithHandler_EmptyAndMailtoUrl (empty and mailto
/// URLs), corpus:"W3 Hyperlink Probe"/Hyperlink_WithHandler_EmptyAndMailtoUrl, corpus:"W3 Hyperlink Probe"/Hyperlink_WithoutHandler (Hyperlink_WithoutHandler).
#[test]
fn issue_6220_hyperlink_handler_gets_the_url() {
    let objects = "
codeunit 69660 \"UR HL Opener\" {
    procedure OpenHelp(Topic: Text)
    begin
        Hyperlink('https://example.invalid/help/' + Topic);
    end;
}
codeunit 69661 T {
    Subtype = Test;
    var
        LastUrl: Text;
        Calls: Integer;

    [Test]
    [HandlerFunctions('HyperlinkHandler')]
    procedure OpenHelp_CallsHyperlinkWithTopicUrl()
    var
        Opener: Codeunit \"UR HL Opener\";
    begin
        Opener.OpenHelp('setup');
        if LastUrl <> 'https://example.invalid/help/setup' then
            Error('got %1', LastUrl);
        Hyperlink('');
        if (LastUrl <> '') or (Calls <> 2) then
            Error('empty: got %1 after %2 calls', LastUrl, Calls);
    end;

    [Test]
    procedure WithoutHandler()
    begin
        asserterror Hyperlink('https://example.invalid/x');
        if GetLastErrorText() <> 'Unhandled UI: Hyperlink https://example.invalid/x' then
            Error('text %1', GetLastErrorText());
        if GetLastErrorCode() <> 'MissingUIHandler' then
            Error('code %1', GetLastErrorCode());
    end;

    [HyperlinkHandler]
    procedure HyperlinkHandler(Message: Text[1024])
    begin
        LastUrl := Message;
        Calls += 1;
    end;
}";
    all_pass(run_with_deps(&[], objects));
}

/// Issue 6216: a page extension's `OnBeforeAction` in `modify(<action>)` runs before the action's `OnAction`, its
/// `OnAfterAction` after; an error in `OnBeforeAction` runs neither and reaches `Invoke` as `TestWrapped:Dialog`; opening
/// the page runs none. Pins (corpus branch al-runtime-rs-staging-uq at d651ec93, bump PR 809):
/// corpus:"LT PgExtAct" UQ_OpenWithoutInvoke_NoBeforeOrAfter,
/// UQ_BeforeAndAfterInOneModify_Order, UQ_BeforeActionRaises_OnActionAndAfterSkipped.
#[test]
fn issue_6216_pageext_on_before_action_runs_before_on_action() {
    let objects = "
table 69662 \"UR BA Entry\" { fields { field(1; \"No.\"; Code[20]) { } } keys { key(PK; \"No.\") { Clustered = true; } } }
codeunit 69663 \"UR BA Trace\" {
    SingleInstance = true;
    var
        Trace: Text;
    procedure Add(Step: Text)
    begin
        Trace += Step + ';';
    end;
    procedure Get(): Text
    begin
        exit(Trace);
    end;
    procedure Reset()
    begin
        Trace := '';
    end;
}
page 69664 \"UR BA List\" {
    PageType = List;
    SourceTable = \"UR BA Entry\";
    layout { area(Content) { repeater(Lines) { field(\"No.\"; Rec.\"No.\") { } } } }
    actions {
        area(Processing) {
            action(DoIt) {
                trigger OnAction()
                var
                    BATrace: Codeunit \"UR BA Trace\";
                begin
                    BATrace.Add('action');
                end;
            }
            action(Fails) {
                trigger OnAction()
                var
                    BATrace: Codeunit \"UR BA Trace\";
                begin
                    BATrace.Add('fails action');
                end;
            }
        }
    }
}
pageextension 69665 \"UR BA List Ext\" extends \"UR BA List\" {
    actions {
        modify(DoIt) {
            trigger OnBeforeAction()
            var
                BATrace: Codeunit \"UR BA Trace\";
            begin
                BATrace.Add('before');
            end;
            trigger OnAfterAction()
            var
                BATrace: Codeunit \"UR BA Trace\";
            begin
                BATrace.Add('after');
            end;
        }
        modify(Fails) {
            trigger OnBeforeAction()
            var
                BATrace: Codeunit \"UR BA Trace\";
            begin
                BATrace.Add('fails before');
                Error('UR before failure');
            end;
            trigger OnAfterAction()
            var
                BATrace: Codeunit \"UR BA Trace\";
            begin
                BATrace.Add('fails after');
            end;
        }
    }
}
codeunit 69666 T {
    Subtype = Test;

    [Test]
    procedure ModifiedActionRunsOnBeforeAction()
    var
        BATrace: Codeunit \"UR BA Trace\";
        BAList: TestPage \"UR BA List\";
    begin
        BATrace.Reset();
        BAList.OpenView();
        if BATrace.Get() <> '' then
            Error('open %1', BATrace.Get());
        BAList.DoIt.Invoke();
        BAList.Close();
        if BATrace.Get() <> 'before;action;after;' then
            Error('trace %1', BATrace.Get());
    end;

    [Test]
    procedure ErrorInOnBeforeActionSkipsTheRest()
    var
        BATrace: Codeunit \"UR BA Trace\";
        BAList: TestPage \"UR BA List\";
    begin
        BATrace.Reset();
        BAList.OpenView();
        asserterror BAList.Fails.Invoke();
        if GetLastErrorText() <> 'UR before failure' then
            Error('text %1', GetLastErrorText());
        if GetLastErrorCode() <> 'TestWrapped:Dialog' then
            Error('code %1', GetLastErrorCode());
        BAList.Close();
        if BATrace.Get() <> 'fails before;' then
            Error('trace %1', BATrace.Get());
    end;
}";
    all_pass(run_with_deps(&[], objects));
}

/// Issue 6221: a SaveValues page that a page extension extends with a control bound to the extension's own variable opens;
/// nothing is stored before the first close, and the next open restores the extension's variable as it does the page's.
/// Pin: corpus:"LT PnF SV Test"/Prepare, corpus:"LT PnF SV Test"/SaveValues_Ext_OkThenReopen, corpus:"LT PnF SV Test"/SaveValues_Ext_CancelThenReopen (SaveValues_Ext_OkThenReopen: first open all blank, after OK
/// `second_A` and `second_B`, `second_E` restored) and corpus:"LT PnF SV Test"/SaveValues_Ext_CancelThenReopen (a Cancel stores nothing).
#[test]
fn issue_6221_savevalues_page_with_extension_variable() {
    let objects = "
table 69670 \"UR SV Row\" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
page 69671 \"UR SV Card\" {
    PageType = Card;
    SourceTable = \"UR SV Row\";
    SaveValues = true;
    layout { area(Content) { field(A; Var1) { } } }
    var
        Var1: Text[30];
}
pageextension 69672 \"UR SV Ext\" extends \"UR SV Card\" {
    layout { addlast(Content) { field(B; ExtVar) { } } }
    var
        ExtVar: Boolean;
}
codeunit 69673 T {
    Subtype = Test;
    var
        Mode: Text;
        SeenA: Text;
        SeenB: Text;

    [ModalPageHandler]
    procedure CardHandler(var P: TestPage \"UR SV Card\")
    begin
        case Mode of
            'set':
                begin
                    P.A.SetValue('a1');
                    P.B.SetValue(true);
                    P.OK().Invoke();
                end;
            'read':
                begin
                    SeenA := P.A.Value();
                    SeenB := P.B.Value();
                    P.OK().Invoke();
                end;
        end;
    end;

    local procedure Open(NewMode: Text)
    var
        Row: Record \"UR SV Row\";
    begin
        Mode := NewMode;
        if not Row.Get(1) then begin
            Row.Id := 1;
            Row.Insert();
        end;
        Page.RunModal(Page::\"UR SV Card\", Row);
    end;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure FirstOpenThenReopen()
    begin
        Open('read');
        if (SeenA <> '') or (SeenB <> 'No') then
            Error('first %1 %2', SeenA, SeenB);
        Open('set');
        Open('read');
        if (SeenA <> 'a1') or (SeenB <> 'Yes') then
            Error('second %1 %2', SeenA, SeenB);
    end;
}";
    all_pass(run_with_deps(&[], objects));
}

/// al-runner issue 6211: inside a table procedure, `this.<Field>` is the field of the current record, the same as the
/// unqualified name: it can be read, assigned and have a method called on it. The reporter's alc compiles every form
/// below without a diagnostic. At run time each form does what the bare name does, so no assumption is registered; a
/// corpus writer pins the shapes on real BC.
const ISSUE_6211_OBJECTS: &str = "
table 50100 \"TF Entry\"
{
    fields
    {
        field(1; \"No.\"; Code[20]) { }
        field(2; ETag; Text[50]) { }
        field(3; \"Set Codes\"; Text[250]) { }
    }
    keys { key(PK; \"No.\") { Clustered = true; } }

    var
        Counter: Integer;

    procedure SetETag(NewETag: Text[50])
    begin
        if this.ETag = NewETag then
            exit;
        this.ETag := NewETag;
    end;

    procedure GetSetCodeList(): List of [Text]
    begin
        exit(this.\"Set Codes\".Split('|'));
    end;

    procedure Bump(): Integer
    begin
        this.Counter += 1;
        exit(this.Counter);
    end;

    procedure BumpTwice(): Integer
    begin
        this.Bump();
        exit(this.Bump());
    end;

    procedure ValidateThroughThis(NewETag: Text[50])
    begin
        this.Validate(ETag, NewETag);
        this.TestField(ETag);
    end;
}

tableextension 50102 \"TF Entry Ext\" extends \"TF Entry\"
{
    fields
    {
        field(50100; Extra; Text[30]) { }
    }

    procedure SetExtraFromETag()
    begin
        this.Extra := this.ETag;
        this.SetETag(this.Extra + '!');
    end;
}

codeunit 50101 T
{
    Subtype = Test;

    [Test]
    procedure AssignFieldThroughThis()
    var
        Entry: Record \"TF Entry\";
    begin
        Entry.SetETag('abc');
        if Entry.ETag <> 'abc' then
            Error('ETag is %1', Entry.ETag);
    end;

    [Test]
    procedure CallMethodOnFieldThroughThis()
    var
        Entry: Record \"TF Entry\";
    begin
        Entry.\"Set Codes\" := 'A|B';
        if Entry.GetSetCodeList().Count() <> 2 then
            Error('expected 2 codes');
    end;

    [Test]
    procedure GlobalAndProcedureThroughThis()
    var
        Entry: Record \"TF Entry\";
    begin
        if Entry.BumpTwice() <> 2 then
            Error('expected 2');
    end;

    [Test]
    procedure ValidateAndTestFieldThroughThis()
    var
        Entry: Record \"TF Entry\";
    begin
        Entry.ValidateThroughThis('v');
        if Entry.ETag <> 'v' then
            Error('ETag is %1', Entry.ETag);
    end;

    [Test]
    procedure TableExtensionThroughThis()
    var
        Entry: Record \"TF Entry\";
    begin
        Entry.ETag := 'x';
        Entry.SetExtraFromETag();
        if (Entry.Extra <> 'x') or (Entry.ETag <> 'x!') then
            Error('Extra %1 ETag %2', Entry.Extra, Entry.ETag);
    end;
}";

#[test]
fn issue_6211_table_field_through_this_reads_assigns_and_calls_as_the_unqualified_name() {
    all_pass(run_with_deps(&[], ISSUE_6211_OBJECTS));
}

/// A bare `this` in a table, passed on by value, hands over the current record (misc/lt-probes-needed-6/
/// corpus:table:"LT PnF This Row"/PassThis). Passed to a `var` parameter it is refused: no corpus test pins it.
#[test]
fn issue_6211_bare_this_in_a_table_by_value_runs_and_by_var_is_refused() {
    let objects = "
table 50110 \"TB Row\"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }

    procedure PassThis(var Other: Record \"TB Row\")
    begin
        Other.CopyFrom(this);
    end;

    procedure CopyFrom(Source: Record \"TB Row\")
    begin
        Rec := Source;
    end;

    procedure PassThisByVar(var Other: Record \"TB Row\")
    begin
        Other.Take(this);
    end;

    procedure Take(var Source: Record \"TB Row\")
    begin
        Rec := Source;
    end;
}

codeunit 50111 T
{
    Subtype = Test;

    [Test]
    procedure ByValue()
    var
        Row: Record \"TB Row\";
        Other: Record \"TB Row\";
    begin
        Row.Id := 9;
        Row.Name := 'nine';
        Row.PassThis(Other);
        if (Other.Id <> 9) or (Other.Name <> 'nine') then
            Error('got %1 %2', Other.Id, Other.Name);
    end;

    [Test]
    procedure ByVar()
    var
        Row: Record \"TB Row\";
        Other: Record \"TB Row\";
    begin
        Row.PassThisByVar(Other);
    end;
}";
    let results = run_with_deps(&[], objects);
    let get = |n: &str| results.iter().find(|(t, _)| t == n).map(|(_, o)| o.clone()).unwrap();
    assert_eq!(get("ByValue"), Outcome::Pass);
    assert!(
        matches!(get("ByVar"), Outcome::NotRun(ref why) if why.contains("passed to a `var` parameter (not pinned)")),
        "{:?}",
        get("ByVar")
    );
}

/// Runs the test codeunit `T` of a workspace app with id `main_id` (its manifest declares the logo `logo`, `None` when no
/// manifest was read) over the platform's System app and an optional dependency app `dep` (id `DEP_ID`).
fn run_over_system(
    main_id: &str,
    logo: Option<al_ir::AppLogo>,
    dep: Option<&str>,
    main: &str,
) -> Vec<(String, Outcome)> {
    run_over_system_as(None, main_id, logo, dep, main)
        .into_iter()
        .map(|(n, o, _)| (n, o))
        .collect()
}

/// [`run_over_system`] as BC `target` (none: the newest), with the assumptions each test passed through.
fn run_over_system_as(
    target: Option<&str>,
    main_id: &str,
    logo: Option<al_ir::AppLogo>,
    dep: Option<&str>,
    main: &str,
) -> Vec<(String, Outcome, Vec<al_builtins::assumptions::Assumption>)> {
    run_over_system_with(target, main_id, logo, dep.map(|d| (d, None)), false, main)
}

/// [`run_over_system_as`] with the dependency's logo, and dependency apps published as global when `global`
/// (`Engine::dependencies_published_global`).
fn run_over_system_with(
    target: Option<&str>,
    main_id: &str,
    logo: Option<al_ir::AppLogo>,
    dep: Option<(&str, Option<al_ir::AppLogo>)>,
    global: bool,
    main: &str,
) -> Vec<(String, Outcome, Vec<al_builtins::assumptions::Assumption>)> {
    let (dep, dep_logo) = match dep {
        Some((d, l)) => (Some(d), l),
        None => (None, None),
    };
    use al_deps::package::read_package;
    let system = read_package(&std::fs::read(al_testfiles::system_app()).unwrap())
        .expect("System.app reads")
        .1;
    let app = |id: &str, deps: Vec<String>, files: Vec<(String, String)>| AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps,
        files,
    };
    let mut sources = vec![
        app(
            main_id,
            dep.map(|_| vec![DEP_ID.to_string()]).unwrap_or_default(),
            vec![("main.al".into(), main.into())],
        ),
        app(al_sema::workspace::PLATFORM_APP_ID, Vec::new(), system),
    ];
    let mut kinds = vec![AppKind::Workspace, AppKind::Dependency];
    if let Some(dep) = dep {
        sources.push(app(DEP_ID, Vec::new(), vec![("dep.al".into(), dep.into())]));
        kinds.push(AppKind::Dependency);
    }
    let symbols = ["BC27PLUS".to_string()].into();
    let (_, l) = al_sema::lower::compile_apps_with(sources, kinds, &symbols, None, Default::default());
    let blocked = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let mut program = (*l.program).clone();
    for a in program.apps.iter_mut() {
        a.version = "1.0.0.0".into();
        if a.id == main_id {
            a.logo = logo.clone();
        }
        if a.id == DEP_ID {
            a.logo = dep_logo.clone();
        }
    }
    let target = target.map(|v| al_version::Target::for_bc(al_version::BcVersion::parse(v).unwrap()));
    let mut engine = Engine::with_target(std::sync::Arc::new(program), blocked, target);
    std::sync::Arc::get_mut(&mut engine)
        .expect("a new engine is not shared")
        .dependencies_published_global = global;
    let oi = l.program.objects.iter().position(|o| o.name == "T").unwrap();
    let mut hits = Vec::new();
    let out = al_testrun::runtime::run_codeunit_full(
        &engine,
        &l,
        oi,
        None,
        al_testrun::isolation::TestIsolation::Disabled,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut hits,
        None,
        al_testrun::host::RunClock::begin(),
    );
    out.into_iter()
        .map(|(n, o)| {
            let marks = hits
                .iter()
                .filter(|(h, _)| *h == n)
                .flat_map(|(_, m)| m.clone())
                .collect();
            (n, o, marks)
        })
        .collect()
}

const DEP_ID: &str = "437dbf0e-84ff-417a-965d-ed2bb9650972";
const MAIN_ID: &str = "5d86850b-0d76-4eca-bd7b-951ad998e997";

/// al-runner issue 6148, cause 3: install code asks AllObj for the TableData row of a Base Application table (Contact)
/// before it seeds setup rows. The row exists with the Table row's name and package ids; a table that does not exist
/// has none. Pin: corpus:"LT P163 AllObj Namespace" UG_AllObj_TableDataRow_OfContact_AllColumns and
/// UG_AllObj_TableDataRow_OfMissingTable_EveryAccessForm (corpus branch al-runtime-rs-staging-ug eff7eb2a; assumption
/// `allobj-tabledata-row-of-dependency-table` until the bump).
#[test]
fn issue_6148_allobj_table_data_row_of_a_dependency_table() {
    let dep = r#"table 5050 Contact { fields { field(1; "No."; Code[20]) { } } keys { key(PK; "No.") { Clustered = true; } } }"#;
    let main = r#"
codeunit 50000 T { Subtype = Test;
  [Test] procedure ContactExists() var A: Record AllObj; Tbl: Record AllObj; begin
    if not A.Get(A."Object Type"::TableData, Database::Contact) then Error('no TableData row');
    if A."Object Name" <> 'Contact' then Error('name %1', A."Object Name");
    Tbl.Get(Tbl."Object Type"::Table, 5050);
    if A."App Package ID" <> Tbl."App Package ID" then Error('package');
    if A."App Runtime Package ID" <> Tbl."App Runtime Package ID" then Error('runtime package');
    A.Reset(); A.SetRange("Object Type", A."Object Type"::TableData); A.SetRange("Object ID", 5050);
    if A.IsEmpty() then Error('empty');
    if A.Count() <> 1 then Error('count %1', A.Count()); end;
  [Test] procedure MissingTable() var A: Record AllObj; begin
    if A.Get(A."Object Type"::TableData, 73199) then Error('row');
    A.SetRange("Object Type", A."Object Type"::TableData); A.SetRange("Object ID", 73199);
    if not A.IsEmpty() then Error('not empty'); end; }"#;
    all_pass(run_over_system(MAIN_ID, Some(al_ir::AppLogo::None), Some(dep), main));
}

/// al-runner issue 6148, cause 2: Company-Initialize reaches Guided Experience Impl.GetExtensionLogo for an app that
/// registers assisted setup: the Published Application row's Logo, then the Media row by its MediaId. An app whose
/// app.json declares no logo has a blank Logo and no Media row; an app whose manifest was not read stays refused.
/// Pin: onprem corpus:"PZ Published App Columns" Logo_GuidedExperienceSequence_OfThisAppAndMicrosoftApps
/// (corpus branch al-runtime-rs-staging-ug eff7eb2a).
#[test]
fn issue_6148_extension_logo_of_an_app_without_a_logo() {
    let main = format!(
        r#"
codeunit 50000 T {{ Subtype = Test;
  [Test] procedure GetExtensionLogo() var App: Record "Published Application"; Media: Record Media; begin
    App.SetRange(ID, '{MAIN_ID}');
    App.SetRange("Tenant Visible", true);
    if not App.FindFirst() then Error('no row');
    if App.Logo.HasValue() then Error('logo');
    if not IsNullGuid(App.Logo.MediaId()) then Error('media id');
    Media.SetRange(ID, App.Logo.MediaId());
    if Media.FindFirst() then Error('media row'); end; }}"#
    );
    all_pass(run_over_system(MAIN_ID, Some(al_ir::AppLogo::None), None, &main));
    let o = run_over_system(MAIN_ID, None, None, &main);
    assert!(matches!(&o[0].1, Outcome::NotRun(why) if why.contains("Logo")), "{o:?}");
}

/// The 67-byte 1 x 1 gray PNG of cross-app fixture D (onprem session-system/UsAppLogo.al:15).
const TINY_PNG: [u8; 67] = [
    0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d, 0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00,
    0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x00, 0x00, 0x00, 0x00, 0x3a, 0x7e, 0x9b, 0x55, 0x00, 0x00, 0x00, 0x0a, 0x49,
    0x44, 0x41, 0x54, 0x78, 0xda, 0x63, 0x68, 0x00, 0x00, 0x00, 0x82, 0x00, 0x81, 0xda, 0x45, 0x08, 0x3b, 0x00, 0x00,
    0x00, 0x00, 0x49, 0x45, 0x4e, 0x44, 0xae, 0x42, 0x60, 0x82,
];

/// al-runner issue 6148, the rest of cause 2: the Published Application Logo of an app whose manifest declares a logo is a
/// media with a value, the same id on every read, and a Media row that holds the logo file's bytes unchanged: image/png, the
/// picture's height and width, every other column empty, Prohibit Cache No. Pin: onprem corpus:"LT US App Logo"/UsLogo_TinyPng_AppD
/// UsLogo_TinyPng_AppD and corpus:"LT US App Logo"/UsLogo_BigPng_AppC UsLogo_BigPng_AppC. A logo that is no PNG stays refused.
#[test]
fn issue_6148_extension_logo_of_an_app_with_a_logo() {
    let main = format!(
        r#"
codeunit 50000 T {{ Subtype = Test;
  [Test] procedure GetExtensionLogo() var App: Record "Published Application"; Media: Record Media; First: Guid; InS: InStream; B: Byte; N: Integer; begin
    App.SetRange(ID, '{MAIN_ID}');
    App.SetRange("Tenant Visible", true);
    if not App.FindFirst() then Error('no row');
    if not App.Logo.HasValue() then Error('no logo');
    if IsNullGuid(App.Logo.MediaId()) then Error('null media id');
    First := App.Logo.MediaId();
    App.FindFirst();
    if App.Logo.MediaId() <> First then Error('other media id');
    Media.SetRange(ID, App.Logo.MediaId());
    if not Media.FindFirst() then Error('no media row');
    if Media.Count() <> 1 then Error('count %1', Media.Count());
    if Media.Description <> '' then Error('description');
    if Media."Mime Type" <> 'image/png' then Error('mime %1', Media."Mime Type");
    if (Media.Height <> 1) or (Media.Width <> 1) then Error('size %1 x %2', Media.Height, Media.Width);
    if Media."Company Name" <> '' then Error('company');
    if Media."Expiration Date" <> 0DT then Error('expiration');
    if Media."Prohibit Cache" then Error('prohibit cache');
    if Media."File Name" <> '' then Error('file name');
    if Media."Security Token" <> '' then Error('token');
    if Media."Creating User" <> '' then Error('user');
    if not Media.Content.HasValue() then Error('content');
    Media.CalcFields(Content);
    Media.Content.CreateInStream(InS);
    while not InS.EOS() do begin InS.Read(B); N += 1; if N = 2 then if B <> 80 then Error('byte 2 %1', B); end;
    if N <> 67 then Error('length %1', N);
    if not Media.Get(App.Logo.MediaId()) then Error('get'); end; }}"#
    );
    all_pass(run_over_system(
        MAIN_ID,
        Some(al_ir::AppLogo::File(TINY_PNG.to_vec())),
        None,
        &main,
    ));
    // A logo that is no PNG: its MIME type and size are not pinned.
    let o = run_over_system(MAIN_ID, Some(al_ir::AppLogo::File(b"GIF89a".to_vec())), None, &main);
    assert!(matches!(&o[0].1, Outcome::NotRun(why) if why.contains("Logo")), "{o:?}");
}

/// The 307-byte 8 x 8 baseline JPEG of cross-app fixture E (corpus PR 1412: tests/al-language-xapp-e/logo.jpg, SHA-256
/// fe4b2404...8f7d20, onprem session-system/UsAppLogoJpeg.al:18).
const XAPP_E_JPEG: [u8; 307] = [
    0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46, 0x49, 0x46, 0x00, 0x01, 0x01, 0x00, 0x00, 0x01, 0x00, 0x01, 0x00,
    0x00, 0xff, 0xdb, 0x00, 0x43, 0x00, 0x03, 0x02, 0x02, 0x03, 0x02, 0x02, 0x03, 0x03, 0x03, 0x03, 0x04, 0x03, 0x03,
    0x04, 0x05, 0x08, 0x05, 0x05, 0x04, 0x04, 0x05, 0x0a, 0x07, 0x07, 0x06, 0x08, 0x0c, 0x0a, 0x0c, 0x0c, 0x0b, 0x0a,
    0x0b, 0x0b, 0x0d, 0x0e, 0x12, 0x10, 0x0d, 0x0e, 0x11, 0x0e, 0x0b, 0x0b, 0x10, 0x16, 0x10, 0x11, 0x13, 0x14, 0x15,
    0x15, 0x15, 0x0c, 0x0f, 0x17, 0x18, 0x16, 0x14, 0x18, 0x12, 0x14, 0x15, 0x14, 0xff, 0xdb, 0x00, 0x43, 0x01, 0x03,
    0x04, 0x04, 0x05, 0x04, 0x05, 0x09, 0x05, 0x05, 0x09, 0x14, 0x0d, 0x0b, 0x0d, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14,
    0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14,
    0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0x14,
    0x14, 0x14, 0x14, 0x14, 0x14, 0x14, 0xff, 0xc0, 0x00, 0x11, 0x08, 0x00, 0x08, 0x00, 0x08, 0x03, 0x01, 0x22, 0x00,
    0x02, 0x11, 0x01, 0x03, 0x11, 0x01, 0xff, 0xc4, 0x00, 0x15, 0x00, 0x01, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x04, 0xff, 0xc4, 0x00, 0x18, 0x10, 0x01, 0x00, 0x03, 0x01,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x01, 0x17, 0x53, 0xa1, 0xff, 0xc4,
    0x00, 0x15, 0x01, 0x01, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x06, 0x07, 0xff, 0xc4, 0x00, 0x1a, 0x11, 0x00, 0x02, 0x02, 0x03, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x05, 0x16, 0x52, 0x53, 0x91, 0xf0, 0xff, 0xda, 0x00, 0x0c, 0x03, 0x01, 0x00, 0x02,
    0x11, 0x03, 0x11, 0x00, 0x3f, 0x00, 0x9a, 0xab, 0x9c, 0x78, 0x02, 0x4f, 0x31, 0x71, 0x97, 0xb6, 0x2a, 0x8e, 0xaf,
    0xa1, 0xff, 0xd9,
];

/// al-runner issue 8061: the Published Application Logo of an app whose manifest declares a baseline JPEG logo is a media with a
/// value and the same id on every read; its Media row holds the file's bytes unchanged, the picture's size, every other column
/// empty, and Mime Type image/png on BC 27.5 and 28.5, image/jpeg on BC 29.0 (onprem corpus:"LT US App Logo Jpeg"/UsLogo_Jpeg_AppE,
/// pinned). A pass without an assumption. A JPEG built otherwise stays refused; a JPEG of another size stays refused on BC 28
/// (on 27 and 29 the sizes corpus PR 1594 measured run through an assumption: `issue_9111_jpeg_logos_of_the_measured_sizes`).
#[test]
fn issue_8061_extension_logo_of_an_app_with_a_jpeg_logo() {
    let main = |mime: &str| {
        format!(
            r#"
codeunit 50000 T {{ Subtype = Test;
  [Test] procedure JpegLogo() var App: Record "Published Application"; Media: Record Media; First: Guid; InS: InStream; B: Byte; N: Integer; begin
    App.SetRange(ID, '{MAIN_ID}');
    App.SetRange("Tenant Visible", true);
    if not App.FindFirst() then Error('no row');
    if not App.Logo.HasValue() then Error('no logo');
    if IsNullGuid(App.Logo.MediaId()) then Error('null media id');
    First := App.Logo.MediaId();
    App.FindFirst();
    if App.Logo.MediaId() <> First then Error('other media id');
    Media.SetRange(ID, App.Logo.MediaId());
    if not Media.FindFirst() then Error('no media row');
    if Media.Description <> '' then Error('description');
    if Media."Mime Type" <> '{mime}' then Error('mime %1', Media."Mime Type");
    if (Media.Height <> 8) or (Media.Width <> 8) then Error('size %1 x %2', Media.Height, Media.Width);
    if (Media."Company Name" <> '') or (Media."Expiration Date" <> 0DT) or Media."Prohibit Cache" then Error('columns');
    if (Media."File Name" <> '') or (Media."Security Token" <> '') or (Media."Creating User" <> '') then Error('columns');
    if not Media.Content.HasValue() then Error('content');
    Media.CalcFields(Content);
    Media.Content.CreateInStream(InS);
    while not InS.EOS() do begin InS.Read(B); N += 1; if N = 307 then if B <> 217 then Error('last byte %1', B); end;
    if N <> 307 then Error('length %1', N); end; }}"#
        )
    };
    let jpeg = || Some(al_ir::AppLogo::File(XAPP_E_JPEG.to_vec()));
    for (target, mime) in JPEG_LOGO_MIME_8X8 {
        let o = run_over_system_as(target, MAIN_ID, jpeg(), None, &main(mime));
        assert_eq!(o[0].1, Outcome::Pass, "{target:?}: {o:?}");
        assert!(o[0].2.is_empty(), "{target:?}: pinned, no assumption");
    }
    // A JPEG built otherwise than the measured one: not measured, refused as on main. One built so in another size than 8 x 8:
    // refused on BC 28, which corpus PR 1594 did not measure on Windows.
    let sized = [
        include_bytes!("../fixtures/jpeg/wide16x8.jpg").to_vec(),
        include_bytes!("../fixtures/jpeg/big400x300.jpg").to_vec(),
    ];
    let runs = unmeasured_jpegs()
        .into_iter()
        .map(|b| (None, b))
        .chain(sized.into_iter().map(|b| (Some("28.5"), b)));
    for (target, other) in runs {
        let o = run_over_system_as(
            target,
            MAIN_ID,
            Some(al_ir::AppLogo::File(other)),
            None,
            &main("image/jpeg"),
        );
        assert!(matches!(&o[0].1, Outcome::NotRun(why) if why.contains("Logo")), "{o:?}");
    }
}

/// The Mime Type of the pinned 8 x 8 JPEG logo's Media row per version (corpus:"LT US App Logo Jpeg"/UsLogo_Jpeg_AppE).
const JPEG_LOGO_MIME_8X8: [(Option<&str>, &str); 3] = [
    (Some("27.5"), "image/png"),
    (Some("28.5"), "image/png"),
    (Some("29.0"), "image/jpeg"),
];

/// al-runner issue 9111: the four JPEG logos of open corpus PR 1594 (UsAppLogoJpegSizes.al: baseline 535 x 534, 16 x 8 and
/// 400 x 300, progressive 535 x 534) on Windows BC 27.5 and 29.0: the Logo has a value, its Media row holds the file's bytes,
/// Mime Type image/jpeg and the picture's size. A pass through assumption `app-logo-jpeg-sizes`; BC 28 stays refused, and so
/// does the measured 535 x 534 file with a JFIF header of units 1 and 96 dpi.
#[test]
fn issue_9111_jpeg_logos_of_the_measured_sizes() {
    let main = |w: i32, h: i32, len: usize| {
        format!(
            r#"
codeunit 50000 T {{ Subtype = Test;
  [Test] procedure JpegLogo() var App: Record "Published Application"; Media: Record Media; InS: InStream; B: Byte; N: Integer; begin
    App.SetRange(ID, '{MAIN_ID}');
    App.SetRange("Tenant Visible", true);
    if not App.FindFirst() then Error('no row');
    if not App.Logo.HasValue() then Error('no logo');
    Media.SetRange(ID, App.Logo.MediaId());
    if not Media.FindFirst() then Error('no media row');
    if Media."Mime Type" <> 'image/jpeg' then Error('mime %1', Media."Mime Type");
    if (Media.Width <> {w}) or (Media.Height <> {h}) then Error('size %1 x %2', Media.Width, Media.Height);
    Media.CalcFields(Content);
    Media.Content.CreateInStream(InS);
    while not InS.EOS() do begin InS.Read(B); N += 1; end;
    if N <> {len} then Error('length %1', N); end; }}"#
        )
    };
    let logos: [(&[u8], i32, i32); 4] = [
        (include_bytes!("../fixtures/jpeg/base535x534.jpg"), 535, 534),
        (include_bytes!("../fixtures/jpeg/wide16x8.jpg"), 16, 8),
        (include_bytes!("../fixtures/jpeg/big400x300.jpg"), 400, 300),
        (include_bytes!("../fixtures/jpeg/prog535x534.jpg"), 535, 534),
    ];
    for (bytes, w, h) in logos {
        let code = main(w, h, bytes.len());
        for target in ["27.5", "29.0"] {
            let o = run_over_system_as(
                Some(target),
                MAIN_ID,
                Some(al_ir::AppLogo::File(bytes.to_vec())),
                None,
                &code,
            );
            assert_eq!(o[0].1, Outcome::Pass, "{target} {w} x {h}: {o:?}");
            assert_eq!(
                o[0].2,
                [al_builtins::assumptions::Assumption::AppLogoJpegSizes],
                "{target}"
            );
        }
        let o = run_over_system_as(
            Some("28.5"),
            MAIN_ID,
            Some(al_ir::AppLogo::File(bytes.to_vec())),
            None,
            &code,
        );
        assert!(
            matches!(&o[0].1, Outcome::NotRun(why) if why.contains("Logo")),
            "28.5 {w} x {h}: {o:?}"
        );
    }
    let mut dpi96 = include_bytes!("../fixtures/jpeg/base535x534.jpg").to_vec();
    dpi96[13..18].copy_from_slice(&[1, 0, 0x60, 0, 0x60]);
    let o = run_over_system_as(
        Some("29.0"),
        MAIN_ID,
        Some(al_ir::AppLogo::File(dpi96)),
        None,
        &main(535, 534, 14191),
    );
    assert!(matches!(&o[0].1, Outcome::NotRun(why) if why.contains("Logo")), "{o:?}");
}

/// al-runner issue 9111: the import the Guided Experience makes of an app's logo (`Icon.ImportStream(InStream, ExtensionId)`: two
/// arguments, a Guid description, a Media field that holds none). For a logo of open corpus PR 1594 on BC 27 and 29 its Tenant
/// Media row has the picture's size and Mime Type image/jpeg (UsAppLogoJpegSizes.al UsLogo_GuidedExperienceIcon_*), through
/// assumption `app-logo-jpeg-sizes`, and its content is the file with bytes 14, 16 and 18 (1-based) set to 1, 0, 0 as Windows BC
/// stores it (corpus PR 1594 at d030ce03, 'icon vs logo media, differing bytes'), of the file's length. A text description, and
/// BC 28, keep main's 0 x 0 and the file's bytes. The other columns of the logo's own Media row refuse (the probe does not
/// observe them).
#[test]
fn issue_9111_guided_experience_icon_of_a_measured_logo() {
    let main = |description: &str, check: &str| {
        format!(
            r#"
table 50001 Holder {{ fields {{ field(1; K; Integer) {{ }} field(2; Pic; Media) {{ }} }} keys {{ key(PK; K) {{ }} }} }}
codeunit 50000 T {{ Subtype = Test;
  [Test] procedure Icon() var App: Record "Published Application"; Media: Record Media; H: Record Holder; TM: Record "Tenant Media";
    InS: InStream; B: Byte; N: Integer; I: Integer; T: Text; Id: Guid; begin
    Id := '{MAIN_ID}';
    App.SetRange(ID, Id);
    App.SetRange("Tenant Visible", true);
    App.FindFirst();
    Media.SetRange(ID, App.Logo.MediaId());
    Media.FindFirst();
    Media.CalcFields(Content);
    Media.Content.CreateInStream(InS);
    H.K := 1;
    H.Pic.ImportStream(InS, {description});
    H.Insert();
    TM.SetRange(ID, H.Pic.MediaId());
    TM.FindFirst();
    {check} end; }}"#
        )
    };
    let size = |w: i32, h: i32, mime: &str| {
        format!(
            "if (TM.Width <> {w}) or (TM.Height <> {h}) then Error('size %1 x %2', TM.Width, TM.Height); \
             if TM.\"Mime Type\" <> '{mime}' then Error('mime %1', TM.\"Mime Type\");"
        )
    };
    let length = |len: usize| {
        format!(
            "TM.CalcFields(Content); TM.Content.CreateInStream(InS); \
             while not InS.EOS() do begin InS.Read(B); N += 1; end; if N <> {len} then Error('length %1', N);"
        )
    };
    let header = |expected: &str| {
        format!(
            "TM.CalcFields(Content); TM.Content.CreateInStream(InS); \
             while (not InS.EOS()) and (N < 18) do begin InS.Read(B); N += 1; I := B; \
             if N in [14, 16, 18] then T += Format(I); end; \
             if T <> '{expected}' then Error('header %1', T);"
        )
    };
    let g = || {
        Some(al_ir::AppLogo::File(
            include_bytes!("../fixtures/jpeg/base535x534.jpg").to_vec(),
        ))
    };
    let e = || Some(al_ir::AppLogo::File(XAPP_E_JPEG.to_vec()));
    let assumed = [al_builtins::assumptions::Assumption::AppLogoJpegSizes];
    for target in ["27.5", "29.0"] {
        let o = run_over_system_as(
            Some(target),
            MAIN_ID,
            g(),
            None,
            &main("Id", &size(535, 534, "image/jpeg")),
        );
        assert_eq!(
            (&o[0].1, &o[0].2[..]),
            (&Outcome::Pass, &assumed[..]),
            "{target} G: {o:?}"
        );
        for (what, check) in [("length", length(14191)), ("header", header("100"))] {
            let o = run_over_system_as(Some(target), MAIN_ID, g(), None, &main("Id", &check));
            assert_eq!(
                (&o[0].1, &o[0].2[..]),
                (&Outcome::Pass, &assumed[..]),
                "{target} G {what}: {o:?}"
            );
        }
        let o = run_over_system_as(Some(target), MAIN_ID, e(), None, &main("Id", &size(8, 8, "image/jpeg")));
        assert_eq!(
            (&o[0].1, &o[0].2[..]),
            (&Outcome::Pass, &assumed[..]),
            "{target} E: {o:?}"
        );
        for (what, check) in [("length", length(307)), ("header", header("100"))] {
            let o = run_over_system_as(Some(target), MAIN_ID, e(), None, &main("Id", &check));
            assert_eq!(
                (&o[0].1, &o[0].2[..]),
                (&Outcome::Pass, &assumed[..]),
                "{target} E {what}: {o:?}"
            );
        }
    }
    // Not the measured call: a text description (main's 0 x 0 stays); BC 28 (main's answer for the pinned 8 x 8 logo).
    let o = run_over_system_as(
        Some("29.0"),
        MAIN_ID,
        g(),
        None,
        &main("'a logo'", &size(0, 0, "application/octet-stream")),
    );
    assert_eq!(o[0].1, Outcome::Pass, "text description: {o:?}");
    let o = run_over_system_as(Some("29.0"), MAIN_ID, g(), None, &main("'a logo'", &header("011")));
    assert_eq!(o[0].1, Outcome::Pass, "text description, header: {o:?}");
    let o = run_over_system_as(
        Some("28.5"),
        MAIN_ID,
        e(),
        None,
        &main("Id", &size(0, 0, "application/octet-stream")),
    );
    assert_eq!((&o[0].1, o[0].2.is_empty()), (&Outcome::Pass, true), "28.5 E: {o:?}");
    let o = run_over_system_as(Some("28.5"), MAIN_ID, e(), None, &main("Id", &header("011")));
    assert_eq!(
        (&o[0].1, o[0].2.is_empty()),
        (&Outcome::Pass, true),
        "28.5 E header: {o:?}"
    );
    // The logo's own Media row: its other columns are the blank row (corpus UsAppLogoJpegSizes.al "Columns (asserted)").
    let o = run_over_system_as(
        Some("29.0"),
        MAIN_ID,
        g(),
        None,
        &main(
            "Id",
            "if Media.Description <> '' then Error('d'); if Media.\"File Name\" <> '' then Error('f');",
        ),
    );
    assert_eq!(
        (&o[0].1, &o[0].2[..]),
        (&Outcome::Pass, &assumed[..]),
        "G Description: {o:?}"
    );
}

/// JPEG files built otherwise than the measured logo [`XAPP_E_JPEG`]: progressive (start-of-frame FF C2), cut after the
/// start-of-frame segment, bytes after FF D9, one component, an EXIF segment after the JFIF one, and precision 12.
fn unmeasured_jpegs() -> Vec<Vec<u8>> {
    let sof = XAPP_E_JPEG.windows(2).position(|w| w == [0xFF, 0xC0]).unwrap();
    let sos = XAPP_E_JPEG.windows(2).position(|w| w == [0xFF, 0xDA]).unwrap();
    let mut progressive = XAPP_E_JPEG.to_vec();
    progressive[sof + 1] = 0xC2;
    let cut = XAPP_E_JPEG[..sos].to_vec();
    let mut trailing = XAPP_E_JPEG.to_vec();
    trailing.extend_from_slice(b"GE");
    let mut gray = XAPP_E_JPEG.to_vec();
    gray[sof + 9] = 1;
    let mut exif = XAPP_E_JPEG[..20].to_vec();
    exif.extend_from_slice(&[0xFF, 0xE1, 0x00, 0x08, b'E', b'x', b'i', b'f', 0, 0]);
    exif.extend_from_slice(&XAPP_E_JPEG[20..]);
    let mut precision = XAPP_E_JPEG.to_vec();
    precision[sof + 4] = 12;
    // The images of the round-2 review of al-runner PR 8131: bytes and a second FF D9 after the real end marker
    // (trail_ffd9.jpg), the file twice (double.jpg), FF D9 right after the start-of-scan header (noscan.jpg), and a width
    // of 0 in the frame (zerowidth.jpg); a height of 0 (the height comes from a DNL marker) and a restart marker.
    let mut trail_ffd9 = XAPP_E_JPEG.to_vec();
    trail_ffd9.extend_from_slice(b"XXXX\xff\xd9");
    let double = [XAPP_E_JPEG, XAPP_E_JPEG].concat();
    let mut noscan = XAPP_E_JPEG[..sos + 14].to_vec();
    noscan.extend_from_slice(&[0xFF, 0xD9]);
    let mut zero_width = XAPP_E_JPEG.to_vec();
    zero_width[sof + 7..sof + 9].copy_from_slice(&[0, 0]);
    let mut zero_height = XAPP_E_JPEG.to_vec();
    zero_height[sof + 5..sof + 7].copy_from_slice(&[0, 0]);
    let mut restart = XAPP_E_JPEG[..sos + 15].to_vec();
    restart.extend_from_slice(&[0xFF, 0xD0]);
    restart.extend_from_slice(&XAPP_E_JPEG[sos + 15..]);
    vec![
        progressive,
        cut,
        trailing,
        gray,
        exif,
        precision,
        trail_ffd9,
        double,
        noscan,
        zero_width,
        zero_height,
        restart,
    ]
}

/// The JPEG logo reader takes the measured file's structure by equality and reads the size from its frame.
#[test]
fn jfif_logo_size_takes_the_measured_structure_only() {
    assert_eq!(al_builtins::media::jfif_logo_size(&XAPP_E_JPEG), Some((8, 8)));
    // Two baseline JFIF files of the same structure in other sizes (round-2 review of al-runner PR 8131).
    let wide = include_bytes!("../fixtures/jpeg/wide16x8.jpg");
    assert_eq!(al_builtins::media::jfif_logo_size(wide), Some((16, 8)));
    let big = include_bytes!("../fixtures/jpeg/big400x300.jpg");
    assert_eq!(al_builtins::media::jfif_logo_size(big), Some((400, 300)));
    // The logos of corpus PR 1594: baseline and progressive 535 x 534, each read by its own walk only, all with its JFIF header.
    let base = include_bytes!("../fixtures/jpeg/base535x534.jpg");
    let prog = include_bytes!("../fixtures/jpeg/prog535x534.jpg");
    assert_eq!(al_builtins::media::jfif_logo_size(base), Some((535, 534)));
    assert_eq!(al_builtins::media::jfif_progressive_logo_size(base), None);
    assert_eq!(al_builtins::media::jfif_progressive_logo_size(prog), Some((535, 534)));
    assert_eq!(al_builtins::media::jfif_logo_size(prog), None);
    let probed = |b: &[u8]| al_builtins::media::measured_jpeg_logo(b, None).map(|r| r.value);
    use al_builtins::media::MeasuredJpegLogo::{Fixture8x8, Sized};
    assert_eq!(probed(&base[..]), Some(Sized(535, 534)));
    assert_eq!(probed(&prog[..]), Some(Sized(535, 534)));
    assert_eq!(probed(&wide[..]), Some(Sized(16, 8)));
    assert_eq!(probed(&big[..]), Some(Sized(400, 300)));
    assert_eq!(probed(&XAPP_E_JPEG[..]), Some(Fixture8x8));
    // The progressive walk: a restart marker in a scan, bytes after FF D9, a cut file, a scan before the frame.
    let sos = prog.windows(2).position(|w| w == [0xFF, 0xDA]).unwrap();
    let mut restart = prog[..sos + 15].to_vec();
    restart.extend_from_slice(&[0xFF, 0xD0]);
    restart.extend_from_slice(&prog[sos + 15..]);
    let mut trailing = prog.to_vec();
    trailing.extend_from_slice(b"GE");
    let cut = prog[..prog.len() - 2].to_vec();
    for other in [restart, trailing, cut] {
        assert_eq!(al_builtins::media::jfif_progressive_logo_size(&other), None);
    }
    for other in unmeasured_jpegs() {
        assert_eq!(
            al_builtins::media::jfif_logo_size(&other),
            None,
            "{:02x?}",
            &other[..24]
        );
    }
}

/// al-runner issue 8061: a dependency app published as global rests on `dependency-published-as-global`; its JPEG logo, pinned
/// only on a row that rests on no assumption (corpus:"LT US App Logo Jpeg"/UsLogo_Jpeg_AppE), is not served on that row, and its Media row is not
/// listed either (`apps::served_logo`, the one owner of both). A read of the Logo refuses.
#[test]
fn issue_8061_jpeg_logo_of_a_dependency_published_as_global_is_refused() {
    let main = format!(
        r#"
codeunit 50000 T {{ Subtype = Test;
  [Test] procedure DepLogo() var App: Record "Published Application"; begin
    App.SetRange(ID, '{DEP_ID}');
    if not App.FindFirst() then Error('no row');
    if not App.Logo.HasValue() then Error('no logo'); end; }}"#
    );
    let dep = "codeunit 50100 D { }";
    let jpeg = Some(al_ir::AppLogo::File(XAPP_E_JPEG.to_vec()));
    let o = run_over_system_with(None, MAIN_ID, None, Some((dep, jpeg.clone())), true, &main);
    assert!(matches!(&o[0].1, Outcome::NotRun(why) if why.contains("Logo")), "{o:?}");
    // Published as Dev (the default): the logo is served, without an assumption.
    let o = run_over_system_with(None, MAIN_ID, None, Some((dep, jpeg)), false, &main);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

/// al-runner issue 6148: Guided Experience Impl.InsertGuidedExperienceItem imports the app's logo with the extension id (a
/// Guid) as the description: `Icon.ImportStream(IconInStream, ExtensionId)`. The Tenant Media row's Description is the
/// Guid's text form in braces and upper case, MIME type image/png, the picture's size, no file name. Pin: onprem
/// corpus:"LT US App Logo"/UsLogo_GuidedExperienceIcon_CallerD UsLogo_GuidedExperienceIcon_CallerD (corpus PR 816). Its bytes (re-encoded) stay refused.
#[test]
fn issue_6148_media_import_stream_with_a_guid_description() {
    let main = format!(
        r#"
table 50100 "UR Icon" {{ fields {{ field(1; Code; Code[10]) {{ }} field(2; Icon; Media) {{ }} }} keys {{ key(PK; Code) {{ Clustered = true; }} }} }}
codeunit 50000 T {{ Subtype = Test;
  [Test] procedure ImportWithGuid() var App: Record "Published Application"; Media: Record Media; R: Record "UR Icon"; TM: Record "Tenant Media"; InS: InStream; Id: Guid; begin
    Id := '{MAIN_ID}';
    App.SetRange(ID, Id);
    App.FindFirst();
    Media.SetRange(ID, App.Logo.MediaId());
    Media.FindFirst();
    Media.CalcFields(Content);
    Media.Content.CreateInStream(InS);
    R.Code := 'A';
    R.Icon.ImportStream(InS, Id);
    R.Insert();
    TM.Get(R.Icon.MediaId());
    if TM.Description <> '{{5D86850B-0D76-4ECA-BD7B-951AD998E997}}' then Error('description %1', TM.Description);
    if TM."Mime Type" <> 'image/png' then Error('mime %1', TM."Mime Type");
    if (TM.Width <> 1) or (TM.Height <> 1) then Error('size'); end; }}"#
    );
    all_pass(run_over_system(
        MAIN_ID,
        Some(al_ir::AppLogo::File(TINY_PNG.to_vec())),
        None,
        &main,
    ));
    // BC re-encodes the picture it imports (the file header of corpus:"LT US App Logo"; corpus:"W7 Media Probes"/ExportStream_OfAnImportedPicture): a look at the Tenant Media bytes is refused.
    let look = main
        .replace(
            "if (TM.Width <> 1) or (TM.Height <> 1) then Error('size'); end;",
            "TM.CalcFields(Content); TM.Content.CreateInStream(InS); InS.Read(B); end;",
        )
        .replace("InS: InStream;", "InS: InStream; B: Byte;");
    let o = run_over_system(MAIN_ID, Some(al_ir::AppLogo::File(TINY_PNG.to_vec())), None, &look);
    assert!(matches!(&o[0].1, Outcome::NotRun(_)), "{o:?}");
}

/// Media rows other than an app's logo and the null id are not pinned: a read of another id is refused.
#[test]
fn media_row_of_another_id_stays_refused() {
    let main = r#"
codeunit 50000 T { Subtype = Test;
  [Test] procedure Other() var Media: Record Media; begin
    Media.SetRange(ID, '{11111111-2222-3333-4444-555555555555}');
    if Media.FindFirst() then; end; }"#;
    let o = run_over_system(MAIN_ID, Some(al_ir::AppLogo::File(TINY_PNG.to_vec())), None, main);
    assert!(matches!(&o[0].1, Outcome::NotRun(_)), "{o:?}");
}

/// al-runner issue 6191: ForNAV's GetBuiltInLayout reads "User Defined" (column 14) of the Report Layout List rows of a
/// report while an app installs. A built-in RDLC or Word layout is not user defined; a report without layouts has no
/// rows. Pin: metadata/platform-tables/UgReportLayoutList.al:112, :146.
#[test]
fn issue_6191_built_in_layout_is_not_user_defined() {
    let main = r#"
report 50100 "UR Layouts" { DefaultRenderingLayout = Rdlc;
  dataset { dataitem(I; Integer) { column(N; Number) { } } }
  rendering { layout(Rdlc) { Type = RDLC; LayoutFile = 'a.rdl'; } layout(Word) { Type = Word; LayoutFile = 'a.docx'; } } }
report 50101 "UR No Layout" { dataset { dataitem(I; Integer) { column(N; Number) { } } } }
codeunit 50000 T { Subtype = Test;
  [Test] procedure GetBuiltInLayout() var L: Record "Report Layout List"; begin
    L.SetRange("Report ID", Report::"UR Layouts");
    L.SetRange("User Defined", false);
    if L.Count() <> 2 then Error('count %1', L.Count());
    L.FindFirst();
    if L."User Defined" then Error('user defined'); end;
  [Test] procedure NoLayout() var L: Record "Report Layout List"; begin
    L.SetRange("Report ID", Report::"UR No Layout");
    if not L.IsEmpty() then Error('rows'); end; }"#;
    all_pass(run_over_system(MAIN_ID, Some(al_ir::AppLogo::None), None, main));
}

/// Issue 6213: a conditional expression with a Text[N] true branch and an unbounded Text false branch (a Text variable or a
/// StrSubstNo result). A false value that fits is returned unchanged; a longer one raises StringLengthExceeded with the value
/// in the message cut to its first 200 characters plus `...`. Pins: corpus:"LT UP Ternary Tests" (corpus PR 808, branch
/// commit 910da83e) UP_Ternary_Text250TrueUnboundedTextFalse and _Length; corpus:"Test Ternary Contracts" PYC_Ternary_MoreBranchPairs
/// (Text[10] against a 12-character Text).
const ISSUE_6213_OBJECTS: &str = "
codeunit 50100 \"TT Url Builder\"
{
    var
        BaseUrl: Text[250];
        AccountName: Text;
        Short: Text[30];

    procedure SetAccountName(NewAccountName: Text)
    begin
        AccountName := NewAccountName;
    end;

    procedure SetBaseUrl(NewBaseUrl: Text[250])
    begin
        BaseUrl := NewBaseUrl;
    end;

    procedure GetBaseUrl(): Text[250]
    begin
        exit(BaseUrl);
    end;

    procedure GetUrl(): Text
    var
        BaseUrlTok: Label 'https://%1.blob.core.windows.net', Locked = true;
    begin
        exit(BaseUrl <> '' ? GetBaseUrl() : StrSubstNo(BaseUrlTok, AccountName));
    end;

    procedure GetUrlFromText(): Text
    var
        Fallback: Text;
    begin
        Fallback := 'https://' + AccountName;
        exit(BaseUrl <> '' ? BaseUrl : Fallback);
    end;

    procedure GetIntoText(): Text
    var
        Result: Text;
    begin
        Result := BaseUrl <> '' ? BaseUrl : AccountName;
        exit(Result);
    end;

    procedure GetShort(): Text
    begin
        exit(Short <> '' ? Short : AccountName);
    end;
}

codeunit 50101 T
{
    Subtype = Test;

    [Test]
    procedure FalseValueThatFits()
    var
        Builder: Codeunit \"TT Url Builder\";
    begin
        Builder.SetAccountName('acct');
        if Builder.GetUrl() <> 'https://acct.blob.core.windows.net' then
            Error('got %1', Builder.GetUrl());
        if Builder.GetUrlFromText() <> 'https://acct' then
            Error('got %1', Builder.GetUrlFromText());
        if Builder.GetIntoText() <> 'acct' then
            Error('got %1', Builder.GetIntoText());
        Builder.SetBaseUrl('https://custom.example');
        if Builder.GetUrl() <> 'https://custom.example' then
            Error('got %1', Builder.GetUrl());
    end;

    [Test]
    procedure FalseValueTooLong()
    var
        Builder: Codeunit \"TT Url Builder\";
    begin
        Builder.SetAccountName(PadStr('', 300, 'a'));
        asserterror Builder.GetIntoText();
        if GetLastErrorCode() <> 'StringLengthExceeded' then
            Error('code %1', GetLastErrorCode());
        if GetLastErrorText() <> 'The length of the string is 300, but it must be less than or equal to 250 characters. Value: ' + PadStr('', 200, 'a') + '...' then
            Error('text %1', GetLastErrorText());
    end;

    [Test]
    procedure OtherLength()
    var
        Builder: Codeunit \"TT Url Builder\";
    begin
        Builder.SetAccountName('acct');
        if Builder.GetShort() <> 'acct' then
            Error('got %1', Builder.GetShort());
    end;
}";

#[test]
fn issue_6213_text_n_true_branch_and_unbounded_text_false_branch() {
    // Another length than 10 and 250 (here Text[30]) runs too: the false branch converts to the true branch's Text[N] for
    // every length (corpus:"LT Y31 Cd Text10"/Text10_Text Text10_Text).
    for (name, outcome) in run_with_deps(&[], ISSUE_6213_OBJECTS) {
        assert_eq!(outcome, Outcome::Pass, "{name}");
    }
}

/// Issue 6213 (reopened): a Text[50] true branch and a built-in function returning Text as false branch (CompanyName(),
/// UserId(), Format(x)) compiles; a false value that fits is returned unchanged, and the result assigned to a shorter Text
/// fails as that assignment does. Pins: corpus:"LT SS Ternary Builtin" (corpus branch al-runtime-rs-staging-ss1030 at
/// c36d14ea, not yet on master): Ternary_TextNTrue_BuiltinFalse_ValuesAndLengths (corpus:"LT SS Ternary Builtin"/Ternary_TextNTrue_BuiltinFalse_ValuesAndLengths) and _IntoShorterTarget (corpus:"LT SS Ternary Builtin"/Ternary_TextNTrue_BuiltinFalse_IntoShorterTarget).
/// A false value longer than 50 raises StringLengthExceeded when the branch is taken, as a false branch longer than the true
/// branch's Text[N] does (corpus:"LT Y31 Cd Text10"/Text10_Text Text10_Text, `eleven` and `guidlow`).
const ISSUE_6213B_OBJECTS: &str = "
codeunit 50100 \"TB Holder\"
{
    var
        Named: Text[50];

    procedure SetNamed(NewName: Text[50])
    begin
        Named := NewName;
    end;

    procedure Company(): Text
    var
        Result: Text;
    begin
        Result := Named <> '' ? Named : CompanyName();
        exit(Result);
    end;

    procedure User(): Text
    begin
        exit(Named <> '' ? Named : UserId());
    end;

    procedure Formatted(Value: Integer): Text
    begin
        exit(Named <> '' ? Named : Format(Value));
    end;

    procedure CompanyIntoText10(var Target: Text[10])
    begin
        Target := Named <> '' ? Named : CompanyName();
    end;

    procedure Long(): Text
    begin
        exit(Named <> '' ? Named : PadStr('', 60, 'x'));
    end;
}

codeunit 50101 T
{
    Subtype = Test;

    [Test]
    procedure ValuesAndLengths()
    var
        Holder: Codeunit \"TB Holder\";
    begin
        if Holder.Company() <> CompanyName() then
            Error('company %1', Holder.Company());
        if Holder.User() <> UserId() then
            Error('user %1', Holder.User());
        if Holder.Formatted(12345) <> '12345' then
            Error('format %1', Holder.Formatted(12345));
        Holder.SetNamed('Named Company');
        if (Holder.Company() <> 'Named Company') or (Holder.User() <> 'Named Company') or (Holder.Formatted(12345) <> 'Named Company') then
            Error('set');
        if StrLen(Holder.Company()) <> 13 then
            Error('len');
    end;

    [Test]
    procedure IntoShorterTarget()
    var
        Holder: Codeunit \"TB Holder\";
        Target: Text[10];
    begin
        Holder.SetNamed('Short');
        Holder.CompanyIntoText10(Target);
        if Target <> 'Short' then
            Error('fits %1', Target);
        Holder.SetNamed('');
        asserterror Holder.CompanyIntoText10(Target);
        if GetLastErrorText() <> StrSubstNo('The length of the string is %1, but it must be less than or equal to 10 characters. Value: %2', StrLen(CompanyName()), CompanyName()) then
            Error('text %1', GetLastErrorText());
        if (Target <> 'Short') or (MaxStrLen(Target) <> 10) then
            Error('target %1', Target);
    end;

    [Test]
    procedure LongerThanTheTrueBranch()
    var
        Holder: Codeunit \"TB Holder\";
    begin
        Holder.Long();
    end;
}";

#[test]
fn issue_6213_text_50_true_branch_and_builtin_text_false_branch() {
    for (name, outcome) in run_with_deps(&[], ISSUE_6213B_OBJECTS) {
        if name.ends_with("LongerThanTheTrueBranch") {
            assert!(
                matches!(&outcome, Outcome::Fail(why) if why.starts_with("The length of the string is 60, but it must be less than or equal to 50 characters.")),
                "{outcome:?}"
            );
        } else {
            assert_eq!(outcome, Outcome::Pass, "{name}");
        }
    }
}

/// Issue 6215: an interface true branch and a codeunit false branch that implements it compiles and the false branch calls
/// the codeunit's implementation. Pin: corpus:"LT UP Ternary Tests" (corpus PR 808, branch commit 910da83e)
/// UP_Ternary_InterfaceTrueCodeunitFalse.
const ISSUE_6215_OBJECTS: &str = "
interface \"TI Preview\" { procedure GetPreview(): Text; }
interface \"TI Selector\" { procedure GetName(): Text; }
codeunit 50100 \"TI Special\" implements \"TI Preview\", \"TI Selector\"
{
    procedure GetPreview(): Text begin exit('special'); end;
    procedure GetName(): Text begin exit('special'); end;
}
codeunit 50101 \"TI Default\" implements \"TI Preview\"
{
    procedure GetPreview(): Text begin exit('default'); end;
}
codeunit 50102 \"TI Factory\"
{
    procedure GetSelector(): Interface \"TI Selector\"
    var
        Special: Codeunit \"TI Special\";
    begin
        exit(Special);
    end;

    procedure ViaCast(UseSpecial: Boolean): Interface \"TI Preview\"
    var
        Default: Codeunit \"TI Default\";
    begin
        exit(UseSpecial ? (GetSelector() as \"TI Preview\") : Default);
    end;

    procedure Assigned(UseSpecial: Boolean): Text
    var
        Default: Codeunit \"TI Default\";
        Special: Codeunit \"TI Special\";
        Preview: Interface \"TI Preview\";
        Chosen: Interface \"TI Preview\";
    begin
        Preview := Special;
        Chosen := UseSpecial ? Preview : Default;
        exit(Chosen.GetPreview());
    end;
}
codeunit 50103 T
{
    Subtype = Test;

    [Test]
    procedure InterfaceTrueCodeunitFalse()
    var
        Factory: Codeunit \"TI Factory\";
    begin
        if Factory.ViaCast(false).GetPreview() <> 'default' then
            Error('cast false %1', Factory.ViaCast(false).GetPreview());
        if Factory.ViaCast(true).GetPreview() <> 'special' then
            Error('cast true %1', Factory.ViaCast(true).GetPreview());
        if Factory.Assigned(false) <> 'default' then
            Error('assigned false');
        if Factory.Assigned(true) <> 'special' then
            Error('assigned true');
    end;
}";

#[test]
fn issue_6215_interface_true_branch_and_implementing_codeunit_false_branch() {
    all_pass(run_with_deps(&[], ISSUE_6215_OBJECTS));
}

/// Issue 6217: addafter/addlast of a promoted category group the page does not declare (Category_Category7,
/// Category_Category12, Category_New) compiles and the extension's action and actionref run from a TestPage. Pin:
/// corpus:"LT UP Promoted Tests" (corpus PR 808, branch commit 910da83e).
fn issue_6217_objects(anchor: &str) -> String {
    format!(
        "
table 50100 \"MA Entry\" {{ fields {{ field(1; \"No.\"; Code[20]) {{ }} }} keys {{ key(PK; \"No.\") {{ Clustered = true; }} }} }}
codeunit 50104 \"MA Log\" {{ SingleInstance = true; var L: Text; procedure Add(E: Text) begin L += E; end; procedure Take(): Text begin exit(L); end; }}
page 50101 \"MA List\"
{{
    PageType = List;
    SourceTable = \"MA Entry\";
    layout {{ area(Content) {{ repeater(Lines) {{ field(\"No.\"; Rec.\"No.\") {{ }} }} }} }}
    actions
    {{
        area(Processing)
        {{
            action(Post) {{ Caption = 'Post'; trigger OnAction() begin end; }}
        }}
        area(Promoted)
        {{
            group(Category_Process) {{ Caption = 'Process'; actionref(Post_Promoted; Post) {{ }} }}
            group(Category_Category4) {{ Caption = 'Page'; }}
        }}
    }}
}}
pageextension 50102 \"MA List Ext\" extends \"MA List\"
{{
    actions
    {{
        addlast(Processing)
        {{
            action(OpenSomething)
            {{
                Caption = 'Open Something';
                ApplicationArea = All;
                trigger OnAction() var Log: Codeunit \"MA Log\"; begin Log.Add('x'); end;
            }}
        }}
        {anchor}
        {{
            group(MyCategory)
            {{
                Caption = 'My Category';
                actionref(OpenSomething_Promoted; OpenSomething) {{ }}
            }}
        }}
    }}
}}
codeunit 50103 T
{{
    Subtype = Test;

    [Test]
    procedure P()
    var
        MAList: TestPage \"MA List\";
        Log: Codeunit \"MA Log\";
        R: Record \"MA Entry\";
    begin
        R.\"No.\" := 'A';
        R.Insert();
        MAList.OpenView();
        MAList.OpenSomething.Invoke();
        MAList.OpenSomething_Promoted.Invoke();
        MAList.Close();
        if Log.Take() <> 'xx' then
            Error('log %1', Log.Take());
    end;
}}"
    )
}

#[test]
fn issue_6217_extension_adds_after_an_undeclared_promoted_category() {
    for anchor in [
        "addafter(Category_Category7)",
        "addlast(Category_Category7)",
        "addafter(Category_Category12)",
        "addafter(Category_New)",
        "addlast(Category_New)",
    ] {
        let results = run_with_deps(&[], &issue_6217_objects(anchor));
        assert!(!results.is_empty(), "{anchor}");
        for (name, outcome) in results {
            assert_eq!(outcome, Outcome::Pass, "{anchor}: {name}");
        }
    }
}

/// Issue 6217: the forms corpus PR 808 does not pin (addbefore/addfirst) stay refused as not pinned. Another numbered group from
/// 4 to 20 is the same implicit group (al-runner issue 6646, tests/suite/pageext_implicit_promoted.rs).
#[test]
fn issue_6217_unpinned_promoted_category_forms_stay_refused() {
    for anchor in ["addbefore(Category_Category7)", "addfirst(Category_Category7)"] {
        let results = run_with_deps(&[], &issue_6217_objects(anchor));
        assert!(
            matches!(&results[..], [(_, Outcome::NotRun(why))] if why.contains("not pinned")),
            "{anchor}: {results:?}"
        );
    }
}

/// Issue 6219: a page extension reads its base page's protected var through `CurrPage.` and assigns the plain name. Pin:
/// corpus:"LT UP Page Ext Tests" (corpus PR 808, branch commit 910da83e) UP_PageExt_ReadsProtectedVarThroughCurrPage.
/// Assigning through `CurrPage.<var>` is not pinned (real BC failed to open the page in the writer's probe) and stays refused.
fn issue_6219_objects(trigger_body: &str) -> String {
    format!(
        "
table 50100 \"CP Entry\" {{ fields {{ field(1; \"No.\"; Code[20]) {{ }} }} keys {{ key(PK; \"No.\") {{ Clustered = true; }} }} }}
page 50101 \"CP List\"
{{
    PageType = List;
    SourceTable = \"CP Entry\";
    layout {{ area(Content) {{ repeater(Lines) {{ field(\"No.\"; Rec.\"No.\") {{ }} }} }} }}
    actions
    {{
        area(Processing)
        {{
            action(Apply) {{ Caption = 'Apply'; Enabled = ApplyEnabled; trigger OnAction() begin end; }}
        }}
    }}
    trigger OnOpenPage()
    begin
        ApplyEnabled := false;
    end;

    protected var
        ApplyEnabled: Boolean;
}}
pageextension 50102 \"CP List Ext\" extends \"CP List\"
{{
    trigger OnOpenPage()
    begin
        {trigger_body}
    end;
}}
codeunit 50103 T
{{
    Subtype = Test;

    [Test]
    procedure P()
    var
        CPList: TestPage \"CP List\";
    begin
        CPList.OpenView();
        if not CPList.Apply.Enabled() then
            Error('not enabled');
        CPList.Close();
    end;
}}"
    )
}

#[test]
fn issue_6219_extension_reads_protected_var_through_currpage() {
    all_pass(run_with_deps(
        &[],
        &issue_6219_objects("ApplyEnabled := not CurrPage.ApplyEnabled;"),
    ));
}

#[test]
fn issue_6219_assigning_through_currpage_stays_refused() {
    let results = run_with_deps(&[], &issue_6219_objects("CurrPage.ApplyEnabled := true;"));
    assert!(
        matches!(&results[..], [(_, Outcome::NotRun(why))] if why.contains("CurrPage.ApplyEnabled") && why.contains("not pinned")),
        "{results:?}"
    );
}

/// al-runner #6412: MaxIteration on a data item over a record table stops it after that many rows, a skipped row counting
/// toward them, and the record stands on the next row in OnPostDataItem (reports/dataset/
/// SgMaxIterationTable.al with corpus:"LT MaxIter Zero"; corpus branch al-runtime-rs-staging-y11
/// corpus:"LT Y11 MI Tests").
#[test]
fn issue_6412_max_iteration_caps_a_record_data_item() {
    let main = "
table 69640 \"UR MI Row\" { fields { field(1; No; Integer) { } } keys { key(PK; No) { Clustered = true; } } }
codeunit 69641 \"UR MI Log\" { SingleInstance = true; var T: Text;
  procedure Add(S: Text) begin T += S + ';'; end;
  procedure Take(): Text var R: Text; begin R := T; T := ''; exit(R); end; }
report 69642 \"UR MI Two\" { ProcessingOnly = true; UseRequestPage = false;
  dataset { dataitem(R; \"UR MI Row\") { MaxIteration = 2;
    trigger OnAfterGetRecord() begin L.Add('row ' + Format(R.No)); if R.No = 1 then CurrReport.Skip(); end;
    trigger OnPostDataItem() begin L.Add('post at ' + Format(R.No)); end; } }
  var L: Codeunit \"UR MI Log\"; }
report 69643 \"UR MI Ten\" { ProcessingOnly = true; UseRequestPage = false;
  dataset { dataitem(R; \"UR MI Row\") { MaxIteration = 10;
    trigger OnAfterGetRecord() begin L.Add('row ' + Format(R.No)); end; } }
  var L: Codeunit \"UR MI Log\"; }
codeunit 69644 T { Subtype = Test;
  [Test] procedure P() var Row: Record \"UR MI Row\"; L: Codeunit \"UR MI Log\"; I: Integer; begin
    for I := 1 to 5 do begin Row.No := I; Row.Insert(); end;
    Report.Run(Report::\"UR MI Two\");
    if L.Take() <> 'row 1;row 2;post at 3;' then Error('two');
    Report.Run(Report::\"UR MI Ten\");
    if L.Take() <> 'row 1;row 2;row 3;row 4;row 5;' then Error('ten');
  end; }";
    all_pass(run_with_deps(&[], main));
}

/// Gap cycle G8: OnPrem platform tables that a fresh tenant leaves empty and that take every write
/// (corpus:"LT PT OnPrem Tables"/ConfigurationPackageFile_InsertModifyDelete, corpus:"LT PT OnPrem Tables"/DocumentServiceScenario_InsertModifyDelete, corpus:"LT PT OnPrem Tables"/ReportSettingsOverride_InsertModifyDelete, corpus:"LT PT OnPrem Tables"/TenantProfile_InsertModifyDelete), and Device, whose Insert raises the
/// license error and stores nothing (corpus:"LT PT OnPrem Tables"/Device_InsertModifyDelete).
#[test]
fn empty_writable_onprem_platform_tables() {
    let main = r#"
codeunit 50000 T { Subtype = Test;
  [Test] procedure ConfigurationPackageFile() var R: Record "Configuration Package File"; begin
    if not R.IsEmpty() then Error('rows');
    R.Code := 'LTPT'; R.Name := 'LT PT Package'; if not R.Insert(true) then Error('insert');
    if R.Insert(true) then Error('duplicate');
    R.Name := 'Renamed'; R.Modify(true); R.Get('LTPT'); if R.Name <> 'Renamed' then Error('modify');
    R.Delete(true); if R.Count() <> 0 then Error('delete');
    R.Insert(false); R.DeleteAll(false); if R.Count() <> 0 then Error('delete all'); end;
  [Test] procedure DocumentServiceScenario() var R: Record "Document Service Scenario"; begin
    if R.FindFirst() then Error('rows');
    R."Document Service" := 'LTPT'; R."Use for Application" := true; R.Insert(true);
    R.FindFirst(); if R."Service Integration" <> R."Service Integration"::OneDrive then Error('option'); end;
  [Test] procedure ReportSettingsOverride() var R: Record "Report Settings Override"; begin
    if not R.IsEmpty() then Error('rows');
    R."Object ID" := 99999; R."Company Name" := 'LTPT'; R.Timeout := 30; R.Insert(true);
    R.Timeout := 60; R.Modify(true); R.Get(99999, 'LTPT'); if R.Timeout <> 60 then Error('modify'); end;
  [Test] procedure TenantProfile() var R: Record "Tenant Profile"; begin
    if not R.IsEmpty() then Error('rows');
    R."Profile ID" := 'LTPTPROFILE'; R.Description := 'LT PT Profile'; R.Insert(true);
    R.FindFirst(); if R."Customization Status" <> R."Customization Status"::Updated then Error('status'); end;
  [Test] procedure Device() var R: Record Device; begin
    if not R.IsEmpty() then Error('rows');
    R."MAC Address" := 'LTPT0001'; R.Name := 'LT PT Device';
    asserterror R.Insert(true);
    if GetLastErrorText() <> 'The new devices do not meet the terms of the current license. The current license allows 0 full devices, 0 limited devices, 0 ISV devices, 0 ISV functional devices and 1 devices.' then Error('text %1', GetLastErrorText());
    if R.Count() <> 0 then Error('stored'); end; }"#;
    all_pass(run_over_system(MAIN_ID, None, None, main));
}

/// Gap cycle G8: a Device Insert without triggers is not pinned (corpus:"LT PT OnPrem Tables"/Device_InsertModifyDelete inserts with triggers).
#[test]
fn device_insert_without_triggers_is_refused() {
    let main = r#"
codeunit 50000 T { Subtype = Test;
  [Test] procedure NoTriggers() var R: Record Device; begin
    R."MAC Address" := 'LTPT0001'; if R.Insert(false) then; end; }"#;
    let o = run_over_system(MAIN_ID, None, None, main);
    assert!(matches!(&o[0].1, Outcome::NotRun(m) if m.contains("Device")), "{o:?}");
}

/// Gap cycle G8: a guarded Codeunit.Run does not trap the license error of a Device Insert: it reaches the asserterror
/// around the call (corpus:"LT PT OnPrem Tables"/Device_InsertModifyDelete).
#[test]
fn device_license_error_passes_a_guarded_codeunit_run() {
    let main = r#"
codeunit 50001 Ins { trigger OnRun() var R: Record Device; begin R."MAC Address" := 'LTPT0001'; R.Insert(true); end; }
codeunit 50000 T { Subtype = Test;
  [Test] procedure Guarded() var R: Record Device; begin
    asserterror if Codeunit.Run(Codeunit::Ins) then Error('ran');
    if GetLastErrorText() <> 'The new devices do not meet the terms of the current license. The current license allows 0 full devices, 0 limited devices, 0 ISV devices, 0 ISV functional devices and 1 devices.' then Error('text %1', GetLastErrorText());
    if R.Count() <> 0 then Error('stored'); end; }"#;
    all_pass(run_over_system(MAIN_ID, None, None, main));
}

/// Gap cycle G8: Power BI Blob takes every write and keeps its Blob File (al-language-onprem/metadata/PtOnPremTables.al
/// Y17_PowerBIBlob_InsertModifyDelete, Y17_PowerBIBlob_BlobRoundTrip, corpus master 97c29f86). A fresh tenant holds demo rows
/// nothing pins: a read is refused until the test's own DeleteAll without filters has emptied the table, as Microsoft's Power
/// BI tests do before they insert (Tests-Integration PowerBIEmbeddedReportTests, PowerBISynchronizerTests SetupSystemBlob).
#[test]
fn power_bi_blob_is_answered_once_the_test_emptied_it() {
    let main = r#"
codeunit 50000 T { Subtype = Test;
  [Test] procedure Fresh() var B: Record "Power BI Blob"; begin if B.Count() = 0 then; end;
  [Test] procedure FilteredDeleteAll() var B: Record "Power BI Blob"; begin B.SetRange(Version, 2); B.DeleteAll(); B.Reset(); if B.IsEmpty() then; end;
  [Test] procedure ClearedThenRolledBack() var B: Record "Power BI Blob"; begin asserterror begin B.DeleteAll(); Error('x'); end; if B.IsEmpty() then; end;
  [Test] procedure Cleared() var B: Record "Power BI Blob"; R: Record "Power BI Blob"; OutS: OutStream; InS: InStream; Id: Guid; Line: Text; begin
    B.DeleteAll(); Evaluate(Id, '{77777777-7777-7777-7777-777777777777}');
    B.Init(); B.Id := Id; B.Name := 'LT'; B.Version := 3; B."Blob File".CreateOutStream(OutS); OutS.WriteText('This is not really relevant');
    if not B.Insert() then Error('insert'); if B.Insert() then Error('duplicate');
    if not R.Get(Id) then Error('get'); if not R."Blob File".HasValue() then Error('has value');
    Clear(R); R.SetAutoCalcFields("Blob File"); R.Get(Id); R."Blob File".CreateInStream(InS); InS.ReadText(Line);
    if Line <> 'This is not really relevant' then Error('text %1', Line);
    Clear(R); R.SetRange("GP Enabled", false); if not R.FindFirst() then Error('find'); R.SetRange("GP Enabled", true); if not R.IsEmpty() then Error('empty');
    B.Name := 'Renamed'; B.Modify(); B.Delete(); if B.Count() <> 0 then Error('count'); end; }"#;
    let o = run_over_system(MAIN_ID, None, None, main);
    let get = |n: &str| o.iter().find(|(t, _)| t.ends_with(n)).map(|(_, o)| o.clone()).expect(n);
    assert_eq!(get("Cleared"), Outcome::Pass);
    for t in ["Fresh", "FilteredDeleteAll", "ClearedThenRolledBack"] {
        assert!(
            matches!(get(t), Outcome::NotRun(m) if m.contains("Power BI Blob")),
            "{t}: {:?}",
            get(t)
        );
    }
}

/// Issue 7769: the source FlowFilter probe (corpus:"LT RelFF Where Flowfilter") measures an
/// unset or exact value. The remaining shapes and the unmeasured error code refuse.
#[test]
fn issue_7769_source_flowfilter_refuses_unmeasured_shapes() {
    let fixtures = r#"
table 69500 Target {
    fields { field(1; Id; Integer) { } field(2; Kind; Code[10]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 69501 Source {
    fields {
        field(1; Id; Integer) { }
        field(2; "Kind Filter"; Code[10]) { FieldClass = FlowFilter; }
        field(3; Link; Integer) { TableRelation = Target.Id where(Kind = field("Kind Filter")); }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
"#;
    for (filter, tail, refusal) in [
        (
            "SetRange(\"Kind Filter\", 'K1', 'K3');",
            "",
            "one exact source FlowFilter",
        ),
        (
            "SetFilter(\"Kind Filter\", 'K1|K2');",
            "",
            "one exact source FlowFilter",
        ),
        ("SetFilter(\"Kind Filter\", '<>K2');", "", "one exact source FlowFilter"),
        ("SetFilter(\"Kind Filter\", 'K*');", "", "one exact source FlowFilter"),
        (
            "FilterGroup(2); Rec.SetRange(\"Kind Filter\", 'K1'); Rec.FilterGroup(0);",
            "",
            "default group",
        ),
        (
            "SetRange(\"Kind Filter\", 'K1'); Rec.FilterGroup(2); Rec.SetRange(\"Kind Filter\", 'K1'); Rec.FilterGroup(0);",
            "",
            "default group",
        ),
        ("SetRange(\"Kind Filter\", 'K2');", "", ""),
        ("\"Kind Filter\" := 'K2';", "", ""),
        (
            "SetRange(\"Kind Filter\", 'K2');",
            "if GetLastErrorCode() = '' then Error('Missing code');",
            "GetLastErrorCode",
        ),
    ] {
        let validate = if tail.is_empty() && !refusal.is_empty() {
            "Rec.Validate(Link, 1);"
        } else {
            "asserterror Rec.Validate(Link, 1);"
        };
        let test = format!(
            r#"
{fixtures}
codeunit 69502 T {{ Subtype = Test;
    [Test] procedure P() var Row: Record Target; Rec: Record Source; begin
        Row.Id := 1; Row.Kind := 'K1'; Row.Insert();
        Rec.{filter}
        {validate}
        {tail}
    end;
}}
"#
        );
        let outcomes = run_with_deps(&[], &test);
        if refusal.is_empty() {
            assert_eq!(outcomes[0].1, Outcome::Pass, "{filter}");
        } else {
            assert!(
                matches!(&outcomes[0].1, Outcome::NotRun(why) if why.contains(refusal)),
                "{filter}: {outcomes:?}"
            );
        }
    }
}

/// Issue 7770: only the focus move on an unfiltered OpenNew Document without parts
/// is covered by corpus:"TPBK Tests". The neighboring focus moves must refuse; a value typed into the variable
/// control with no focus move (first control, or after `New`) keeps main's outcome (its Modify finds no row).
#[test]
fn issue_7770_document_variable_validation_refuses_unmeasured_shapes() {
    let key = "field(Id; Rec.Id) { ApplicationArea = All; }";
    let scan = "field(Scan; Input) { ApplicationArea = All; trigger OnValidate() begin Rec.Payload := Input; Rec.Modify(); end; }";
    for (controls, part, open, extra, insert, refusal) in [
        (format!("{scan} {key}"), "", "", "", "", "does not exist"),
        (format!("{key} {scan}"), "", "Doc.New();", "", "", "does not exist"),
        (
            format!("{key} {scan}"),
            "part(Lines; Lines) { ApplicationArea = All; }",
            "",
            "",
            "",
            "OpenNew focus move",
        ),
        (
            format!("{key} {scan}"),
            "",
            "",
            "trigger OnOpenPage() begin Rec.SetRange(Id, 3); end;",
            "",
            "OpenNew focus move",
        ),
        (
            format!("{key} {scan}"),
            "",
            "",
            "",
            "Error('Insert rejected');",
            "an insert error",
        ),
    ] {
        let test = format!(
            r#"
table 69500 Row {{
    fields {{ field(1; Id; Integer) {{ }} field(2; Payload; Text[20]) {{ }} }}
    keys {{ key(PK; Id) {{ Clustered = true; }} }}
    trigger OnInsert() begin {insert} Id := 2; end;
}}
page 69501 Doc {{
    PageType = Document; SourceTable = Row;
    layout {{ area(Content) {{ group(General) {{ {controls} }} {part} }} }}
    {extra}
    var Input: Text[20];
}}
page 69502 Lines {{
    PageType = ListPart; SourceTable = Row;
    layout {{ area(Content) {{ repeater(Lines) {{ field(Id; Rec.Id) {{ ApplicationArea = All; }} }} }} }}
}}
codeunit 69503 T {{ Subtype = Test;
    [Test] procedure P() var Doc: TestPage Doc; begin
        Doc.OpenNew(); {open} Doc.Scan.SetValue('SCANNED');
    end;
}}
"#
        );
        let outcomes = run_with_deps(&[], &test);
        assert!(
            matches!(&outcomes[0].1, Outcome::NotRun(why) | Outcome::Fail(why) if why.contains(refusal)),
            "{outcomes:?}"
        );
    }
}

/// Issue 7771: corpus:"LT SSN Tests" measures a static modal Worksheet
/// with DelayedInsert and just one exact filter in group 2.
#[test]
fn issue_7771_empty_modal_worksheet_refuses_unmeasured_shapes() {
    let exact = "Rec.FilterGroup(2); Rec.SetRange(Name, 'VISIBLE'); Rec.FilterGroup(0);";
    let delayed = "DelayedInsert = true;";
    let static_run = "Page.RunModal(Page::Worksheet);";
    for (property, filter, run) in [
        ("", exact, static_run),
        (
            delayed,
            "Rec.FilterGroup(2); Rec.SetFilter(Name, 'V*'); Rec.FilterGroup(0);",
            static_run,
        ),
        (
            delayed,
            "Rec.FilterGroup(2); Rec.SetRange(Name, 'VISIBLE'); Rec.FilterGroup(0); Rec.SetRange(Id, 2);",
            static_run,
        ),
        (
            "DelayedInsert = true; SourceTableView = where(Name = const('VISIBLE'));",
            "",
            static_run,
        ),
        (delayed, exact, "Window.RunModal();"),
        (delayed, exact, "Page.RunModal(Page::Worksheet, Input);"),
        (delayed, exact, "Input.Get(1); Page.RunModal(Page::Worksheet, Input);"),
        (
            delayed,
            exact,
            "Response := Page.RunModal(Page::Worksheet); if Response = Action::OK then;",
        ),
    ] {
        let test = format!(
            r#"
table 69500 Row {{
    fields {{ field(1; Id; Integer) {{ }} field(2; Name; Text[20]) {{ }} }}
    keys {{ key(PK; Id) {{ Clustered = true; }} }}
}}
page 69501 Worksheet {{
    PageType = Worksheet; SourceTable = Row; InsertAllowed = false; {property}
    layout {{ area(Content) {{ repeater(Rows) {{ field(Id; Rec.Id) {{ ApplicationArea = All; }} }} }} }}
    actions {{ area(Processing) {{ action(Check) {{
        ApplicationArea = All;
        trigger OnAction() var Selected: Record Row; begin
            CurrPage.SetSelectionFilter(Selected);
        end;
    }} }} }}
    trigger OnOpenPage() begin {filter} if Rec.FindFirst() then; end;
}}
codeunit 69502 T {{ Subtype = Test;
    [Test] [HandlerFunctions('HandleWorksheet')]
    procedure P() var Row: Record Row; Input: Record Row; Window: Page Worksheet; Response: Action; begin
        Row.Id := 1; Row.Name := 'HIDDEN'; Row.Insert(); {run}
    end;
    [ModalPageHandler] procedure HandleWorksheet(var Window: TestPage Worksheet) begin
        Window.Check.Invoke();
    end;
}}
"#
        );
        let outcomes = run_with_deps(&[], &test);
        assert!(
            matches!(&outcomes[0].1, Outcome::NotRun(why) if why.contains("on no row")),
            "{property} {filter} {run}: {outcomes:?}"
        );
    }
}

#[test]
fn measured_group_two_enum_flowfilter_constrains_relation() {
    all_pass(run_with_deps(
        &[],
        include_str!("../fixtures/group-two-enum-flowfilter-relation.al"),
    ));
}

#[test]
fn issue_7877_other_group_two_flowfilter_shapes_keep_their_refusals() {
    let source = include_str!("../fixtures/group-two-enum-flowfilter-relation.al");
    let narrow = r#"Source.SetRange("Kind Filter", Source."Kind Filter"::Selected);"#;
    let other_type = source.replace(
        r#"Enum "Group Relation Kind") {"#,
        "Option) { OptionMembers = Other,Selected;",
    );
    let variants = [
        ("Option", other_type),
        (
            "group 3",
            source.replace("Source.FilterGroup(2);", "Source.FilterGroup(3);"),
        ),
        (
            "multiple filters",
            source.replace(
                narrow,
                &format!("{narrow}\n        Source.FilterGroup(0);\n        {narrow}"),
            ),
        ),
        (
            "range",
            source.replace(
                narrow,
                r#"Source.SetRange("Kind Filter", Source."Kind Filter"::Other, Source."Kind Filter"::Selected);"#,
            ),
        ),
        // The pin sets the group 2 filter with SetRange (corpus:"REC Enum Group Tests"/SetGroupTwoFilter); SetFilter is not measured.
        (
            "SetFilter",
            source.replace(
                narrow,
                r#"Source.SetFilter("Kind Filter", '%1', Source."Kind Filter"::Selected);"#,
            ),
        ),
        (
            "assigned buffer",
            source.replace(
                narrow,
                &format!(
                    r#"{narrow}
            Source."Kind Filter" := Source."Kind Filter"::Selected;"#
                ),
            ),
        ),
    ];
    for (label, variant) in variants {
        assert_ne!(source, variant, "{label}");
        let results = run_with_deps(&[], &variant);
        let (_, result) = results
            .iter()
            .find(|(name, _)| name == "GroupTwoFlowFilterConstrainsDirectValidation")
            .unwrap();
        assert!(
            matches!(result, Outcome::NotRun(reason) if reason.contains("source FlowFilter")),
            "{label}: {result:?}"
        );
    }
}

#[test]
fn measured_currpage_save_record_prefers_the_platform_method() {
    all_pass(run_with_deps(
        &[],
        include_str!("../fixtures/curr-page-save-record-collision.al"),
    ));
}

#[test]
fn issue_7887_bare_save_record_still_calls_the_internal_procedure() {
    let source = r#"
page 50992 "Save Collision Control" {
    PageType = Card;
    layout { area(Content) { field(Observed; Called) {} } }
    actions { area(Processing) {
        action(Check) { trigger OnAction() begin SaveRecord(); end; }
    } }
    var Called: Boolean;
    internal procedure SaveRecord() begin Called := true; end;
}
codeunit 50993 T {
    Subtype = Test;
    [Test] procedure BareCall() var P: TestPage "Save Collision Control";
    begin
        P.OpenView();
        P.Check.Invoke();
        if not P.Observed.AsBoolean() then Error('Bare SaveRecord did not invoke the page procedure.');
        P.Close();
    end;
}
"#;
    all_pass(run_with_deps(&[], source));
}

/// The pin calls `CurrPage.SaveRecord()` on a ListPart (corpus:page:"Probe Auto Split Lines"); on a Card the
/// same collision is not measured and refuses.
#[test]
fn currpage_save_record_collision_on_a_card_refuses() {
    let source = r#"
page 50992 "Save Collision Control" {
    PageType = Card;
    layout { area(Content) { field(Observed; Called) {} } }
    actions { area(Processing) {
        action(Check) { trigger OnAction() begin CurrPage.SaveRecord(); end; }
    } }
    var Called: Boolean;
    internal procedure SaveRecord() begin Called := true; end;
}
codeunit 50993 T {
    Subtype = Test;
    [Test] procedure CurrPageCall() var P: TestPage "Save Collision Control";
    begin
        P.OpenView();
        P.Check.Invoke();
        if P.Observed.AsBoolean() then Error('CurrPage.SaveRecord invoked the page procedure.');
        P.Close();
    end;
}
"#;
    let outcomes = run_with_deps(&[], source);
    assert!(
        matches!(outcomes.as_slice(), [(_, Outcome::NotRun(why))] if why.contains("internal SaveRecord")),
        "{outcomes:?}"
    );
}

#[test]
fn extension_save_record_beside_an_internal_base_procedure_runs_the_platform_method() {
    let outcomes = run_with_deps(
        &[],
        r###"
table 50992 "Save Collision Row" {
    fields { field(1; Id; Integer) {} field(2; Marker; Integer) {} }
    keys { key(PK; Id) {} }
}
page 50993 "Save Collision Base" {
    PageType = Card;
    SourceTable = "Save Collision Row";
    layout { area(Content) { field(Marker; Rec.Marker) {} } }
    internal procedure SaveRecord() begin Error('base SaveRecord procedure'); end;
}
pageextension 50994 "Save Collision Extension" extends "Save Collision Base" {
    actions { addlast(Processing) {
        action(CheckExtension) { ApplicationArea = All; trigger OnAction() begin CurrPage.SaveRecord(); end; }
    } }
}
codeunit 50995 T {
    Subtype = Test;
    [Test] procedure ExtensionCall()
    var P: TestPage "Save Collision Base"; R: Record "Save Collision Row";
    begin
        R.Id := 1;
        R.Insert();
        P.OpenEdit();
        P.CheckExtension.Invoke();
        P.Close();
    end;
}
"###,
    );
    // The base procedure raises, so a pass says the platform method ran (corpus-pr3022:"OPM2 Own Method Tests"/BasePageInternal).
    assert!(matches!(outcomes.as_slice(), [(_, Outcome::Pass)]), "{outcomes:?}");
}

/// A test that invokes `action` of the page and passes with the assumption mark. The own procedure raises an error,
/// so a pass also says it did not run. `action` and `own` are the page's, `extension` a whole page extension.
fn platform_method_runs_beside_own(action: &str, own: &str, extension: &str) {
    let source = format!(
        r#"
page 50996 "Own Beside Page" {{
    PageType = Card;
    layout {{ area(Content) {{ }} }}
    actions {{ area(Processing) {{ {action} }} }}
    {own}
}}
{extension}
codeunit 50997 T {{
    Subtype = Test;
    [Test] procedure CurrPageCall() var P: TestPage "Own Beside Page";
    begin
        P.OpenView();
        P.Check.Invoke();
    end;
}}
"#
    );
    let outcomes = al_testkit::outcomes_and_marks_alone_in(&source, "T");
    let [(_, Outcome::Pass, marks)] = outcomes.as_slice() else {
        panic!("{outcomes:?}");
    };
    assert!(marks.contains(&al_builtins::assumptions::Assumption::OwnProcedureBesidePageMethod));
}

/// al-runner issue 12339: an own procedure with another parameter count never took the call, so it carries no mark.
#[test]
fn an_own_procedure_of_another_parameter_count_carries_no_mark() {
    let source = r#"
page 50996 "Own Beside Page" {
    PageType = Card;
    layout { area(Content) { field(Observed; Called) {} } }
    actions { area(Processing) { action(Check) { trigger OnAction() begin CurrPage.SaveRecord(); end; } } }
    var Called: Boolean;
    local procedure SaveRecord(Number: Integer) begin Called := true; end;
}
codeunit 50997 T {
    Subtype = Test;
    [Test] procedure CurrPageCall() var P: TestPage "Own Beside Page";
    begin
        P.OpenView();
        P.Check.Invoke();
        if P.Observed.AsBoolean() then Error('the own procedure ran');
        P.Close();
    end;
}
"#;
    let outcomes = al_testkit::outcomes_and_marks_alone_in(source, "T");
    let [(_, Outcome::Pass, marks)] = outcomes.as_slice() else {
        panic!("{outcomes:?}");
    };
    assert!(!marks.contains(&al_builtins::assumptions::Assumption::OwnProcedureBesidePageMethod));
}

/// al-runner issue 12339, page code.
#[test]
fn currpage_update_in_page_code_beside_an_own_update_runs_the_platform_method() {
    platform_method_runs_beside_own(
        "action(Check) { trigger OnAction() begin CurrPage.Update(); end; }",
        "local procedure Update() begin Error('the own procedure ran'); end;",
        "",
    );
}

/// al-runner issue 12339, page extension code, whose own `Close` page code would run.
#[test]
fn currpage_close_in_extension_code_beside_an_own_close_runs_the_platform_method() {
    platform_method_runs_beside_own(
        "",
        "",
        r#"pageextension 50998 "Own Beside Ext" extends "Own Beside Page" {
    actions { addlast(Processing) { action(Check) { ApplicationArea = All; trigger OnAction() begin CurrPage.Close(); end; } } }
    local procedure Close() begin Error('the own procedure ran'); end;
}"#,
    );
}

/// Runs the one test of a source with a table, a second table and a Card over the first.
fn own_method_outcome(action: &str, own: &str, test: &str) -> (Outcome, Vec<al_builtins::assumptions::Assumption>) {
    let source = format!(
        r#"
table 50995 "Own Src" {{ fields {{ field(1; PK; Integer) {{ }} }} keys {{ key(PK; PK) {{ }} }} }}
table 50994 "Own Other" {{ fields {{ field(1; PK; Integer) {{ }} }} keys {{ key(PK; PK) {{ }} }} }}
page 50996 "Own Beside Page" {{ PageType = Card; SourceTable = "Own Src"; layout {{ area(Content) {{ }} }} }}
pageextension 50998 "Own Beside Ext" extends "Own Beside Page" {{
    actions {{ addlast(Processing) {{ action(Check) {{ ApplicationArea = All; {action} }} }} }}
    {own}
}}
codeunit 50997 T {{
    Subtype = Test;
    [Test] procedure CurrPageCall() var P: TestPage "Own Beside Page"; Src: Record "Own Src";
    begin
        P.OpenView();
        {test}
    end;
}}
"#
    );
    let mut outcomes = al_testkit::outcomes_and_marks_alone_in(&source, "T");
    let (_, outcome, marks) = outcomes.remove(0);
    (outcome, marks)
}

/// al-runner issue 12339: the table mismatch error does not depend on an own `SetSelectionFilter` (corpus PR 3022, cell
/// Mis_MSN_Empty:600).
#[test]
fn selection_into_another_table_without_an_own_declaration_raises() {
    let (outcome, marks) = own_method_outcome(
        "trigger OnAction() var R: Record \"Own Other\"; begin CurrPage.SetSelectionFilter(R); end;",
        "",
        "asserterror P.Check.Invoke(); if GetLastErrorText() <> 'The table IDs do not match.' then Error(GetLastErrorText()); if GetLastErrorCode() <> 'TestWrapped:TableIdMismatch' then Error(GetLastErrorCode());",
    );
    assert!(matches!(outcome, Outcome::Pass), "{outcome:?}");
    assert_eq!(marks.len(), 1, "{marks:?}");
}

/// al-runner issue 12339: a call the own procedure cannot take reached the platform method before, mark-free.
#[test]
fn selection_beside_an_own_parameterless_procedure_carries_no_mark() {
    let (outcome, marks) = own_method_outcome(
        "trigger OnAction() var R: Record \"Own Src\"; begin CurrPage.SetSelectionFilter(R); end;",
        "local procedure SetSelectionFilter() begin Error('the own procedure ran'); end;",
        "P.Check.Invoke();",
    );
    assert!(matches!(outcome, Outcome::Pass), "{outcome:?}");
    assert!(marks.is_empty(), "{marks:?}");
}

/// al-runner issue 12339: a `local` own procedure of the page takes no part in another object's call, which stays
/// mark-free.
#[test]
fn selection_beside_a_local_own_procedure_of_another_object_carries_no_mark() {
    let source = r#"
table 50995 "Own Src" { fields { field(1; PK; Integer) { } } keys { key(PK; PK) { } } }
page 50996 "Own Beside Page" {
    PageType = List;
    SourceTable = "Own Src";
    layout { area(Content) { field(PK; Rec.PK) { } } }
    local procedure SetSelectionFilter(var R: Record "Own Src") begin Error('the own procedure ran'); end;
}
codeunit 50997 T {
    Subtype = Test;
    [Test] procedure PageVariableCall() var Src: Record "Own Src"; P: Page "Own Beside Page";
    begin
        Src.PK := 1;
        Src.Insert();
        Commit();
        P.SetSelectionFilter(Src);
    end;
}
"#;
    let outcomes = al_testkit::outcomes_and_marks_alone_in(source, "T");
    let [(_, outcome, marks)] = outcomes.as_slice() else {
        panic!("{outcomes:?}");
    };
    assert!(
        !marks.contains(&al_builtins::assumptions::Assumption::OwnProcedureBesidePageMethod),
        "{outcome:?} {marks:?}"
    );
}

/// al-runner issue 12339: `Activate` in OnOpenPage raises nothing, with and without Refresh and beside row triggers
/// (corpus PR 3022, cells OoOpenP, OoOpenT, OlOpenT).
#[test]
fn activate_in_on_open_page_raises_nothing() {
    for (page_type, call) in [
        ("Card", "CurrPage.Activate();"),
        ("Card", "CurrPage.Activate(true);"),
        ("List", "CurrPage.Activate(true);"),
    ] {
        let source = format!(
            r#"
table 50995 "Own Src" {{ fields {{ field(1; PK; Integer) {{ }} }} keys {{ key(PK; PK) {{ }} }} }}
page 50996 "Own Beside Page" {{
    PageType = {page_type};
    SourceTable = "Own Src";
    layout {{ area(Content) {{ repeater(R) {{ field(PK; Rec.PK) {{ }} }} }} }}
    trigger OnOpenPage() begin {call} end;
    trigger OnAfterGetRecord() begin end;
}}
codeunit 50997 T {{
    Subtype = Test;
    [Test] procedure Open() var P: TestPage "Own Beside Page";
    begin
        P.OpenView();
        P.Close();
    end;
}}
"#
        );
        let outcomes = al_testkit::outcomes_and_marks_alone_in(&source, "T");
        let [(_, Outcome::Pass, marks)] = outcomes.as_slice() else {
            panic!("{page_type} {call}: {outcomes:?}");
        };
        assert!(marks.contains(&al_builtins::assumptions::Assumption::OwnProcedureBesidePageMethod));
    }
}

/// al-runner issue 12339: the copy-filters error of `SetTableView` has code `DB:Ok` where it is caught, and
/// `TestWrapped:CSide` when it leaves the action (corpus PR 3022, cells OpV, I2).
#[test]
fn set_table_view_of_another_table_has_the_code_of_where_it_is_caught() {
    for (action, test) in [
        (
            "trigger OnAction() var R: Record \"Own Other\"; begin asserterror CurrPage.SetTableView(R); if GetLastErrorCode() <> 'DB:Ok' then Error(GetLastErrorCode()); end;",
            "P.Check.Invoke();",
        ),
        (
            "trigger OnAction() var R: Record \"Own Other\"; begin CurrPage.SetTableView(R); end;",
            "asserterror P.Check.Invoke(); if GetLastErrorCode() <> 'TestWrapped:CSide' then Error(GetLastErrorCode());",
        ),
    ] {
        let test = format!("P.Close(); Src.PK := 1; Src.Insert(); P.OpenView(); {test}");
        let (outcome, marks) = own_method_outcome(action, "", &test);
        assert!(matches!(outcome, Outcome::Pass), "{action}: {outcome:?}");
        assert_eq!(marks.len(), 1, "{marks:?}");
    }
}

/// al-runner issue 12339: `SetTableView` with another table in an action on a new row is not served (BC raises there, issue
/// 12566), so the call keeps the view it is handed and marks nothing.
#[test]
fn set_table_view_of_another_table_on_a_new_row_carries_no_mark() {
    let (outcome, marks) = own_method_outcome(
        "trigger OnAction() var R: Record \"Own Other\"; begin CurrPage.SetTableView(R); end;",
        "",
        "P.Close(); P.OpenNew(); P.Check.Invoke();",
    );
    assert!(matches!(outcome, Outcome::Pass), "{outcome:?}");
    assert!(marks.is_empty(), "{marks:?}");
}

/// al-runner issue 12339: the raise in an action is served on a Card still in the mode it opened in (corpus PR 3022), so a
/// Card switched to View mode keeps the view it is handed and marks nothing of its own (BC raises there too, issue 12566).
/// A switch on a stored row reads that row again and carries `testpage-row-reread` (corpus PR 3043 "RR Reread Tests").
#[test]
fn set_table_view_of_another_table_after_a_mode_switch_carries_no_mark() {
    use al_builtins::assumptions::Assumption::TestPageRowReread;
    for (open, switch_marks) in [
        ("P.OpenEdit(); P.View().Invoke();", &[TestPageRowReread][..]),
        (
            "P.OpenView(); P.Edit().Invoke(); P.View().Invoke();",
            &[TestPageRowReread],
        ),
        ("P.OpenNew(); P.View().Invoke();", &[]),
    ] {
        let (outcome, marks) = own_method_outcome(
            "trigger OnAction() var R: Record \"Own Other\"; begin CurrPage.SetTableView(R); end;",
            "",
            &format!("P.Close(); Src.PK := 1; Src.Insert(); {open} P.Check.Invoke();"),
        );
        assert!(matches!(outcome, Outcome::Pass), "{open}: {outcome:?}");
        assert_eq!(marks, switch_marks, "{open}");
    }
}

/// al-runner issue 12339: `SetSelectionFilter` into another table raises the mismatch after a page on MarkedOnly closed with
/// LookupOK (corpus PR 3022, cell MkO); `Activate(true)` in the row trigger of a hosted part has no cell; and the code of the
/// mismatch is not measured where it leaves a RunObject codeunit.
#[test]
fn page_method_routes_beside_the_measured_ones() {
    let source = r#"
table 50995 "Own Src" { fields { field(1; PK; Integer) { } } keys { key(PK; PK) { } } }
table 50994 "Own Other" { fields { field(1; PK; Integer) { } } keys { key(PK; PK) { } } }
page 50996 "Own List" {
    PageType = List;
    SourceTable = "Own Src";
    layout { area(Content) { repeater(R) { field(PK; Rec.PK) { } } } }
}
page 50993 "Own Lines" {
    PageType = ListPart;
    SourceTable = "Own Src";
    layout { area(Content) { repeater(R) { field(PK; Rec.PK) { } } } }
    trigger OnAfterGetRecord() begin CurrPage.Activate(true); end;
}
page 50992 "Own Host" {
    PageType = Card;
    layout { area(Content) { part(Lines; "Own Lines") { ApplicationArea = All; } } }
}
page 50991 "Own Card" {
    PageType = Card;
    actions { area(Processing) { action(Go) { ApplicationArea = All; RunObject = codeunit "Own Selection"; } } }
}
codeunit 50998 "Own Selection" {
    trigger OnRun() var Other: Record "Own Other"; L: Page "Own List"; begin L.SetSelectionFilter(Other); end;
}
codeunit 50997 T {
    Subtype = Test;
    local procedure Seed() var Src: Record "Own Src"; begin Src.PK := 1; Src.Insert(); Commit(); end;
    [Test] [HandlerFunctions('Choose')]
    procedure ClosedMarkedOnly() var Src: Record "Own Src"; Other: Record "Own Other"; L: Page "Own List";
    begin
        Seed();
        Src.Get(1);
        Src.Mark(true);
        Src.MarkedOnly(true);
        L.SetTableView(Src);
        L.LookupMode(true);
        if L.RunModal() = Action::LookupOK then;
        asserterror L.SetSelectionFilter(Other);
        if GetLastErrorText() + GetLastErrorCode() <> 'The table IDs do not match.TableIdMismatch' then Error(GetLastErrorText());
    end;
    [Test] procedure RowTriggerOfAPart() var H: TestPage "Own Host"; begin Seed(); H.OpenView(); H.Lines.First(); end;
    [Test] procedure RunObjectCode() var C: TestPage "Own Card";
    begin
        C.OpenView();
        asserterror C.Go.Invoke();
        if GetLastErrorCode() = 'TableIdMismatch' then;
    end;
    [ModalPageHandler] procedure Choose(var L: TestPage "Own List") begin L.OK().Invoke(); end;
}
"#;
    let outcomes = al_testkit::outcomes_and_marks_alone_in(source, "T");
    let outcome = |name: &str| {
        let found = outcomes.iter().find(|(n, ..)| n.ends_with(name));
        &found.unwrap_or_else(|| panic!("{name}: {outcomes:?}")).1
    };
    assert!(matches!(outcome("ClosedMarkedOnly"), Outcome::Pass), "{outcomes:?}");
    for refused in ["RowTriggerOfAPart", "RunObjectCode"] {
        assert!(matches!(outcome(refused), Outcome::NotRun(_)), "{outcomes:?}");
    }
}

/// al-runner issue 12339: extension code runs the platform `SetRecord`, also beside an own one for another table that the
/// call would fit (corpus PR 3022, cell E2_Set:222).
#[test]
fn extension_set_record_of_another_table_runs_the_platform_method() {
    let (outcome, marks) = own_method_outcome(
        "trigger OnAction() var R: Record \"Own Other\"; begin CurrPage.SetRecord(R); end;",
        "local procedure SetRecord(var R: Record \"Own Other\") begin Error('the own procedure ran'); end;",
        "P.Check.Invoke();",
    );
    assert!(matches!(outcome, Outcome::Pass), "{outcome:?}");
    assert_eq!(marks.len(), 1, "{marks:?}");
}

/// al-runner issue 12339: extension code runs the platform `Activate()` beside its own public one, and on a Card the test
/// opened that is an unhandled page (corpus PR 3022, cell Access_XPu:500).
#[test]
fn extension_public_activate_runs_the_platform_method() {
    let (outcome, marks) = own_method_outcome(
        "trigger OnAction() begin CurrPage.Activate(); end;",
        "procedure Activate() begin Error('the own procedure ran'); end;",
        "asserterror P.Check.Invoke(); if not GetLastErrorText().StartsWith('Unhandled UI: Page ') then Error(GetLastErrorText()); if GetLastErrorCode() <> 'TestWrapped:MissingUIHandler' then Error(GetLastErrorCode());",
    );
    assert!(matches!(outcome, Outcome::Pass), "{outcome:?}");
    assert_eq!(marks.len(), 1, "{marks:?}");
}

#[test]
fn measured_card_new_skips_empty_part_current_record() {
    all_pass(run_with_deps(&[], include_str!("../fixtures/card-new-empty-part.al")));
}

#[test]
fn trapped_card_new_skips_current_record_callbacks_of_multiple_empty_parts() {
    all_pass(run_with_deps(
        &[],
        include_str!("../fixtures/trapped-card-multiple-empty-parts.al"),
    ));
}

/// The pin opens the Card host with the test's own OpenEdit (corpus:"PAG CardNewEmptyPartR Tests"/HostNewWithEmptyPartTrace); a host that AL code ran and
/// the test trapped is not measured and refuses.
#[test]
fn card_new_empty_part_on_a_trapped_host_refuses() {
    let src = include_str!("../fixtures/card-new-empty-part.al").replace(
        "        Document.OpenEdit();",
        "        Document.Trap();\n        Page.Run(Page::\"Document Repro With Part\", Row);",
    );
    let outcomes = run_with_deps(&[], &src);
    assert!(
        matches!(outcomes.as_slice(), [(_, Outcome::NotRun(why))] if why.contains("host runs New()")),
        "{outcomes:?}"
    );
}

#[test]
fn measured_report_extension_items_link_to_named_immediate_parents() {
    all_pass(run_with_deps(
        &[],
        include_str!("../fixtures/report-added-item-parent-link.al"),
    ));
}

// Issue #7904: the corpus fixture uses a named immediate parent with a DataItemLink.
#[test]
fn report_extension_refuses_unmeasured_parent_references() {
    let fixture = include_str!("../fixtures/report-added-item-parent-link.al");
    for (shape, source, refusal) in [
        (
            "sibling",
            fixture.replace("DataItemLinkReference = Header;", "DataItemLinkReference = Line;"),
            "DataItemLinkReference",
        ),
        (
            "top-level",
            fixture.replace("addbefore(Line)", "addbefore(Header)"),
            "is a top-level data item",
        ),
        (
            "no link",
            fixture.replacen("DataItemLink = ParentId = field(Id);", "", 1),
            "DataItemLinkReference",
        ),
    ] {
        let outcomes = run_with_deps(&[], &source);
        assert_eq!(outcomes.len(), 1, "{shape}: {outcomes:?}");
        assert!(
            matches!(&outcomes[0].1, Outcome::NotRun(why) if why.contains(refusal)),
            "{shape}: {outcomes:?}"
        );
    }
}

#[test]
fn measured_trapped_card_sets_non_key_field_with_blank_part_rows() {
    all_pass(run_with_deps(
        &[],
        include_str!("../fixtures/trapped-card-draft-blank-part-rows.al"),
    ));
}

/// The pin runs the Card with a static `Page.Run(Id, Header)` (corpus:"PAG TrappedCardBlankP Tests"/SetValueOnNewCardWithBlankLinkedRows); a Page.Run without a record
/// is not measured and keeps the refusal.
#[test]
fn trapped_card_run_without_a_record_keeps_the_refusal() {
    let source = include_str!("../fixtures/trapped-card-draft-blank-part-rows.al");
    let changed = source.replace(
        "        Page.Run(Page::\"Draft Probe Card\", Header);",
        "        Page.Run(Page::\"Draft Probe Card\");",
    );
    assert_ne!(source, changed);
    let results = run_with_deps(&[], &changed);
    let (_, outcome) = results
        .iter()
        .find(|(name, _)| name == "SetValueOnNewCardWithBlankLinkedRows")
        .unwrap();
    assert!(
        matches!(outcome, Outcome::NotRun(reason) if reason.contains("whose part shows rows of the blank key")),
        "{outcome:?}"
    );
}

#[test]
fn issue_7879_neighbor_keeps_the_previous_result() {
    let source = include_str!("../fixtures/trapped-card-draft-blank-part-rows.al");
    let changed = format!(
        r#"{source}
pageextension 50979 "Draft Card Extension" extends "Draft Probe Card" {{ trigger OnAfterGetCurrRecord() begin end; }}"#
    );
    assert_ne!(source, changed);
    let results = run_with_deps(&[], &changed);
    let (_, outcome) = results
        .iter()
        .find(|(name, _)| name == "SetValueOnNewCardWithBlankLinkedRows")
        .unwrap();
    assert!(
        matches!(outcome, Outcome::NotRun(reason) if reason.contains("whose part shows rows of the blank key")),
        "{outcome:?}"
    );
}

/// Issue 7879: without the table's OnInsert the new Card is stored under the blank key, so its part keeps showing the
/// blank-key rows. That state is not measured: the SetValue keeps main's refusal text.
#[test]
fn issue_7879_card_stored_under_the_blank_key_keeps_the_refusal() {
    let source = include_str!("../fixtures/trapped-card-draft-blank-part-rows.al");
    let on_insert =
        "    trigger OnInsert()\n    begin\n        if Code = '' then\n            Code := 'NEW';\n    end;\n";
    assert!(source.contains(on_insert));
    let results = run_with_deps(&[], &source.replace(on_insert, ""));
    let (_, outcome) = results
        .iter()
        .find(|(name, _)| name == "SetValueOnNewCardWithBlankLinkedRows")
        .unwrap();
    assert!(
        matches!(outcome, Outcome::NotRun(reason)
            if reason.contains("TestField.SetValue on a new, unsaved host whose part shows rows of the blank key (not pinned)")),
        "{outcome:?}"
    );
}

/// Issue 7879: after the measured SetValue only a host field read and Close are measured. Another call on the Card
/// (Next, a second SetValue) keeps the refusal.
#[test]
fn issue_7879_other_calls_after_the_set_value_keep_the_refusal() {
    let source = include_str!("../fixtures/trapped-card-draft-blank-part-rows.al");
    let close = "        Card.Close();\n";
    assert!(source.contains(close));
    for (shape, call, refusal) in [
        (
            "Next",
            "        Card.Next();\n",
            "TestPage.Next on a new, unsaved host whose part shows rows of the blank key",
        ),
        (
            "second SetValue",
            "        Card.Category.SetValue('OTHER');\n",
            "TestField.SetValue on a new, unsaved host whose part shows rows of the blank key",
        ),
    ] {
        let results = run_with_deps(&[], &source.replace(close, &format!("{call}{close}")));
        let (_, outcome) = results
            .iter()
            .find(|(name, _)| name == "SetValueOnNewCardWithBlankLinkedRows")
            .unwrap();
        assert!(
            matches!(outcome, Outcome::NotRun(reason) if reason.contains(refusal)),
            "{shape}: {outcome:?}"
        );
    }
}

#[test]
fn measured_worksheet_draft_close_does_not_read_empty_part() {
    all_pass(run_with_deps(
        &[],
        include_str!("../fixtures/worksheet-draft-close-empty-part.al"),
    ));
}

#[test]
fn issue_7880_neighbor_keeps_the_previous_result() {
    let source = include_str!("../fixtures/worksheet-draft-close-empty-part.al");
    let changed = source.replace("area(FactBoxes)", "area(Content)");
    assert_ne!(source, changed);
    let results = run_with_deps(&[], &changed);
    let (_, outcome) = results
        .iter()
        .find(|(name, _)| name == "CloseStoresWorksheetRowWithoutReadingEmptyPart")
        .unwrap();
    assert!(
        matches!(outcome, Outcome::NotRun(reason) if reason.contains("closing a new host row")),
        "{outcome:?}"
    );
}

#[test]
fn measured_next_only_card_refreshes_after_assist_edit_stored_the_row() {
    let results = run_with_deps(&[], include_str!("../fixtures/next-only-card-assist-edit-refresh.al"));
    assert_eq!(results.len(), 2, "{results:?}");
    for (name, result) in results {
        match name.as_str() {
            "AssistEditRefreshesAfterSyncStoredTheEditedRow" => assert_eq!(result, Outcome::Pass),
            "AssistEditUpdateFalseKeepsTheUnsavedEdit" => assert!(
                matches!(result, Outcome::NotRun(ref why) if why.contains("re-anchoring not pinned")),
                "{result:?}"
            ),
            _ => panic!("unexpected test: {name}"),
        }
    }
}

#[test]
fn measured_document_action_calculated_field_does_not_save_stale_row() {
    all_pass(run_with_deps(
        &[],
        include_str!("../fixtures/rework-flowfield-action.al"),
    ));
}

#[test]
fn dirty_document_action_keeps_main_stale_row_refusal() {
    let source = include_str!("../fixtures/rework-flowfield-action.al");
    let edit = source.replace("Document.OpenView();", "Document.OpenEdit();").replace(
        "        Document.CalculateAndWrite.Invoke();",
        "        Document.Description.SetValue('Client edit');\n        Document.CalculateAndWrite.Invoke();",
    );
    assert_ne!(source, edit);
    let outcomes = run_with_deps(&[], &edit);
    assert!(
        matches!(outcomes.as_slice(), [(_, Outcome::NotRun(reason))] if reason.contains("a page saves a row that code changed after the page read it")),
        "{outcomes:?}"
    );
}

#[test]
fn measured_assist_edit_uses_the_linked_card_part_primary_key() {
    all_pass(run_with_deps(
        &[],
        include_str!("../fixtures/linked-card-part-assist.al"),
    ));
}

/// The pin opens the Document host with the test's own OpenEdit (TestCardPartAssistEditKey.al:52); a trapped host keeps the
/// previous result.
#[test]
fn linked_card_part_assist_edit_on_a_trapped_host_keeps_the_previous_result() {
    let source = include_str!("../fixtures/linked-card-part-assist.al");
    let changed = source.replacen(
        "        Host.OpenEdit();\n        Host.GoToRecord(Header);\n",
        "        Host.Trap();\n        Page.Run(Page::\"Linked Part Host\", Header);\n",
        1,
    );
    assert_ne!(source, changed);
    let results = run_with_deps(&[], &changed);
    let (_, outcome) = results
        .iter()
        .find(|(name, _)| name == "AssistEditUsesTheLinkedPrimaryKey")
        .unwrap();
    assert_eq!(
        outcome,
        &Outcome::Fail(
            "Before Assist must be equal to 'DETAIL-A'  in Linked Part Detail Row: Code=DETAIL-A. Current value is ''."
                .into()
        )
    );
}

#[test]
fn issue_7883_neighbor_keeps_the_previous_result() {
    let source = include_str!("../fixtures/linked-card-part-assist.al");
    let changed = source.replacen(
        "    InsertAllowed = false;",
        "    InsertAllowed = false;\n    trigger OnAfterGetCurrRecord() begin end;",
        1,
    );
    assert_ne!(source, changed);
    let results = run_with_deps(&[], &changed);
    let (_, outcome) = results
        .iter()
        .find(|(name, _)| name == "AssistEditUsesTheLinkedPrimaryKey")
        .unwrap();
    assert_eq!(
        outcome,
        &Outcome::Fail(
            "Before Assist must be equal to 'DETAIL-A'  in Linked Part Detail Row: Code=DETAIL-A. Current value is ''."
                .into()
        )
    );
}

#[test]
fn measured_cardpart_drilldown_rereads_the_header_before_set_value() {
    all_pass(run_with_deps(
        &[],
        include_str!("../fixtures/card-part-drilldown-refresh.al"),
    ));
}

#[test]
fn default_update_propagation_keeps_main_scan_result() {
    let source = include_str!("../fixtures/card-part-drilldown-refresh.al");
    let default_propagation = source.replace("                UpdatePropagation = Both;\n", "");
    assert_ne!(source, default_propagation);
    let outcomes = run_with_deps(&[], &default_propagation);
    assert!(
        matches!(outcomes.as_slice(), [(_, Outcome::Fail(reason))] if reason == "Before the next scan the page showed FIRST. The scan used package FIRST."),
        "{outcomes:?}"
    );
}

/// The pin opens the Document host with the test's own OpenEdit (corpus:"PAG CardPartDrilldown Tests"/DrilldownRefreshesTheHeaderBeforeTheNextScan); a trapped host is not
/// measured and keeps main's scan result (no deferred reread).
#[test]
fn trapped_document_host_keeps_main_scan_result() {
    let source = include_str!("../fixtures/card-part-drilldown-refresh.al");
    let trapped = source.replace(
        "        Document.OpenEdit();\n        Document.GoToRecord(Row);\n",
        "        Document.Trap();\n        Page.Run(Page::\"Probe Packing Document\", Row);\n",
    );
    assert_ne!(source, trapped);
    let outcomes = run_with_deps(&[], &trapped);
    assert!(
        matches!(outcomes.as_slice(), [(_, Outcome::Fail(reason))] if reason == "Before the next scan the page showed FIRST. The scan used package FIRST."),
        "{outcomes:?}"
    );
}

#[test]
fn measured_literal_field_caption_reuses_the_resolution_on_repeated_reads() {
    all_pass(run_with_deps(&[], include_str!("../fixtures/literal-field-caption.al")));
}

#[test]
fn issue_7884_caption_after_language_or_binding_change_stays_refused() {
    let source = include_str!("../fixtures/literal-field-caption.al");
    let needle = "        SecondCaption := Pg.Payload.Caption();";
    for operation in [
        "GlobalLanguage(1031);",
        "UnbindSubscription(Subscriber); BindSubscription(Subscriber);",
    ] {
        let changed = source.replace(needle, &format!("        {operation}\n{needle}"));
        assert_ne!(source, changed);
        let results = run_with_deps(&[], &changed);
        assert!(
            matches!(results.as_slice(), [(_, Outcome::NotRun(reason))]
            if reason.contains("a second Caption()")),
            "{results:?}"
        );
    }
}

/// The pin writes a page-variable control without OnValidate between the reads
/// (TestLiteralFieldCaptionResolution1Fixture*.al: `field(EditValue; EditValue)`); a write that runs an OnValidate is not
/// measured and keeps the refusal.
#[test]
fn literal_field_caption_after_a_validated_write_stays_refused() {
    let source = include_str!("../fixtures/literal-field-caption.al");
    let changed = source.replace(
        "field(EditValue; EditValue) { ApplicationArea = All; }",
        "field(EditValue; EditValue) { ApplicationArea = All; trigger OnValidate() begin end; }",
    );
    assert_ne!(source, changed);
    let results = run_with_deps(&[], &changed);
    assert!(
        matches!(results.as_slice(), [(_, Outcome::NotRun(reason))] if reason.contains("a second Caption()")),
        "{results:?}"
    );
}

#[test]
fn measured_recordref_get_table_updates_the_shared_event_buffer() {
    all_pass(run_with_deps(
        &[],
        include_str!("../fixtures/recordref-gettable-shared.al"),
    ));
}

/// The pin hands GetTable an unfiltered Record in its primary key, on the copy of a pair of handles that share an unfiltered
/// buffer in its primary key (corpus:"REC RecordRefGetTable Tests"/GetTableUpdatesAnAssignedAliasOfTheSameTable). A filtered or keyed source, a filtered original and a
/// third handle are not measured: GetTable refuses.
#[test]
fn recordref_get_table_on_an_alias_outside_the_pin_is_refused() {
    let source = include_str!("../fixtures/recordref-gettable-shared.al");
    let get_table = "        Row.Category := 7;\n        Alias.GetTable(Row);";
    let vars = "        Alias: RecordRef;\n        Observed: Variant;\n";
    assert!(source.contains(get_table) && source.contains(vars));
    let shapes = [
        (
            "filtered source",
            source.replace(get_table, "        Row.Category := 7;\n        Row.SetRange(Id, 1);\n        Alias.GetTable(Row);"),
        ),
        (
            "source with another key",
            source.replace(get_table, "        Row.Category := 7;\n        Row.SetCurrentKey(Category);\n        Alias.GetTable(Row);"),
        ),
        (
            "filtered original",
            source.replace(
                "        Original.GetTable(Row);\n        Alias := Original;",
                "        Original.GetTable(Row);\n        Original.Field(1).SetRange(1, 3);\n        Alias := Original;",
            ),
        ),
        (
            "three handles",
            source
                .replace(
                    "        Alias := Original;\n        Row.Category := 7;\n        Alias.GetTable(Row);",
                    "        Alias := Original;\n        Third := Alias;\n        Row.Category := 7;\n        Third.GetTable(Row);",
                )
                .replace(vars, &format!("{vars}        Third: RecordRef;\n")),
        ),
    ];
    for (shape, changed) in shapes {
        assert_ne!(source, changed, "{shape}");
        let outcome = outcome_named(
            &run_with_deps(&[], &changed),
            "GetTableUpdatesAnAssignedAliasOfTheSameTable",
        );
        assert!(
            matches!(&outcome, Outcome::NotRun(reason) if reason.contains("GetTable on a RecordRef that shares")),
            "{shape}: {outcome:?}"
        );
    }
}

#[test]
fn issue_7885_temporary_source_leaves_the_original_recordref_on_its_row() {
    let source = r#"
table 50952 "RecordRef Control" {
    fields { field(1; Id; Integer) {} field(2; Amount; Integer) {} }
    keys { key(PK; Id) {} }
}
codeunit 50954 T {
    Subtype = Test;
    [Test] procedure TemporarySource()
    var R: Record "RecordRef Control"; Temp: Record "RecordRef Control" temporary;
        Original: RecordRef; Alias: RecordRef; V: Variant;
    begin
        R.Id := 1;
        Original.GetTable(R);
        Alias := Original;
        Temp.Id := 1;
        Temp.Amount := 7;
        Alias.GetTable(Temp);
        V := Original.Field(2).Value;
        if Format(V) <> '0' then Error('The temporary source rebound the original record.');
    end;
}
"#;
    all_pass(run_with_deps(&[], source));
}

/// The outcome of test `name` in `results`.
fn outcome_named(results: &[(String, Outcome)], name: &str) -> Outcome {
    results
        .iter()
        .find(|(n, _)| n == name)
        .map(|(_, o)| o.clone())
        .unwrap_or_else(|| panic!("no test {name}: {results:?}"))
}

/// Issue 7880: a Worksheet that shows a primary key field can get the key typed, which is not measured: closing it
/// keeps main's refusal.
#[test]
fn issue_7880_worksheet_with_a_key_field_control_keeps_the_refusal() {
    let source = include_str!("../fixtures/worksheet-draft-close-empty-part.al");
    let item = "                field(Item; Rec.Item) { }\n";
    assert!(source.contains(item));
    let changed = source.replace(item, &format!("                field(Batch; Rec.Batch) {{ }}\n{item}"));
    let outcome = outcome_named(
        &run_with_deps(&[], &changed),
        "CloseStoresWorksheetRowWithoutReadingEmptyPart",
    );
    assert!(
        matches!(&outcome, Outcome::NotRun(reason) if reason.contains("closing a new host row")),
        "{outcome:?}"
    );
}

/// Issue 7881: a Card that also declares OnAfterGetRecord was not measured; the AssistEdit keeps main's result.
#[test]
fn issue_7881_card_with_on_after_get_record_keeps_main_result() {
    let source = include_str!("../fixtures/next-only-card-assist-edit-refresh.al");
    let current = "    trigger OnAfterGetCurrRecord()\n";
    assert_eq!(source.matches(current).count(), 1);
    let changed = source.replace(
        current,
        &format!("    trigger OnAfterGetRecord()\n    begin\n    end;\n\n{current}"),
    );
    let outcome = outcome_named(
        &run_with_deps(&[], &changed),
        "AssistEditRefreshesAfterSyncStoredTheEditedRow",
    );
    assert!(
        matches!(&outcome, Outcome::NotRun(reason) if reason.contains("re-anchoring not pinned")),
        "{outcome:?}"
    );
}

/// Issue 7882: a Document switched to view mode by the built-in View action, and a Document with a part, were not
/// measured: the action keeps main's result.
#[test]
fn issue_7882_view_action_and_document_with_part_keep_main_result() {
    let source = include_str!("../fixtures/rework-flowfield-action.al");
    let goto = "        Document.GoToRecord(Header);\n";
    let view_action = source
        .replace("Document.OpenView();", "Document.OpenEdit();")
        .replace(goto, &format!("{goto}        Document.View().Invoke();\n"));
    let description = "                field(Description; Rec.Description) { }\n            }\n";
    assert!(source.contains(description));
    let with_part = source.replace(
        description,
        &format!("{description}            part(Links; \"Action Link Part\") {{ SubPageLink = Id = field(Id); }}\n"),
    ) + r#"
page 50925 "Action Link Part"
{
    PageType = ListPart;
    SourceTable = "Action Link Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field(Code; Rec.Code) { } } } }
}
"#;
    let run = |changed: &str| outcome_named(&run_with_deps(&[], changed), "CalculatedFieldDoesNotSaveStaleDocument");
    assert_eq!(
        run(&view_action),
        Outcome::NotRun(
            "Modify(true) of a stale committed-read Action Header Row buffer from a Find (not pinned)".into()
        ),
    );
    // A list part is measured (corpus-pr2303:"PAG DocumentFlowField Tests"/Document_Action_NoCardParts_KeepsCommittedWrite).
    assert_eq!(run(&with_part), Outcome::Pass);
}

/// Issue 7886: a second drilldown, or a read of a part field, between the drilldown and the host's SetValue was not
/// measured: the SetValue keeps main's result (no reread of the header).
#[test]
fn issue_7886_part_calls_after_the_drilldown_keep_main_result() {
    let source = include_str!("../fixtures/card-part-drilldown-refresh.al");
    let drilldown = "        Document.PackageActions.NewPackage.DrillDown();\n";
    assert_eq!(source.matches(drilldown).count(), 1);
    for (shape, call) in [
        ("second drilldown", drilldown),
        (
            "part field read",
            "        if Document.PackageActions.NewPackage.Value() = '' then;\n",
        ),
    ] {
        let outcomes = run_with_deps(&[], &source.replace(drilldown, &format!("{drilldown}{call}")));
        assert!(
            matches!(outcomes.as_slice(), [(_, Outcome::Fail(reason))]
                if reason == "Before the next scan the page showed FIRST. The scan used package FIRST."),
            "{shape}: {outcomes:?}"
        );
    }
}

/// Issue 7884: only two reads in a row and a read after a SetValue on another control were measured. A SetValue on the
/// caption's own control, a value read of another control, or Next() between the reads keeps main's refusal.
#[test]
fn issue_7884_other_calls_between_the_reads_keep_the_refusal() {
    let source = include_str!("../fixtures/literal-field-caption.al");
    let needle = "        SecondCaption := Pg.Payload.Caption();";
    assert!(source.contains(needle));
    for call in [
        "Pg.Payload.SetValue('X');",
        "if Pg.EditValue.Value() = '' then;",
        "Pg.Next();",
    ] {
        let outcomes = run_with_deps(&[], &source.replace(needle, &format!("        {call}\n{needle}")));
        assert!(
            matches!(outcomes.as_slice(), [(_, Outcome::NotRun(reason))] if reason.contains("a second Caption()")),
            "{call}: {outcomes:?}"
        );
    }
}

/// Issue 7885: a RecordRef assigned from a Variant that holds a RecordRef was not measured: its GetTable keeps main's
/// result (the original RecordRef stays on its row).
#[test]
fn issue_7885_alias_assigned_from_a_variant_keeps_main_result() {
    let source = include_str!("../fixtures/recordref-gettable-shared.al");
    let assign = "        Alias := Original;\n";
    let vars = "        Alias: RecordRef;\n        Observed: Variant;\n";
    assert!(source.contains(assign) && source.contains(vars));
    let changed = source
        .replace(assign, "        V := Original;\n        Alias := V;\n")
        .replace(vars, &format!("{vars}        V: Variant;\n"));
    let outcome = outcome_named(
        &run_with_deps(&[], &changed),
        "GetTableUpdatesAnAssignedAliasOfTheSameTable",
    );
    assert_eq!(
        outcome,
        Outcome::Fail("The assigned alias changed the value to 0.".into())
    );
}

/// Issue 7883: the measured CardPart has InsertAllowed = false. With the default the AssistEdit keeps main's result.
#[test]
fn issue_7883_card_part_with_insert_allowed_keeps_main_result() {
    let source = include_str!("../fixtures/linked-card-part-assist.al");
    let insert = "    InsertAllowed = false;\n";
    assert_eq!(source.matches(insert).count(), 1);
    let outcome = outcome_named(
        &run_with_deps(&[], &source.replace(insert, "")),
        "AssistEditUsesTheLinkedPrimaryKey",
    );
    assert_eq!(
        outcome,
        Outcome::Fail(
            "Before Assist must be equal to 'DETAIL-A'  in Linked Part Detail Row: Code=DETAIL-A. Current value is ''."
                .into()
        )
    );
}

/// Issue 7879: the measured SetValue's validation runs no AL code that changes Rec. A table field OnValidate that sets the
/// key, or a control OnValidate, keeps main's refusal.
#[test]
fn issue_7879_set_value_whose_validation_runs_code_keeps_the_refusal() {
    let source = include_str!("../fixtures/trapped-card-draft-blank-part-rows.al");
    for (shape, from, to) in [
        (
            "table field OnValidate sets the key",
            "field(2; Category; Code[20]) { }",
            "field(2; Category; Code[20]) { trigger OnValidate() begin if Code = '' then Code := 'VAL'; end; }",
        ),
        (
            "control OnValidate",
            "field(Category; Rec.Category) { }",
            "field(Category; Rec.Category) { trigger OnValidate() begin Rec.Category := 'CATEGORY'; end; }",
        ),
    ] {
        assert_eq!(source.matches(from).count(), 1, "{shape}");
        let outcome = outcome_named(
            &run_with_deps(&[], &source.replace(from, to)),
            "SetValueOnNewCardWithBlankLinkedRows",
        );
        assert!(
            matches!(&outcome, Outcome::NotRun(reason)
                if reason.contains("TestField.SetValue on a new, unsaved host whose part shows rows of the blank key (not pinned)")),
            "{shape}: {outcome:?}"
        );
    }
}

/// Issue 7880: the measured Worksheet is opened by the test's own OpenEdit and its line starts on the empty page. A trapped
/// Page.Run, or a line started by Last and Next on a page with a row, keeps main's refusal.
#[test]
fn issue_7880_trapped_or_moved_worksheet_keeps_the_refusal() {
    let source = include_str!("../fixtures/worksheet-draft-close-empty-part.al");
    let open = "        Worksheet.OpenEdit();\n";
    let delete = "        Header.DeleteAll();\n";
    assert!(source.contains(open) && source.contains(delete));
    let trapped = source.replace(
        open,
        "        Worksheet.Trap();\n        Page.Run(Page::\"Draft Probe Worksheet\");\n",
    );
    let moved = source
        .replace(
            delete,
            &format!("{delete}        Header.Batch := 'PLAN'; Header.\"Line No.\" := 5000; Header.Item := 'OLD'; Header.Insert();\n"),
        )
        .replace(open, &format!("{open}        Worksheet.Last();\n        Worksheet.Next();\n"));
    for (shape, changed) in [("trapped Page.Run", trapped), ("Last and Next", moved)] {
        let outcome = outcome_named(
            &run_with_deps(&[], &changed),
            "CloseStoresWorksheetRowWithoutReadingEmptyPart",
        );
        assert!(
            matches!(&outcome, Outcome::NotRun(reason) if reason.contains("closing a new host row")),
            "{shape}: {outcome:?}"
        );
    }
}

/// Issue 7881: the measured Card is opened by the test's own OpenEdit. The same Card run by Page.Run and caught by Trap
/// keeps main's refusal.
#[test]
fn issue_7881_trapped_card_keeps_the_refusal() {
    let source = include_str!("../fixtures/next-only-card-assist-edit-refresh.al");
    let open = "        Card.OpenEdit();\n        Card.GoToKey(1);\n";
    assert_eq!(source.matches(open).count(), 1);
    let changed = source.replace(
        open,
        "        Card.Trap();\n        Header.Get(1);\n        Page.Run(Page::\"Next Refresh Card\", Header);\n",
    );
    let outcome = outcome_named(
        &run_with_deps(&[], &changed),
        "AssistEditRefreshesAfterSyncStoredTheEditedRow",
    );
    assert!(
        matches!(&outcome, Outcome::NotRun(reason) if reason.contains("re-anchoring not pinned")),
        "{outcome:?}"
    );
}

/// Issue 7882: the measured action committed the write itself. When the test wrote and committed the row between
/// GoToRecord and the Invoke, and the action only calculates, the page keeps main's refusal.
#[test]
fn issue_7882_row_written_by_the_test_keeps_the_refusal() {
    let source = include_str!("../fixtures/rework-flowfield-action.al");
    let action_write = "                    WriteCommittedDescription(Rec.Id);\n";
    let goto = "        Document.GoToRecord(Header);\n";
    assert!(source.contains(action_write) && source.contains(goto));
    let changed = source.replace(action_write, "").replace(
        goto,
        &format!(
            "{goto}        Header.Get(1); Header.Description := 'Written by test'; Header.Modify(true); Commit();\n"
        ),
    );
    let outcomes = run_with_deps(&[], &changed);
    assert!(
        matches!(outcomes.as_slice(), [(_, Outcome::NotRun(reason))] if reason.contains("stale committed-read")),
        "{outcomes:?}"
    );
}

/// Issue 7883: the measured trigger returns the inserted row in Rec. A trigger that inserts the row and leaves Rec as it
/// was keeps main's result: the part keeps the blank key.
#[test]
fn issue_7883_trigger_that_does_not_return_the_row_keeps_main_result() {
    let source = include_str!("../fixtures/linked-card-part-assist.al");
    let assign = "                        Rec := Detail;\n";
    assert_eq!(source.matches(assign).count(), 1);
    let outcome = outcome_named(
        &run_with_deps(&[], &source.replace(assign, "")),
        "UpdateAfterAssistEditShowsInsertedDetail",
    );
    assert!(
        matches!(&outcome, Outcome::Fail(reason) if reason.contains("does not exist") && reason.contains("Code=''")),
        "{outcome:?}"
    );
}

/// Issue 7886: only a SetValue takes the pending reread. `Value := x` ends it, so a later SetValue uses the header the
/// page showed (main's result).
#[test]
fn issue_7886_value_assignment_ends_the_pending_reread() {
    let source = include_str!("../fixtures/card-part-drilldown-refresh.al");
    let set_value = "        Document.Scan.SetValue('SCAN');\n";
    assert_eq!(source.matches(set_value).count(), 1);
    let changed = source.replace(
        set_value,
        "        Document.Scan.Value := 'SCAN';\n        Row.Get('ORDER'); if Row.LastScannedPackage <> 'FIRST' then Error('first write used %1', Row.LastScannedPackage);\n        Row.PackageCode := 'THIRD'; Row.Modify();\n        Document.Scan.SetValue('SCAN2');\n        Row.Get('ORDER'); Error('obs second write used %1', Row.LastScannedPackage);\n",
    );
    let outcomes = run_with_deps(&[], &changed);
    assert!(
        matches!(outcomes.as_slice(), [(_, Outcome::Fail(reason))] if reason == "obs second write used FIRST"),
        "{outcomes:?}"
    );
}

/// Issue 7885: GetTable on the copy of an assigned RecordRef was measured. A RecordRef assigned from a `var` Variant bound to
/// a RecordRef, and GetTable on the source side of the assignment, keep main's result (own buffers).
#[test]
fn issue_7885_var_variant_and_source_side_keep_main_result() {
    let source = include_str!("../fixtures/recordref-gettable-shared.al");
    let alias_steps = "        Alias := Original;\n        Row.Category := 7;\n        Alias.GetTable(Row);\n";
    let subscriber = "    [EventSubscriber(ObjectType::Codeunit, Codeunit::T, 'OnReplace', '', false, false)]\n";
    assert!(source.contains(alias_steps) && source.contains(subscriber));
    let var_variant = source.replace(alias_steps, "        AliasFromVarVariant(Original);\n").replace(
        subscriber,
        &format!(
            "    local procedure AliasFromVarVariant(var V: Variant)\n    var\n        Alias: RecordRef;\n        Row: Record \"Probe Ref Row\";\n    begin\n        Alias := V;\n        Row.Id := 1;\n        Row.Category := 7;\n        Alias.GetTable(Row);\n    end;\n\n{subscriber}"
        ),
    );
    let observe = "        Observed := Original.Field(2).Value;\n";
    assert!(source.contains(observe));
    let source_side = source
        .replace("        Alias.GetTable(Row);\n", "        Original.GetTable(Row);\n")
        .replace(observe, "        Observed := Alias.Field(2).Value;\n");
    for (shape, changed) in [("var Variant", var_variant), ("source side", source_side)] {
        let outcome = outcome_named(
            &run_with_deps(&[], &changed),
            "GetTableUpdatesAnAssignedAliasOfTheSameTable",
        );
        assert_eq!(
            outcome,
            Outcome::Fail("The assigned alias changed the value to 0.".into()),
            "{shape}"
        );
    }
}

/// Issue 7410: the reporter's pattern (fixtures/outside-fb/Issue7410.al), two Caption() reads in a row of a field whose
/// CaptionClass an OnResolveCaptionClass subscriber resolves, after OpenEdit on an empty table.
#[test]
fn issue_7410_second_caption_read_of_a_resolved_field() {
    all_pass(repro_outcomes(
        include_str!("../fixtures/outside-fb/Issue7410.al"),
        "My Caption Tests",
    ));
}

#[test]
fn report_xml_column_line_breaks_are_limited_to_static_save_as() {
    let fixture = r#"
table 52010 LineBreakRow {
    fields { field(1; Id; Integer) { } field(2; Payload; Text[100]) { } field(3; Bytes; Blob) { } }
    keys { key(PK; Id) { } }
}
report 52011 LineBreakReport {
    dataset { dataitem(Row; LineBreakRow) { column(Payload; Payload) { } } }
}
codeunit 52013 T {
    Subtype = Test;
    [Test] procedure LineBreaks()
    var Row: Record LineBreakRow; Buffer: Record LineBreakRow temporary; R: Report LineBreakReport;
        OutS: OutStream; InS: InStream; Raw: Text; Ch: Text[1]; B: Byte; Cr: Char; Lf: Char;
    begin
        Cr := 13;
        Lf := 10;
        Row.Payload := 'A' + Format(Cr) + 'B' + Format(Lf) + 'C' + Format(Cr) + Format(Lf) + 'D';
        Row.Insert();
        Buffer.Bytes.CreateOutStream(OutS);
        Report.SaveAs(Report::LineBreakReport, '', ReportFormat::Xml, OutS);
        Buffer.Bytes.CreateInStream(InS);
        while not InS.EOS() do begin
            InS.Read(B);
            Ch[1] := B;
            Raw += Ch;
        end;
        if not Raw.Contains('A' + Format(Cr) + Format(Lf) + 'B' + Format(Cr) + Format(Lf) + 'C' + Format(Cr) + Format(Lf) + 'D') then
            Error('The XML did not contain all three CRLF pairs.');
    end;
}
"#;
    all_pass(run_with_deps(&[], fixture));
    let call = "Report.SaveAs(Report::LineBreakReport, '', ReportFormat::Xml, OutS);";
    let with_ref = fixture
        .replace("OutS: OutStream;", "OutS: OutStream; Ref: RecordRef;")
        .replace(
            call,
            "Ref.Open(52010); Report.SaveAs(Report::LineBreakReport, '', ReportFormat::Xml, OutS, Ref);",
        );
    let with_parameters = fixture.replace(
        call,
        r#"Report.SaveAs(Report::LineBreakReport, '<?xml version="1.0" standalone="yes"?><ReportParameters name="LineBreakReport" id="52011"><DataItems><DataItem name="Row">VERSION(1) SORTING(Field1)</DataItem></DataItems></ReportParameters>', ReportFormat::Xml, OutS);"#,
    );
    let extension_column = fixture.replace("column(Payload; Payload) { }", "").replace(
        "codeunit 52013 T {",
        "reportextension 52012 LineBreakExt extends LineBreakReport {
    dataset { add(Row) { column(Payload; Payload) { } } }
}
codeunit 52013 T {",
    );
    for (shape, src) in [
        (
            "variable SaveAs",
            fixture.replace("Report.SaveAs(Report::LineBreakReport, ", "R.SaveAs("),
        ),
        ("RecordRef argument", with_ref),
        ("parameters", with_parameters),
        (
            "text expression column",
            fixture.replace("column(Payload; Payload)", "column(Payload; Payload + '')"),
        ),
        ("report extension column", extension_column),
    ] {
        let result = run_with_deps(&[], &src);
        assert!(matches!(&result[0].1, Outcome::NotRun(_)), "{shape}: {result:?}");
    }
}

#[test]
fn table_id_membership_blank_enum_in_table_subscriber() {
    let dep = include_str!("../fixtures/table-id-membership-blank-enum/deps/External/src/External.al");
    let src =
        include_str!("../fixtures/table-id-membership-blank-enum/Checks.al").replace("\"IP Membership Tests\"", "T");
    let results = run_with_deps(&[dep], &src);
    assert_eq!(results.len(), 44);
    all_pass(results);
    // Keep the grouped control independent of the mutated predicate. The selected
    // case still reaches the subscriber when the blank value moves off ordinal zero.
    let src = src.replace('\r', "").replace(
        "    begin\n        Row.Visited",
        "    var Other: Record \"IP Source\";\n    begin\n        Row.Visited",
    );
    for (from, to) in [
        ("and (Row.Choice", "and (Other.Choice"),
        ("Row.Choice::\" \"", "Other.Choice::\" \""),
        ("and (Row.Choice", "or (Row.Choice"),
        ("and (Row.Choice", "xor (Row.Choice"),
        ("Row.Choice = ", "Row.Choice <> "),
        ("Row.Choice::\" \"", "Row.Choice::Selected"),
        ("Row.Choice::\" \"", "\"IP Choice\"::\" \""),
        ("Database::\"IP First\", Database::\"IP Second\"", "69982, 69983"),
        (
            "Database::\"IP First\", Database::\"IP Second\"",
            "Database::\"IP First\"",
        ),
        ("Database::\"IP Second\"]", "Database::\"IP First\"]"),
        ("Database::\"IP Second\"]", "Codeunit::\"IP Subscriber\"]"),
        ("value(0;", "value(2;"),
    ] {
        let changed = src.replacen(from, to, 1);
        assert_ne!(src, changed);
        let result = run_with_deps(&[dep], &changed);
        assert!(
            matches!(&result[1].1, Outcome::NotRun(why) if why.contains("set followed by")),
            "{to}: {result:?}"
        );
    }
}

#[test]
fn measured_integer_record_field_in_set_and_boolean() {
    all_pass(run_with_deps(&[], include_str!("../fixtures/record-in-and-boolean.al")));
}

#[test]
fn integer_record_field_boolean_neighbors_still_refuse() {
    let src = include_str!("../fixtures/record-in-and-boolean.al");
    let measured = "Row.Id in [1, 2] and Row.Approved";
    for other in [
        "Row.Id in [1, 2] or Row.Approved",
        "Row.Id in [1, 2] xor Row.Approved",
        "N in [1, 2] and Row.Approved",
        "Row.Id in [1, 2] and false",
        "Row.Id in [1, 2] and B",
        "Row.Id in [N, 2] and Row.Approved",
        "Row.Id in [1..3] and Row.Approved",
        "Row.Id in [1, 2] and Row.IsEmpty()",
        "Row.Id in [1, 2] and Other.Approved",
        "Row.Id in [1, 2] and Row.IsApproved()",
        "Row.Id in [1] and Row.Approved",
        "Row.Id in [1, 2, 3] and Row.Approved",
    ] {
        let result = run_with_deps(
            &[],
            &src.replace(
                "N: Integer;",
                "N: Integer; B: Boolean; Other: Record \"Probe Predicate Row\";",
            )
            .replace(
                "keys { key(PK; Id) { Clustered = true; } }",
                "keys { key(PK; Id) { Clustered = true; } }\n    procedure IsApproved(): Boolean begin exit(Approved); end;",
            )
            .replace(measured, other),
        );
        assert!(
            matches!(&result[0].1, Outcome::NotRun(why) if why.contains("set followed by")),
            "{other}: {result:?}"
        );
    }
    for kind in ["BigInteger", "Decimal"] {
        let result = run_with_deps(&[], &src.replace("Id; Integer", &format!("Id; {kind}")));
        assert!(
            matches!(&result[0].1, Outcome::NotRun(why) if why.contains("set followed by")),
            "{kind}: {result:?}"
        );
    }
}

#[test]
fn measured_modal_document_closes_three_draft_parts_after_validation_error() {
    all_pass(run_with_deps(
        &[],
        include_str!("../fixtures/modal-three-draft-parts.al"),
    ));
}

#[test]
fn modal_validation_three_draft_parts_refuses_unmeasured_layouts() {
    let src = include_str!("../fixtures/modal-three-draft-parts.al");
    let third = r#"            part(ThirdLines; "Three Part Probe Part")
            {
                ApplicationArea = All;
                SubPageLink = Id = field(Id);
            }
"#;
    assert!(src.contains(third));
    let two = src.replace(third, "").replace("Document.ThirdLines.New();", "");
    let four = src
        .replace(third, &format!("{third}{}", third.replace("ThirdLines", "FourthLines")))
        .replace(
            "Document.ThirdLines.New();",
            "Document.ThirdLines.New(); Document.FourthLines.New();",
        );
    let dirty = src
        .replace(
            "Error('Repro part validation failed.');",
            "if Rec.Payload = 'INPUT' then Error('Repro part validation failed.');",
        )
        .replace(
            "Document.Lines.Payload.SetValue('INPUT');",
            "Document.OtherLines.Payload.SetValue('DIRTY'); Document.Lines.Payload.SetValue('INPUT');",
        );
    let extension = format!(
        r#"{src}
pageextension 50999 UnmeasuredClose extends "Three Part Probe Part" {{
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin exit(true); end;
}}
"#
    );
    let subscriber = format!(
        r#"{src}
codeunit 50999 UnmeasuredClose {{
    [EventSubscriber(ObjectType::Page, Page::"Three Part Probe Part", OnQueryClosePageEvent, '', false, false)]
    local procedure ObserveClose() begin end;
}}
"#
    );
    let document_extension = format!(
        r#"{src}
pageextension 50999 UnmeasuredClose extends "Three Part Probe Document" {{
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin exit(true); end;
}}
"#
    );
    let part_id = "field(Id; Rec.Id) { ApplicationArea = All; }\n                field(Payload";
    assert!(src.contains(part_id));
    let second_validate = src.replace(
        part_id,
        "field(Id; Rec.Id) { ApplicationArea = All; trigger OnValidate() begin end; }\n                field(Payload",
    );
    for (shape, fixture) in [
        ("two parts", two),
        ("four parts", four),
        ("dirty", dirty),
        ("extension", extension),
        ("subscriber", subscriber),
        ("document extension", document_extension),
        ("second OnValidate on the part", second_validate),
    ] {
        let result = run_with_deps(&[], &fixture);
        assert!(matches!(&result[0].1, Outcome::NotRun(_)), "{shape}: {result:?}");
    }
}

fn dependency_report_outcomes(owner: &str, consumer: &str, test: &str) -> Vec<(String, Outcome)> {
    dependency_report_mode(owner, consumer, test, 0)
}

fn dependency_report_mode(owner: &str, consumer: &str, test: &str, cached: usize) -> Vec<(String, Outcome)> {
    let base = include_str!("../fixtures/cross-app-report-items-base.al");
    dependency_report_graph(
        &[(base, &[]), (owner, &[0]), (consumer, &[0, 1]), (test, &[0, 1, 2])],
        cached,
    )
}

/// Each app with the indices of the apps it depends on; the last one is the workspace app with the test codeunit.
fn dependency_report_graph(graph: &[(&str, &[usize])], cached: usize) -> Vec<(String, Outcome)> {
    let id = |i: usize| format!("e0b74651-fb05-47ab-8d77-57b3b30c{i:04x}");
    let apps = graph
        .iter()
        .enumerate()
        .map(|(i, (source, dependencies))| AppSource {
            name: id(i),
            dependencies: dependencies.iter().map(|&d| id(d)).collect(),
            files: vec![(format!("{}.al", id(i)), source.to_string())],
            id: id(i),
        })
        .collect();
    let kinds = (0..graph.len())
        .map(|i| {
            if i + 1 < graph.len() {
                AppKind::Dependency
            } else {
                AppKind::Workspace
            }
        })
        .collect();
    report_outcomes(apps, kinds, cached)
}

// The pinned shape (corpus:"RPT Dependency Tests"/Report_SaveAs_DependencyExtension_UsesOwnedDataItem, corpus:"RPT Dependency Tests"/Report_SaveAs_RisingDependencyExtension_UsesOwnedDataItem, corpus:"RPT Dependency Tests"/AssertDependencyDataset) in both extension ID orders, also
// with the base and owner apps from the compile cache.
#[test]
fn measured_report_extension_targets_dependency_data_items() {
    let owner = include_str!("../fixtures/cross-app-report-items-alpha.al");
    let consumer = include_str!("../fixtures/cross-app-report-items-leaf.al");
    let test = include_str!("../fixtures/cross-app-report-items-tests.al");
    for cached in [0, 2, 3] {
        all_pass(dependency_report_mode(owner, consumer, test, cached));
        all_pass(dependency_report_mode(
            owner,
            &consumer.replace("50880", "50891"),
            test,
            cached,
        ));
    }
}

/// The trace and the dataset of the fixture test codeunit with `call` in place of its static SaveAs to XML.
fn dependency_report_call(test: &str, call: &str) -> String {
    test.replace(
        "Report.SaveAs(Report::\"Cross Report Base\", '', ReportFormat::Xml, Output);",
        call,
    )
    .replace(
        "        Number: Integer;",
        "        Number: Integer; Ref: RecordRef; ReportVariable: Report \"Cross Report Base\";",
    )
}

/// Starts BC answers as the static SaveAs to XML: by id with a RecordRef (corpus-pr3054:"RXI Tests"/S14_SaveAsWithRecordRef),
/// SaveAs of a variable (S01_SaveAsOfVariable), and Run and RunModal by id without the request page, which run the same
/// triggers and write no dataset (S04_StaticRunModalNoPage, S05_StaticRunNoPage, a ProcessingOnly report as theirs).
#[test]
fn dependency_report_extension_runs_measured_entry_points() {
    let base = include_str!("../fixtures/cross-app-report-items-base.al");
    let processing = base.replace("ProcessingOnly = false;", "ProcessingOnly = true;");
    let owner = include_str!("../fixtures/cross-app-report-items-alpha.al");
    let consumer = include_str!("../fixtures/cross-app-report-items-leaf.al");
    let test = include_str!("../fixtures/cross-app-report-items-tests.al");
    let no_dataset = test.replace(
        "not Xml.Contains('<Column name=\"DependentNo\">2</Column>')",
        "Xml <> ''",
    );
    for (base, test, call) in [
        (
            base,
            test,
            "Ref.Open(50850); Report.SaveAs(Report::\"Cross Report Base\", '', ReportFormat::Xml, Output, Ref);",
        ),
        (base, test, "ReportVariable.SaveAs('', ReportFormat::Xml, Output);"),
        (
            &processing,
            &no_dataset,
            "Report.Run(Report::\"Cross Report Base\", false);",
        ),
        (
            &processing,
            &no_dataset,
            "Report.RunModal(Report::\"Cross Report Base\", false);",
        ),
    ] {
        let src = dependency_report_call(test, call);
        all_pass(dependency_report_graph(
            &[(base, &[]), (owner, &[0]), (consumer, &[0, 1]), (&src, &[0, 1, 2])],
            0,
        ));
    }
}

#[test]
fn dependency_report_extension_refuses_unmeasured_entry_points() {
    let owner = include_str!("../fixtures/cross-app-report-items-alpha.al");
    let consumer = include_str!("../fixtures/cross-app-report-items-leaf.al");
    let test = include_str!("../fixtures/cross-app-report-items-tests.al");
    for call in [
        "Report.SaveAs(Report::\"Cross Report Base\", '', ReportFormat::Word, Output);",
        "Report.SaveAs(Report::\"Cross Report Base\", '', ReportFormat::Excel, Output);",
        "Report.SaveAs(Report::\"Cross Report Base\", '', ReportFormat::Html, Output);",
        "Report.RunRequestPage(Report::\"Cross Report Base\");",
        "Report.SaveAsXml(Report::\"Cross Report Base\", 'unused.xml');",
        "Report.WordXmlPart(Report::\"Cross Report Base\");",
        "Report.SaveAs(Report::\"Cross Report Base\", 'params', ReportFormat::Xml, Output);",
        "Report.SaveAs(Report::\"Cross Report Base\", '', ReportFormat::Pdf, Output);",
    ] {
        let outcomes = dependency_report_outcomes(owner, consumer, &dependency_report_call(test, call));
        assert!(
            matches!(&outcomes[0].1, Outcome::NotRun(why) if why.contains("uses a data item of another extension") || (call.contains("SaveAsXml") && why.contains("SaveAsXml"))),
            "{call}: {outcomes:?}"
        );
    }
}

const DEPENDENCY_TRACE: &str = "owner=2|dependent=2|before|footer|after=2|";

/// Data items and triggers a consumer places at another extension's items, each with the trace BC gives:
/// corpus-pr3054:"RXI Tests"/I07_NestedInOwnersItem (`modify` and `add` of a nested item), I10_ConsumerBesideLastItem
/// (`addbefore` of the owner's top item) and I08_ConsumerNestsUnderItem (`addfirst` into it).
#[test]
fn dependency_report_extension_runs_measured_targets() {
    let owner = include_str!("../fixtures/cross-app-report-items-alpha.al");
    let consumer = include_str!("../fixtures/cross-app-report-items-leaf.al");
    let test = include_str!("../fixtures/cross-app-report-items-tests.al");
    for (from, to, trace) in [
        (
            "modify(AddedRow)",
            "modify(FooterRow)",
            "owner=2|before|footer|dependent=2|after=2|",
        ),
        ("add(AddedRow)", "add(FooterRow)", DEPENDENCY_TRACE),
        (
            "addbefore(FooterRow)",
            "addbefore(AddedRow)",
            "before|owner=2|dependent=2|footer|after=2|",
        ),
        ("addbefore(FooterRow)", "addfirst(AddedRow)", DEPENDENCY_TRACE),
        ("addafter(FooterRow)", "addlast(AddedRow)", DEPENDENCY_TRACE),
    ] {
        let changed = consumer.replace(from, to);
        all_pass(dependency_report_outcomes(
            owner,
            &changed,
            &test.replace(DEPENDENCY_TRACE, trace),
        ));
    }
}

#[test]
fn dependency_report_extension_refuses_unmeasured_targets() {
    let owner = include_str!("../fixtures/cross-app-report-items-alpha.al");
    let consumer = include_str!("../fixtures/cross-app-report-items-leaf.al");
    let test = include_str!("../fixtures/cross-app-report-items-tests.al");
    let changed = consumer.replace("DataItemLinkReference = AddedRow", "DataItemLinkReference = BaseRow");
    let outcomes = dependency_report_outcomes(owner, &changed, test);
    assert!(
        matches!(&outcomes[0].1, Outcome::NotRun(why) if why.contains("DataItemLinkReference")),
        "{outcomes:?}"
    );
}

#[test]
fn dependency_report_extension_without_foreign_references_can_run_normally() {
    let owner = include_str!("../fixtures/cross-app-report-items-alpha.al");
    let consumer = r#"
        reportextension 50891 LocalOnly extends "Cross Report Base"
        {
            dataset { add(BaseRow) { column(LocalNo; Number) { } } }
        }
    "#;
    let test = r#"
        codeunit 50899 T { Subtype = Test;
            [Test] procedure OrdinaryXml()
            var Row: Record "Cross Report Number"; Buffer: Record "Cross Report Number" temporary; Output: OutStream;
            begin
                Row.Number := 1;
                Row.Insert();
                Buffer.Data.CreateOutStream(Output);
                Report.SaveAs(Report::"Cross Report Base", '', ReportFormat::Xml, Output);
            end;
        }
    "#;
    all_pass(dependency_report_outcomes(owner, consumer, test));
}

#[test]
fn dependency_report_extension_runs_measured_owners_and_modifications() {
    let owner = include_str!("../fixtures/cross-app-report-items-alpha.al");
    let consumer = include_str!("../fixtures/cross-app-report-items-leaf.al").replace("50880", "50891");
    let test = include_str!("../fixtures/cross-app-report-items-tests.al");
    let temporary = owner
        .replace("DataItemTableView = where(Number = const(2));", "UseTemporary = true;")
        .replace(
            "column(AddedNo; Number) { }",
            "column(AddedNo; Number) { } trigger OnPreDataItem() begin AddedRow.Number := 2; AddedRow.Insert(); end;",
        );
    for (owner, consumer, trace) in [
        (temporary, consumer.clone(), DEPENDENCY_TRACE),
        (
            owner.to_string(),
            consumer.replace("OnAfterAfterGetRecord", "OnBeforeAfterGetRecord"),
            "dependent=2|owner=2|before|footer|after=2|",
        ),
        (
            owner.to_string(),
            consumer.replace(
                "trigger OnAfterAfterGetRecord",
                "RequestFilterFields = Number; trigger OnAfterAfterGetRecord",
            ),
            DEPENDENCY_TRACE,
        ),
        (
            owner.to_string(),
            format!(
                "{consumer} reportextension 50892 Third extends \"Cross Report Base\" {{ dataset {{ add(BaseRow) {{ column(ThirdNo; Number) {{ }} }} }} }}"
            ),
            DEPENDENCY_TRACE,
        ),
    ] {
        all_pass(dependency_report_outcomes(
            &owner,
            &consumer,
            &test.replace(DEPENDENCY_TRACE, trace),
        ));
    }
}

/// Shapes next to the pinned ones (corpus:"RPT Dependency Tests"/Report_SaveAs_DependencyExtension_UsesOwnedDataItem, corpus:"RPT Dependency Tests"/Report_SaveAs_RisingDependencyExtension_UsesOwnedDataItem) that the corpus does not
/// measure: a consumer modify without a trigger, an addafter item with a DataItemLink and no DataItemLinkReference (the
/// pinned one has it, corpus:reportextension:"RPT Dependency Uses Added Rows"), and a consumer variable named like an owner
/// item. Each refuses, in both extension ID orders.
#[test]
fn dependency_report_extension_refuses_unmeasured_neighbors() {
    let owner = include_str!("../fixtures/cross-app-report-items-alpha.al");
    let consumer = include_str!("../fixtures/cross-app-report-items-leaf.al");
    let test = include_str!("../fixtures/cross-app-report-items-tests.al");
    let trigger = "            trigger OnAfterAfterGetRecord()
            var
                Trace: Codeunit \"Cross Report Trace\";
            begin
                Trace.Push('dependent=' + Format(AddedRow.Number));
            end;
";
    assert!(consumer.contains(trigger));
    let collision = "    dataset\n    {\n        modify(AddedRow)";
    assert!(consumer.contains(collision));
    for (shape, owner, consumer, test) in [
        (
            "modify without a trigger",
            owner.to_string(),
            consumer.replace(trigger, ""),
            test.replace("dependent=2|", ""),
        ),
        (
            "addafter without DataItemLinkReference",
            owner.to_string(),
            consumer.replace("                DataItemLinkReference = AddedRow;\n", ""),
            test.to_string(),
        ),
        (
            "consumer variable named like an owner item",
            owner.to_string(),
            consumer.replace(collision, &format!("    var\n        FooterRow: Integer;\n{collision}")),
            test.to_string(),
        ),
    ] {
        for consumer in [consumer.clone(), consumer.replace("50880", "50891")] {
            let outcomes = dependency_report_outcomes(&owner, &consumer, &test);
            assert!(matches!(&outcomes[0].1, Outcome::NotRun(_)), "{shape}: {outcomes:?}");
        }
    }
}

/// Shapes BC answers: the owner's item added with addfirst (corpus-pr3054:"RXI Tests"/I06_AddFirstNested), and an addafter
/// item without any link, which reads every row (I09_ConsumerBesideSiblingItem). Both extension ID orders.
#[test]
fn dependency_report_extension_runs_measured_neighbors() {
    let owner = include_str!("../fixtures/cross-app-report-items-alpha.al");
    let consumer = include_str!("../fixtures/cross-app-report-items-leaf.al");
    let test = include_str!("../fixtures/cross-app-report-items-tests.al");
    let unlinked = consumer
        .replace("                DataItemLinkReference = AddedRow;\n", "")
        .replace("                DataItemLink = Number = field(Number);\n", "");
    let every_row = test.replace("after=2|", "after=1|after=2|after=3|after=4|");
    for (owner, consumer, test) in [
        (
            owner.replace("addlast(BaseRow)", "addfirst(BaseRow)"),
            consumer.to_string(),
            test.to_string(),
        ),
        (owner.to_string(), unlinked, every_row),
    ] {
        for consumer in [consumer.clone(), consumer.replace("50880", "50891")] {
            all_pass(dependency_report_outcomes(&owner, &consumer, &test));
        }
    }
}

/// A consumer whose app reaches the owner's app only through another app uses its items too
/// (corpus-pr3054:"RXI Tests"/I19_TransitiveOwner).
#[test]
fn dependency_report_extension_runs_with_an_indirect_owner() {
    let base = include_str!("../fixtures/cross-app-report-items-base.al");
    let owner = include_str!("../fixtures/cross-app-report-items-alpha.al");
    let consumer = include_str!("../fixtures/cross-app-report-items-leaf.al");
    let test = include_str!("../fixtures/cross-app-report-items-tests.al");
    let middle = "codeunit 50870 MiddleApp { }";
    for consumer in [consumer.to_string(), consumer.replace("50880", "50891")] {
        let outcomes = dependency_report_graph(
            &[
                (base, &[]),
                (owner, &[0]),
                (middle, &[0, 1]),
                (&consumer, &[0, 2]),
                (test, &[0, 1, 2, 3]),
            ],
            0,
        );
        all_pass(outcomes);
    }
}

/// Issue 8539: a local variable named `Key`, unquoted, does not compile (alc: AL0519 `'Key' is not valid value in this
/// context.`; assumption `keyword-variable-names`, `al_sema::alcodes::keyword_variable_names`). Quoted, it compiles and runs.
#[test]
fn issue_8539_a_variable_named_key_does_not_compile() {
    let repro = |name: &str| {
        format!(
            "codeunit 50100 \"Repro Key Variable\" {{ procedure Double(Value: Integer): Integer var {name}: Integer; begin {name} := Value * 2; exit({name}); end; }}
codeunit 50120 T {{ Subtype = Test; [Test] procedure DoubleReturnsTwiceTheValue() var R: Codeunit \"Repro Key Variable\"; begin
    if R.Double(21) <> 42 then Error('Double(21) returned %1, expected 42.', R.Double(21)); end; }}"
        )
    };
    let (codes, outcomes) = codes_and_outcomes(&[], &repro("Key"));
    assert_eq!(codes, vec!["AL0519"]);
    assert!(outcomes.is_empty());
    let (codes, outcomes) = codes_and_outcomes(&[], &repro("\"Key\""));
    assert!(codes.is_empty(), "{codes:?}");
    all_pass(outcomes);
}
