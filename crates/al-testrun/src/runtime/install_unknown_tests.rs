//! Rows install code left that the runner does not know (al-runner issue 8115): install code after a stopped install
//! routine, a not-run install routine's table read through a RecordRef, and the code that runs when the test session opens
//! the company.
use super::app_outcomes_tests::outcomes_and_hits_of_apps;
use super::*;

/// App A: table `Item`; its install trigger inserts two rows and then runs `tail`.
fn app_a(tail: &str) -> String {
    format!(
        "table 60950 Item {{ fields {{ field(1; No; Code[20]) {{ }} field(2; Blocked; Boolean) {{ }} }} }}
        codeunit 60952 InstA {{ Subtype = Install;
            trigger OnInstallAppPerCompany() var I: Record Item; T: Record Item temporary;
            begin I.No := 'I1'; if I.Insert() then; I.No := 'I2'; I.Blocked := true; if I.Insert() then; {tail} end; }}"
    )
}

/// The statement after A's inserts that the runner refuses (scenario s15: a group 1 filter on a temporary record, here on
/// its Code key field, which no cell of filter group 1 has).
const STOPS: &str = "T.FilterGroup(1); T.SetRange(No, 'I1'); T.FilterGroup(0);";

/// App B: its install trigger stores the count of A's table; a test reports it, another touches no table.
const APP_B: &str = "table 60960 Setup { fields { field(1; K; Code[10]) { } field(2; N; Integer) { } } }
    codeunit 60961 InstB { Subtype = Install;
        trigger OnInstallAppPerCompany() var I: Record Item; S: Record Setup; begin S.N := I.Count(); if S.Insert() then; end; }
    codeunit 60962 T { Subtype = Test;
        [Test] procedure Seen() var S: Record Setup; begin S.Get(); if S.N <> 2 then Error('B saw %1', S.N); end;
        [Test] procedure NoTable() begin end; }";

fn run_ab(a: &str, b: &str) -> Vec<(String, Outcome)> {
    run_ab_hits(a, b).0
}

/// [`run_ab`] with the assumption ids of each flagged test.
fn run_ab_hits(a: &str, b: &str) -> super::app_outcomes_tests::OutcomesAndHits {
    outcomes_and_hits_of_apps(&[("a", &[], a), ("b", &["a"], b)], "T")
}

/// Whether test `name` ran after a refused step (ADR-083 decision 1): it carries the mark `ran-after-refused-step`.
fn marked(hits: &[(String, Vec<&str>)], name: &str) -> bool {
    hits.iter()
        .any(|(t, h)| t == name && h.contains(&"ran-after-refused-step"))
}

/// Whether `o` is a failure with message `msg` whose last line says it ran after install code `what` that left rows
/// unknown (ADR-083 decision 1).
fn failed_after(o: &Outcome, msg: &str, what: &str) -> bool {
    matches!(o, Outcome::Fail(m) if m.starts_with(&format!("{msg}\nran after refused install code ({what}")))
}

/// The start of the step of install code that ran on the rows of install code that did not run to its end (ADR-083
/// decision 2): B's install routine.
const B_RAN: &str = "install code codeunit \"InstB\".OnInstallAppPerCompany ran";

/// The start of the step of B's stopped install routine.
const B_STOPPED: &str = "install routine codeunit \"InstB\".OnInstallAppPerCompany could not run";

fn not_run(o: &Outcome) -> bool {
    matches!(o, Outcome::NotRun(_))
}

/// Whether `o` is not run for a reason that holds `why`.
fn not_run_for(o: &Outcome, why: &str) -> bool {
    matches!(o, Outcome::NotRun(r) if r.contains(why))
}

// Scenario s15: A's install trigger stops after its inserts and is rolled back. On BC it runs to its end (2 rows), so the
// count B's install code takes is not known. ADR-083 decision 2: B runs, and the tables it writes join the watched set:
// the test that reads what B wrote runs and fails with the line; the test that touches no table stays clean.
#[test]
fn install_code_that_reads_a_stopped_routines_table_runs_and_its_readers_are_marked() {
    let (o, hits) = run_ab_hits(&app_a(STOPS), APP_B);
    assert!(failed_after(&o[0].1, "B saw 0", B_RAN), "{o:?}");
    assert!(marked(&hits, "Seen"), "{hits:?}");
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
    assert!(!marked(&hits, "NoTable"), "{hits:?}");
}

// The control: A runs to its end, and B counts both rows (main's result).
#[test]
fn install_code_after_a_routine_that_ran_counts_its_rows() {
    let o = run_ab(&app_a(""), APP_B);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

// A neighbor that keeps main's result: B's install code touches no table A's stopped routine writes.
#[test]
fn install_code_that_does_not_touch_the_stopped_routines_tables_runs() {
    let b = "table 60960 Setup { fields { field(1; K; Code[10]) { } field(2; N; Integer) { } } }
        codeunit 60961 InstB { Subtype = Install;
            trigger OnInstallAppPerCompany() var S: Record Setup; begin S.N := 2; if S.Insert() then; end; }
        codeunit 60962 T { Subtype = Test;
            [Test] procedure Seen() var S: Record Setup; begin S.Get(); if S.N <> 2 then Error('B saw %1', S.N); end; }";
    let o = run_ab(&app_a(STOPS), b);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

// B reads A's table through a RecordRef, which the static reach of B does not see: the store's watch still sees the read,
// so what B wrote is watched (ADR-083 decision 2).
#[test]
fn install_code_that_reads_the_table_through_a_recordref_runs_and_its_readers_are_marked() {
    let b = "table 60960 Setup { fields { field(1; K; Code[10]) { } field(2; N; Integer) { } } }
        codeunit 60961 InstB { Subtype = Install;
            trigger OnInstallAppPerCompany() var R: RecordRef; S: Record Setup; begin R.Open(60950); S.N := R.Count(); if S.Insert() then; end; }
        codeunit 60962 T { Subtype = Test;
            [Test] procedure Seen() var S: Record Setup; begin S.Get(); if S.N <> 2 then Error('B saw %1', S.N); end; }";
    let o = run_ab(&app_a(STOPS), b);
    assert!(failed_after(&o[0].1, "B saw 0", B_RAN), "{o:?}");
}

// Scenario s03b: B's install code stops after its insert and is rolled back, so the rows of its table are not known. A test
// that reads that table through a RecordRef runs marked, as one through a Record does (ADR-083 decision 2).
#[test]
fn a_recordref_read_of_a_not_run_routines_table_is_marked() {
    let b = "table 60960 Setup { fields { field(1; K; Code[10]) { } field(2; Blocked; Boolean) { } } }
        codeunit 60961 InstB { Subtype = Install;
            trigger OnInstallAppPerCompany() var S: Record Setup; T: Record Setup temporary;
            begin if S.Insert() then; T.FilterGroup(1); T.SetRange(K, 'X'); T.FilterGroup(0); end; }
        codeunit 60962 T { Subtype = Test;
            [Test] procedure ViaRecordRef() var R: RecordRef; begin R.Open(60960); if R.Count() <> 1 then Error('rows %1', R.Count()); end;
            [Test] procedure NoTable() begin end; }";
    let (o, hits) = run_ab_hits(&app_a(""), b);
    assert!(failed_after(&o[0].1, "rows 0", B_STOPPED), "{o:?}");
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
    assert!(!marked(&hits, "NoTable"), "{hits:?}");
}

/// A dependency app with Microsoft's login code: "System Initialization" raises OnAfterLogin from a Company Triggers
/// subscriber, and its own OnAfterLogin subscriber has body `login`.
fn dep_login(login: &str) -> String {
    format!(
        "codeunit 150 \"System Initialization\" {{ procedure Raise() begin OnAfterLogin(); end;
            [IntegrationEvent(false, false)] procedure OnAfterLogin() begin end; }}
        codeunit 151 \"System Initialization Impl.\" {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted', '', false, false)]
            local procedure InitCompany() var S: Codeunit \"System Initialization\"; begin S.Raise(); end; }}
        codeunit 60901 DepLogin {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"System Initialization\", 'OnAfterLogin', '', false, false)]
            local procedure L() {login} }}"
    )
}

/// App B of the SingleInstance probes (review of al-runner PR 8119, probe n1b): `Keep` holds a number for the install
/// session; `InstB` (body `first`) runs before `InstB2`, which writes `Keep.Take()` to `Setup`. A test reports it.
fn app_b_keep(first: &str) -> String {
    format!(
        "table 60960 Setup {{ fields {{ field(1; K; Code[10]) {{ }} field(2; N; Integer) {{ }} }} }}
        table 60964 Mark {{ fields {{ field(1; K; Code[10]) {{ }} }} }}
        codeunit 60965 Keep {{ SingleInstance = true; var N: Integer;
            procedure Put(V: Integer) begin N := V; end; procedure Take(): Integer begin exit(N); end; }}
        codeunit 60961 InstB {{ Subtype = Install;
            trigger OnInstallAppPerCompany() var I: Record Item; M: Record Mark; K: Codeunit Keep; begin {first} if M.Insert() then; end; }}
        codeunit 60963 InstB2 {{ Subtype = Install;
            trigger OnInstallAppPerCompany() var S: Record Setup; K: Codeunit Keep; begin S.N := K.Take() + 7; if S.Insert() then; end; }}
        codeunit 60962 T {{ Subtype = Test;
            [Test] procedure Seen() var S: Record Setup; begin S.Get(); if S.N <> 7 then Error('B2 saw %1', S.N); end;
            [Test] procedure NoTable() begin end; }}"
    )
}

// Probe n1b: B's first install routine reads A's stopped table and puts a number into a SingleInstance codeunit, which
// B's second routine reads. ADR-083 decision 2: both run; the number is not BC's (100, BC 102), so what the second one
// writes is watched too, though it reads no watched table.
#[test]
fn install_code_after_a_routine_that_wrote_a_global_on_unknown_rows_runs_and_is_watched() {
    let (o, hits) = run_ab_hits(&app_a(STOPS), &app_b_keep("K.Put(I.Count() + 100);"));
    assert!(
        failed_after(
            &o[0].1,
            "B2 saw 107",
            "install code codeunit \"InstB2\".OnInstallAppPerCompany ran after"
        ),
        "{o:?}"
    );
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
    assert!(!marked(&hits, "NoTable"), "{hits:?}");
}

// The neighbor: the refused routine's reach writes no global and no session state, so the routine after it runs (main's
// result for it).
#[test]
fn install_code_after_a_refused_routine_that_left_nothing_runs() {
    let o = run_ab(&app_a(STOPS), &app_b_keep("if I.IsEmpty() then;"));
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

// The neighbors keep main's result for the routine after it: the refused routine's reach is not known (a codeunit run by
// an id known only at run time), or the global it writes belongs to a codeunit that is not SingleInstance, which ends
// with the routine.
#[test]
fn install_code_after_a_refused_routine_whose_reach_is_not_known_keeps_mains_result() {
    let o = run_ab(
        &app_a(STOPS),
        &app_b_keep("if I.IsEmpty() then; Id := 60965; Codeunit.Run(Id);").replace(
            "K: Codeunit Keep; begin if I",
            "K: Codeunit Keep; Id: Integer; begin if I",
        ),
    );
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

#[test]
fn install_code_after_a_refused_routine_that_wrote_a_plain_global_runs() {
    let b = app_b_keep("K.Put(I.Count() + 100);").replace("SingleInstance = true; ", "");
    let o = run_ab(&app_a(STOPS), &b);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

// The same through B's Company Triggers subscriber in its install session: it reads A's stopped table and its reach
// writes a global, so what the rest of B's install code (its per-database routine) writes is watched. The read is only in
// a session without GuiAllowed (the install session), so that the test session's run of the subscriber does not decide.
#[test]
fn install_code_after_a_company_triggers_subscriber_on_unknown_rows_runs_and_is_watched() {
    let b = app_b_keep("")
        .replace("table 60960 Setup {", "table 60960 Setup { DataPerCompany = false;")
        .replace("codeunit 60963 InstB2 { Subtype = Install;\n            trigger OnInstallAppPerCompany()", "codeunit 60963 InstB2 { Subtype = Install;\n            trigger OnInstallAppPerDatabase()")
        + "
        codeunit 60966 Open {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted', '', false, false)]
            local procedure O() var I: Record Item; K: Codeunit Keep; begin if not GuiAllowed() then K.Put(I.Count() + 100); end; }";
    assert!(b.contains("OnInstallAppPerDatabase"));
    let (o, hits) = run_ab_hits(&app_a(STOPS), &b);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert!(marked(&hits, "Seen"), "{hits:?}");
    assert!(!marked(&hits, "NoTable"), "{hits:?}");
}

/// App B of probes n15 and n16: `Keep` is set by a subscriber (`subscriber`, an attribute and a procedure that reads A's
/// table) that runs when the test session opens the company; a test reports it.
fn app_b_open(subscriber: &str) -> String {
    format!(
        "codeunit 60965 Keep {{ SingleInstance = true; var N: Integer;
            procedure Put(V: Integer) begin N := V; end; procedure Take(): Integer begin exit(N); end; }}
        codeunit 60966 Open {{ {subscriber} local procedure O() var I: Record Item; K: Codeunit Keep; begin K.Put(I.Count() + 100); end; }}
        codeunit 60962 T {{ Subtype = Test;
            [Test] procedure KeepSaw() var K: Codeunit Keep; begin if K.Take() <> 102 then Error('open saw %1', K.Take()); end;
            [Test] procedure NoTable() begin end; }}"
    )
}

// Probe n15: B's Company Triggers subscriber runs when the test session opens the company and reads A's stopped table:
// the codeunit is not run.
#[test]
fn a_test_session_company_triggers_subscriber_that_reads_a_stopped_table_refuses_the_codeunit() {
    let b = app_b_open(
        "[EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted', '', false, false)]",
    );
    let o = run_ab(&app_a(STOPS), &b);
    assert!(not_run(&o[0].1), "{o:?}");
    assert!(not_run(&o[1].1), "{o:?}");
}

// The reason of probe n15 names the record operation that reached the stopped table (al-runner issue 9114).
#[test]
fn the_reason_of_a_test_session_subscriber_that_reads_a_stopped_table_names_its_call_site() {
    let b = app_b_open(
        "[EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted', '', false, false)]",
    );
    let o = run_ab(&app_a(STOPS), &b);
    assert!(
        not_run_for(&o[0].1, "it read or wrote table Item [in codeunit 60966 \"Open\".O at "),
        "{o:?}"
    );
}

// The neighbor: A ran to its end, and the subscriber counts its two rows (main's result).
#[test]
fn a_test_session_company_triggers_subscriber_after_install_code_that_ran_runs() {
    let b = app_b_open(
        "[EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted', '', false, false)]",
    );
    let o = run_ab(&app_a(""), &b);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

// Probe n16: the same through B's own "System Initialization".OnAfterLogin subscriber, which the test session's login runs.
#[test]
fn a_test_session_login_subscriber_that_reads_a_stopped_table_refuses_the_codeunit() {
    let b = app_b_open(
        "[EventSubscriber(ObjectType::Codeunit, Codeunit::\"System Initialization\", 'OnAfterLogin', '', false, false)]",
    );
    let o = outcomes_and_hits_of_apps(
        &[
            ("dep", &[], &dep_login("begin end;")),
            ("a", &["dep"], &app_a(STOPS)),
            ("b", &["a", "dep"], &b),
        ],
        "T",
    )
    .0;
    assert!(not_run(&o[0].1), "{o:?}");
    assert!(not_run(&o[1].1), "{o:?}");
}

// Probe n10: the test codeunit's OnRun reads A's stopped table through a RecordRef: OnRun is refused, and the tests run
// after it, marked (ADR-083 decision 2).
#[test]
fn an_onrun_that_reads_a_stopped_table_marks_the_codeunits_tests() {
    let b = "codeunit 60962 T { Subtype = Test;
        trigger OnRun() var R: RecordRef; begin R.Open(60950); if R.IsEmpty() then; end;
        [Test] procedure NoTable() begin end; }";
    let (o, hits) = run_ab_hits(&app_a(STOPS), b);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert!(marked(&hits, "NoTable"), "{hits:?}");
}

// Probe n3_temp_only: A's stopped routine uses `Other` only as a temporary record, which adds no row to the table. B's
// install code that counts the table runs (main's result).
#[test]
fn install_code_that_reads_a_table_the_stopped_routine_holds_only_as_temporary_runs() {
    let a = app_a(STOPS).replace(
        "codeunit 60952",
        "table 60951 Other { fields { field(1; No; Code[20]) { } field(2; Blocked; Boolean) { } } }
        codeunit 60952",
    );
    let a = a.replace("T: Record Item temporary", "T: Record Other temporary");
    let b = "table 60960 Setup { fields { field(1; K; Code[10]) { } field(2; N; Integer) { } } }
        codeunit 60961 InstB { Subtype = Install;
            trigger OnInstallAppPerCompany() var O: Record Other; S: Record Setup; begin S.N := O.Count() + 50; if S.Insert() then; end; }
        codeunit 60962 T { Subtype = Test;
            [Test] procedure Seen() var S: Record Setup; begin S.Get(); if S.N <> 50 then Error('B saw %1', S.N); end; }";
    let o = run_ab(&a, b);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

// Probe n2_write_only: B only inserts into A's stopped table: a duplicate key changes what its Insert does, so what B
// writes is watched (ADR-083 decision 2).
#[test]
fn install_code_that_only_writes_a_stopped_table_runs_and_is_watched() {
    let b = "table 60960 Setup { fields { field(1; K; Code[10]) { } field(2; N; Integer) { } } }
        codeunit 60961 InstB { Subtype = Install;
            trigger OnInstallAppPerCompany() var I: Record Item; S: Record Setup; begin I.No := 'X9'; if I.Insert() then; S.N := 7; if S.Insert() then; end; }
        codeunit 60962 T { Subtype = Test;
            [Test] procedure Seen() var S: Record Setup; begin S.Get(); if S.N <> 7 then Error('B saw %1', S.N); end; }";
    let (o, hits) = run_ab_hits(&app_a(STOPS), b);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert!(marked(&hits, "Seen"), "{hits:?}");
}

/// App B of probes n19 and n19b: its install trigger runs `body` (variables `I: Record Item`, `R: RecordRef`, `Id`), which
/// writes a `Mark` row only through the RecordRef; a test reads `Mark`, another touches no table.
fn app_b_recref(body: &str) -> String {
    format!(
        "table 60964 Mark {{ fields {{ field(1; K; Code[10]) {{ }} field(2; Blocked; Boolean) {{ }} }} }}
        codeunit 60961 InstB {{ Subtype = Install;
            trigger OnInstallAppPerCompany() var I: Record Item; R: RecordRef; Id: Integer; N: Integer; T: Record Mark temporary;
            begin {body} end; }}
        codeunit 60962 T {{ Subtype = Test;
            [Test] procedure MarkSaw() var M: Record Mark; begin if M.IsEmpty() then Error('no mark'); end;
            [Test] procedure NoTable() begin end; }}"
    )
}

// Probe n19: B reads A's stopped table and writes a row into `Mark` through `RecordRef.Open(Database::Mark)`. B runs to
// its end (ADR-083 decision 2). Its static reach does not name `Mark`, but the store saw the write: the test that reads
// `Mark` is marked.
#[test]
fn a_table_code_on_unknown_rows_wrote_through_a_recordref_is_watched() {
    let (o, hits) = run_ab_hits(
        &app_a(STOPS),
        &app_b_recref("N := I.Count(); R.Open(Database::Mark); R.Init(); if R.Insert() then;"),
    );
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert!(marked(&hits, "MarkSaw"), "{hits:?}");
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
    assert!(!marked(&hits, "NoTable"), "{hits:?}");
}

// Probe n19b: the same with a table id known only at run time.
#[test]
fn a_table_code_on_unknown_rows_wrote_through_a_recordref_of_a_run_time_id_is_watched() {
    let (o, hits) = run_ab_hits(
        &app_a(STOPS),
        &app_b_recref("N := I.Count(); Id := Database::Mark; R.Open(Id); R.Init(); if R.Insert() then;"),
    );
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert!(marked(&hits, "MarkSaw"), "{hits:?}");
    assert!(!marked(&hits, "NoTable"), "{hits:?}");
}

// Probe n19c: B's own install routine writes `Mark` through a RecordRef and then stops (the runner refuses a statement): the
// roll back takes the row, so the test that reads `Mark` runs marked (ADR-083 decision 2). Main lost the row too.
#[test]
fn a_table_a_stopped_routine_wrote_through_a_recordref_is_marked() {
    let o = run_ab(
        &app_a(""),
        &app_b_recref(
            "R.Open(Database::Mark); R.Init(); if R.Insert() then; T.FilterGroup(1); T.SetRange(K, 'X'); T.FilterGroup(0);",
        ),
    );
    assert!(failed_after(&o[0].1, "no mark", B_STOPPED), "{o:?}");
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
}

// The neighbor: B runs to its end (A ran to its end), and its RecordRef row is there (main's result).
#[test]
fn a_table_written_through_a_recordref_by_code_that_ran_is_read() {
    let o = run_ab(
        &app_a(""),
        &app_b_recref("N := I.Count(); R.Open(Database::Mark); R.Init(); if R.Insert() then;"),
    );
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

// Two Company Triggers subscribers of B in its install session: the OnCompanyOpen one writes `Mark` through a RecordRef and
// runs to its end, the OnCompanyOpenCompleted one then fails. The roll back takes the first one's row with it: the test
// that reads `Mark` runs marked (ADR-083 decision 2).
#[test]
fn a_table_an_earlier_company_triggers_subscriber_wrote_before_a_later_one_failed_is_marked() {
    let b = app_b_recref("").replace(
        "codeunit 60962 T {",
        "codeunit 60966 Open {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)]
            local procedure O() var R: RecordRef;
            begin if not GuiAllowed() then begin R.Open(Database::Mark); R.Init(); if R.Insert() then; end; end;
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted', '', false, false)]
            local procedure C() begin if not GuiAllowed() then Error('stop'); end; }
        codeunit 60962 T {",
    );
    let (o, hits) = run_ab_hits(&app_a(""), &b);
    assert!(
        failed_after(
            &o[0].1,
            "no mark",
            "Company Triggers subscriber codeunit \"Open\".O in the install session of b could not run"
        ),
        "{o:?}"
    );
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
    assert!(!marked(&hits, "NoTable"), "{hits:?}");
}

// The Company Triggers path: B's subscriber in its install session (no GuiAllowed) reads A's stopped table and writes
// `Mark` through a RecordRef. It runs to its end (ADR-083 decision 2): the test that reads `Mark` is marked.
#[test]
fn a_table_a_company_triggers_subscriber_on_unknown_rows_wrote_through_a_recordref_is_watched() {
    let b = app_b_recref("").replace(
        "codeunit 60962 T {",
        "codeunit 60966 Open {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted', '', false, false)]
            local procedure O() var I: Record Item; R: RecordRef;
            begin if not GuiAllowed() then if I.Count() >= 0 then begin R.Open(Database::Mark); R.Init(); if R.Insert() then; end; end; }
        codeunit 60962 T {",
    );
    let (o, hits) = run_ab_hits(&app_a(STOPS), &b);
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert!(marked(&hits, "MarkSaw"), "{hits:?}");
    assert!(!marked(&hits, "NoTable"), "{hits:?}");
}

/// App B of probe n19d (review of al-runner PR 8119): its install trigger stops (`STOPS` on a temporary record) before
/// `tail`; a test reads `Mark`, one touches `Setup`, one no table.
fn app_b_stops_before(tail: &str) -> String {
    format!(
        "table 60960 Setup {{ fields {{ field(1; K; Code[10]) {{ }} field(2; Blocked; Boolean) {{ }} }} }}
        table 60964 Mark {{ fields {{ field(1; K; Code[10]) {{ }} }} }}
        codeunit 60961 InstB {{ Subtype = Install;
            trigger OnInstallAppPerCompany() var T: Record Setup temporary; R: RecordRef; Id: Integer;
            begin T.FilterGroup(1); T.SetRange(K, 'X'); T.FilterGroup(0); {tail} end; }}
        codeunit 60962 T {{ Subtype = Test;
            [Test] procedure MarkSaw() var M: Record Mark; begin if M.IsEmpty() then Error('no mark'); end;
            [Test] procedure SetupTable() var S: Record Setup; begin S.K := 'X'; S.Insert(); end;
            [Test] procedure NoTable() begin end; }}"
    )
}

// Probe n19d: B stops before its RecordRef insert into Mark. On BC it runs to its end and the mark row is there; on main
// MarkSaw failed with "no mark". The table of a RecordRef.Open with a constant id is watched: its reader fails with the
// line (ADR-083 decision 2).
#[test]
fn a_stopped_routines_recordref_write_after_the_stop_marks_its_readers() {
    let b = app_b_stops_before("R.Open(Database::Mark); R.Init(); if R.Insert() then;");
    let (o, hits) = run_ab_hits(&app_a(""), &b);
    assert!(failed_after(&o[0].1, "no mark", B_STOPPED), "{o:?}");
    assert_eq!(o[2].1, Outcome::Pass, "{o:?}");
    assert!(!marked(&hits, "NoTable"), "{hits:?}");
}

// The same with a table id known only at run time: every table may hold a row BC keeps, so every reader is marked; the
// test that touches no table stays clean here, without Microsoft's apps (with them, the tables the test runner's code touches are
// among every table, and no test of the app runs: probe p3/runtimeid of the review of al-runner PR 8138).
#[test]
fn a_stopped_routines_recordref_write_of_a_run_time_table_marks_every_reader() {
    let b = app_b_stops_before("Id := 60964; R.Open(Id); R.Init(); if R.Insert() then;");
    let (o, hits) = run_ab_hits(&app_a(""), &b);
    assert!(failed_after(&o[0].1, "no mark", B_STOPPED), "{o:?}");
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
    assert!(marked(&hits, "SetupTable"), "{hits:?}");
    assert_eq!(o[2].1, Outcome::Pass, "{o:?}");
    assert!(!marked(&hits, "NoTable"), "{hits:?}");
}

// Probe p3/recid2 of the review of al-runner PR 8138: the RecordRef gets its table from a RecordId. Its table is not known
// statically: every reader is marked; the test that touches no table stays clean (without Microsoft's apps, as above).
#[test]
fn a_stopped_routines_recordref_write_through_a_record_id_marks_every_reader() {
    let b = app_b_stops_before("R := Rid.GetRecord(); if R.Insert() then;")
        .replace("Id: Integer;", "Id: Integer; Rid: RecordId;");
    let (o, hits) = run_ab_hits(&app_a(""), &b);
    assert!(failed_after(&o[0].1, "no mark", B_STOPPED), "{o:?}");
    assert!(marked(&hits, "SetupTable"), "{hits:?}");
    assert_eq!(o[2].1, Outcome::Pass, "{o:?}");
    assert!(!marked(&hits, "NoTable"), "{hits:?}");
}

// The same through `RecordRef.Get(RecordId)` and through `GetTable` of a Variant.
#[test]
fn a_stopped_routines_recordref_write_after_get_or_a_variant_marks_every_reader() {
    for tail in [
        "if R.Get(Rid) then; if R.Insert() then;",
        "V := M; R.GetTable(V); if R.Insert() then;",
    ] {
        let b = app_b_stops_before(tail).replace(
            "Id: Integer;",
            "Id: Integer; Rid: RecordId; V: Variant; M: Record Mark;",
        );
        let (o, hits) = run_ab_hits(&app_a(""), &b);
        assert!(failed_after(&o[0].1, "no mark", B_STOPPED), "{tail}: {o:?}");
        assert!(marked(&hits, "SetupTable"), "{tail}: {hits:?}");
        assert_eq!(o[2].1, Outcome::Pass, "{tail}: {o:?}");
        assert!(!marked(&hits, "NoTable"), "{tail}: {hits:?}");
    }
}

// A `DeleteAll` through a RecordRef after the stop is a write: on BC the rows are gone, so the readers of its table are
// marked (probe p3/delete, ADR-083 decision 2).
#[test]
fn a_stopped_routines_recordref_delete_after_the_stop_marks_its_readers() {
    let b = app_b_stops_before("R.Open(Database::Mark); R.DeleteAll();");
    let (o, hits) = run_ab_hits(&app_a(""), &b);
    assert!(failed_after(&o[0].1, "no mark", B_STOPPED), "{o:?}");
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
    assert!(!marked(&hits, "NoTable"), "{hits:?}");
}

// A neighbor that keeps main's result: a RecordRef that only reads after the stop adds no table.
#[test]
fn a_stopped_routines_recordref_read_after_the_stop_keeps_mains_result() {
    let b = app_b_stops_before("Id := 60964; R.Open(Id); if R.IsEmpty() then;");
    let o = run_ab(&app_a(""), &b);
    assert!(matches!(&o[0].1, Outcome::Fail(m) if m.contains("no mark")), "{o:?}");
}

/// The tests of `main` (codeunit `T`) on the install baseline of the dependency app `dep`.
fn on_baseline(dep: &str, main: &str) -> Vec<(String, Outcome)> {
    super::app_outcomes_tests::outcomes_on_dependency_baseline(dep, main).0
}

// The same gap for a dependency app's install routine (the install baseline, `baseline_roots.rs`): it stops before its
// RecordRef insert into Mark; a test that reads Mark is not run.
#[test]
fn a_dependency_install_routine_that_stops_before_a_recordref_write_refuses_its_readers() {
    let dep = "table 60964 Mark { fields { field(1; K; Code[10]) { } field(2; Blocked; Boolean) { } } }
        codeunit 60961 InstD { Subtype = Install;
            trigger OnInstallAppPerCompany() var T: Record Mark temporary; R: RecordRef;
            begin T.FilterGroup(1); T.SetRange(K, 'X'); T.FilterGroup(0); R.Open(Database::Mark); R.Init(); if R.Insert() then; end; }";
    let main = "codeunit 60962 T { Subtype = Test;
        [Test] procedure MarkSaw() var M: Record Mark; begin if M.IsEmpty() then Error('no mark'); end;
        [Test] procedure NoTable() begin end; }";
    let o = on_baseline(dep, main);
    assert!(not_run(&o[0].1), "{o:?}");
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
}

// Probe n19c on the install baseline: a dependency install routine writes Mark through a RecordRef and then stops; the
// roll back takes the row BC keeps.
#[test]
fn a_dependency_install_routine_that_stops_after_a_recordref_write_refuses_its_readers() {
    let dep = "table 60964 Mark { fields { field(1; K; Code[10]) { } field(2; Blocked; Boolean) { } } }
        table 60965 Other { fields { field(1; K; Code[10]) { } field(2; Blocked; Boolean) { } } }
        codeunit 60961 InstD { Subtype = Install;
            trigger OnInstallAppPerCompany() var T: Record Other temporary; R: RecordRef; Id: Integer;
            begin Id := 60964; R.Open(Id); R.Init(); if R.Insert() then; R.Close(); T.FilterGroup(1); T.SetRange(K, 'X'); end; }";
    let main = "codeunit 60962 T { Subtype = Test;
        [Test] procedure MarkSaw() var M: Record Mark; begin if M.IsEmpty() then Error('no mark'); end; }";
    let o = on_baseline(dep, main);
    assert!(not_run(&o[0].1), "{o:?}");
}

// ADR-046 amendment 10 item 4: an install trigger spelled another way than `OnInstallAppPerCompany` has no measured
// place among the routines of its codeunit, so a table both write stays refused.
#[test]
fn a_table_written_by_an_install_trigger_of_another_spelling_is_not_known() {
    let main = "table 60900 Both { fields { field(1; K; Code[10]) { } } }
            codeunit 70905 Subs { Subtype = Install;
                trigger oninstallapppercompany() var B: Record Both; begin B.K := 'A'; B.Insert(); end;
                [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Extension Triggers\", 'OnInstallAppPerCompany', '', false, false)]
                local procedure Zz() var B: Record Both; begin B.K := 'B'; B.Insert(); end; }
            codeunit 60102 T { Subtype = Test;
                [Test] procedure ReadsBoth() var R: Record Both; begin if R.Count() <> 2 then Error('rows'); end; }";
    let (o, _) = outcomes_and_hits_of_apps(&[("main", &[], main)], "T");
    assert!(not_run_for(&o[0].1, "another spelling of the trigger's name"), "{o:?}");
}
