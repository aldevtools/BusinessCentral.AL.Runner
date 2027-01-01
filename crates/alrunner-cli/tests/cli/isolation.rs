//! Test isolation, outbound requests, partial runs and profiles.

use super::*;

/// Issues 5609 and 5607: a test that calls Commit() runs under `--isolation disabled` and `--isolation test`, as under a
/// test runner codeunit with that TestIsolation (corpus PR 735, corpus:"LT DJ Isol Commit" and corpus:"LT SD Isol Commit Error"
/// under runners 61300 and 61304).
#[test]
fn a_commit_runs_under_every_isolation() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("commit");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000005607", "Commit", &[]),
    );
    write(
        &dir,
        "src/Tests.al",
        "codeunit 50660 \"Commit Tests\"\n{\n    Subtype = Test;\n\n    [Test]\n    procedure CommitCall()\n    begin\n        Commit();\n    end;\n}\n",
    );
    let a = dir.to_str().unwrap();
    for isolation in ["disabled", "test", "codeunit"] {
        let o = alrunner(&["test", a, "--no-download", "--isolation", isolation]);
        assert_eq!(code(&o), 0, "{isolation}: {}", text(&o));
    }
}

/// Issue 5609: under `--isolation disabled` StartSession starts the session, it ends, and the test sees its committed row
/// (corpus:"LT SD Isol StartSession"/S1_RemovesTheSessionRow, runner 61304). Under `--isolation test` it
/// fails with BC's text (the file header of corpus:"LT SD Isol StartSession", runner 61300).
#[test]
fn start_session_runs_under_isolation_disabled() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("session");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000005609", "Session", &[]),
    );
    write(
        &dir,
        "src/Tests.al",
        "table 50680 \"Session Row\" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }\n\
         codeunit 50681 \"Session Writer\" { trigger OnRun() var R: Record \"Session Row\"; begin R.K := 'SESSION'; R.Insert(); end; }\n\
         codeunit 50682 \"Session Tests\"\n{\n    Subtype = Test;\n\n    [Test]\n    procedure Starts()\n    var\n        R: Record \"Session Row\";\n        Id: Integer;\n    begin\n\
                 Session.StartSession(Id, Codeunit::\"Session Writer\");\n        if Session.IsSessionActive(Id) then Error('active');\n\
                 if not R.Get('SESSION') then Error('no row');\n    end;\n}\n",
    );
    let a = dir.to_str().unwrap();
    let o = alrunner(&["test", a, "--no-download", "--isolation", "disabled"]);
    assert_eq!(code(&o), 0, "{}", text(&o));
    let o = alrunner(&["test", a, "--no-download", "--isolation", "test"]);
    assert_eq!(code(&o), 1, "{}", text(&o));
    assert!(
        text(&o).contains("Sessions can only be started in tests"),
        "{}",
        text(&o)
    );
}

/// Issues 5607 and 5609 with RequiredTestIsolation on the test codeunit: `--isolation required` runs each test codeunit
/// under its own RequiredTestIsolation, as BC's TestRunnerHub does on BC 28 and later (corpus
/// codeunits/run-onrun/QuCommitIsolation.al:10-16, 25-39).
const REQUIRED: &str = r#"
table 50670 "Req Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
codeunit 50670 "Req Function"
{
    Subtype = Test;
    RequiredTestIsolation = Function;

    [Test]
    procedure A_CommitCall()
    var
        R: Record "Req Row";
    begin
        R.Id := 1;
        R.Insert();
        Commit();
    end;

    [Test]
    procedure B_NextTestSeesNothing()
    var
        R: Record "Req Row";
    begin
        if R.Count() <> 0 then
            Error('kept');
    end;
}
codeunit 50671 "Req Disabled A"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Passes()
    var
        R: Record "Req Row";
    begin
        R.Id := 2;
        R.Insert();
    end;
}
codeunit 50672 "Req Disabled B"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure SeesTheRow()
    var
        R: Record "Req Row";
    begin
        if not R.Get(2) then
            Error('gone');
    end;
}
"#;

/// A codeunit the TestRunnerHub mode still refuses: RequiredTestIsolation = Function with handlers.
const REQUIRED_HANDLERS: &str = r#"
codeunit 50675 "Req Handlers"
{
    Subtype = Test;
    RequiredTestIsolation = Function;

    [Test]
    [HandlerFunctions('Msg')]
    procedure Shows()
    begin
        Message('x');
    end;

    [MessageHandler]
    procedure Msg(Text: Text[1024])
    begin
    end;
}
"#;

#[test]
fn isolation_required_runs_each_codeunit_under_its_required_test_isolation() {
    let d = tempfile::tempdir().unwrap();
    let app = d.path().join("req");
    write(
        &app,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000005670", "Req", &[]),
    );
    write(&app, "T.al", REQUIRED);
    let a = app.to_str().unwrap();
    let run = |extra: &[&str]| {
        let mut args = vec!["test", a, "--no-download", "--no-test-data", "--output-json"];
        args.extend_from_slice(extra);
        alrunner(&args)
    };
    // BC 28 and later: Function returns the next test to its start, the Commit() included (corpus:"LT QU Function A"/QU_F05_WriteTxAroundCommit, corpus:"LT QU Function A"/QU_F06_CodeunitRunAfterCommit);
    // Disabled keeps the row for the next codeunit (QuCommitIsolation.al:695-718).
    let o = run(&["--isolation", "required"]);
    assert_eq!(code(&o), 0, "{}", text(&o));
    assert_eq!(json_of(&o)["passed"], 4, "{}", text(&o));
    // The default is unchanged: Codeunit isolation for every codeunit, so the second test sees the first one's row.
    let o = run(&[]);
    assert_eq!(code(&o), 1, "{}", text(&o));
    assert_eq!(
        row(&json_of(&o), "Codeunit50670.B_NextTestSeesNothing")["message"],
        "kept"
    );
    assert_eq!(row(&json_of(&o), "Codeunit50672.SeesTheRow")["message"], "gone");
    // BC 27: every codeunit runs under Codeunit isolation (the file header of corpus:"LT QU Codeunit A", the BC28PLUS guards), and the
    // report says so.
    let o = run(&["--isolation", "required", "--bc-version", "27.5.46862.48827"]);
    assert_eq!(code(&o), 1, "{}", text(&o));
    assert_eq!(
        row(&json_of(&o), "Codeunit50670.B_NextTestSeesNothing")["message"],
        "kept"
    );
    assert!(
        text(&o).contains("Business Central 27 runs every test codeunit under TestIsolation = Codeunit"),
        "{}",
        text(&o)
    );
    // A Commit() under --isolation test is rolled back with the test, as under a runner with TestIsolation = Function
    // (corpus PR 735, corpus:"LT DJ Isol Commit" C1-C3 under runner 61300; al-runner issue 5607).
    let o = run(&["--isolation", "test"]);
    assert_eq!(
        row(&json_of(&o), "Codeunit50670.A_CommitCall")["status"],
        "pass",
        "{}",
        text(&o)
    );
    assert_eq!(
        row(&json_of(&o), "Codeunit50670.B_NextTestSeesNothing")["status"],
        "pass",
        "{}",
        text(&o)
    );
    // RequiredTestIsolation = Disabled has no effect under it: the next codeunit does not see the row.
    assert_eq!(row(&json_of(&o), "Codeunit50672.SeesTheRow")["message"], "gone");
    // A codeunit with handlers runs under runner 130450, as Codeunit isolation, whatever its RequiredTestIsolation says
    // (corpus codeunits/run-onrun/RqIsolationModes.al:673-839).
    let h = d.path().join("handlers");
    write(
        &h,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000005675", "ReqHandlers", &[]),
    );
    write(&h, "T.al", REQUIRED_HANDLERS);
    let o = alrunner(&[
        "test",
        h.to_str().unwrap(),
        "--no-download",
        "--no-test-data",
        "--output-json",
        "--isolation",
        "required",
    ]);
    assert_eq!(code(&o), 0, "{}", text(&o));
}
/// Issue 5608: an outbound request no handler answers fails with BC's pinned error where BC fails it without a
/// connection (an internal address: corpus:"LT PY Http Default Policy"/NoHandler_ConnectionRefused) and under BlockOutboundRequests (corpus:"LT AY Http Handler"/BaseAddress_RelativePaths_1); a
/// request BC sends for real is refused with a reason that says why and what to do instead.
#[test]
fn an_unhandled_outbound_request_fails_as_bc_does_or_says_why_it_is_refused() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("http");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000005608", "Http", &[]),
    );
    let unit = |id: u32, policy: &str| {
        format!(
            "codeunit {id} \"Http Tests {id}\"\n{{\n    Subtype = Test;\n{policy}\n    [Test]\n    procedure Local()\n    var\n        Client: HttpClient;\n        Response: HttpResponseMessage;\n    begin\n        Client.Get('http://localhost:1/x', Response);\n    end;\n\n    [Test]\n    procedure Public()\n    var\n        Client: HttpClient;\n        Response: HttpResponseMessage;\n    begin\n        Client.Get('http://example.com/x', Response);\n    end;\n}}\n"
        )
    };
    write(&dir, "src/Default.al", &unit(50670, ""));
    write(
        &dir,
        "src/Block.al",
        &unit(50671, "    TestHttpRequestPolicy = BlockOutboundRequests;"),
    );
    let o = alrunner(&["test", dir.to_str().unwrap(), "--no-download", "--output-json"]);
    let doc = json_of(&o);
    let message = |name: &str| row(&doc, name)["message"].as_str().unwrap().to_string();
    assert!(
        message("Codeunit50670.Local").contains("violates security requirements"),
        "{doc}"
    );
    assert!(
        message("Codeunit50671.Public").starts_with("Unhandled outbound HTTP requests are not permitted"),
        "{doc}"
    );
    let m = message("Codeunit50670.Public");
    assert!(
        m.contains("[HttpClientHandler]") && m.contains("BlockOutboundRequests"),
        "{m}"
    );
}

/// Issue 5611: --run-selected-only runs only the selected tests of a codeunit, as BC's test tool runs only the test
/// methods that are enabled: a sibling that is not selected does not run, so its global does not carry over.
#[test]
fn run_selected_only_leaves_the_other_tests_of_the_codeunit_out() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("persist");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000005611", "Persist", &[]),
    );
    write(
        &dir,
        "src/Tests.al",
        "codeunit 50680 \"Persist Tests\"\n{\n    Subtype = Test;\n\n    var\n        Counter: Integer;\n\n    [Test]\n    procedure PersistA()\n    begin\n        Counter += 1;\n    end;\n\n    [Test]\n    procedure PersistB()\n    begin\n        if Counter <> 0 then\n            Error('counter=%1', Counter);\n    end;\n}\n",
    );
    let a = dir.to_str().unwrap();
    let o = alrunner(&["test", a, "--no-download", "--test-exact", "Codeunit50680.PersistB"]);
    assert_eq!(code(&o), 1, "the whole codeunit runs by default: {}", text(&o));
    assert!(text(&o).contains("counter=1"), "{}", text(&o));
    let o = alrunner(&[
        "test",
        a,
        "--no-download",
        "--test-exact",
        "Codeunit50680.PersistB",
        "--run-selected-only",
    ]);
    assert_eq!(code(&o), 0, "{}", text(&o));
    assert!(text(&o).contains("Tests: 1 total, 1 passed"), "{}", text(&o));
}

/// Issue 8002 (review round 3 of PR 9572): assumption `runner-function-storage` serves the E1 cell of corpus PR 1624 only
/// when test a is the codeunit's first `[Test]` method. A selection that leaves an earlier test out keeps main's
/// refusal (BC's runner skipping it is a shape no cell measures); one that leaves out only later tests is still served.
#[test]
fn run_selected_only_serves_a_runner_function_sequence_only_from_the_codeunit_s_first_test() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("seq");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000008002", "Seq", &[]),
    );
    let reads = "        if NumberSequence.Current('CLS1', false) <> Base + 1 then\n            Error('current %1, base %2', NumberSequence.Current('CLS1', false), Base);\n";
    let changes = "        Base := NumberSequence.Current('CLS1', false);\n        Commit();\n        if NumberSequence.Next('CLS1', false) = 0 then;\n";
    write(
        &dir,
        "src/Tests.al",
        &format!(
            "codeunit 50690 \"Seq Install\"\n{{\n    Subtype = Install;\n\n    trigger OnInstallAppPerCompany()\n    begin\n        NumberSequence.Insert('CLS1', 100, 1, false);\n        if NumberSequence.Next('CLS1', false) = 0 then;\n    end;\n}}\n\n\
             codeunit 50691 \"Seq Read First\"\n{{\n    Subtype = Test;\n\n    var\n        Base: BigInteger;\n\n    [Test]\n    procedure T1_Reads()\n    begin\n        if NumberSequence.Current('CLS1', false) = 0 then;\n    end;\n\n    [Test]\n    procedure T2_Changes()\n    begin\n{changes}    end;\n\n    [Test]\n    procedure T3_Reads()\n    begin\n{reads}    end;\n}}\n\n\
             codeunit 50692 \"Seq Changes First\"\n{{\n    Subtype = Test;\n\n    var\n        Base: BigInteger;\n\n    [Test]\n    procedure T1_Changes()\n    begin\n{changes}    end;\n\n    [Test]\n    procedure T2_Reads()\n    begin\n{reads}    end;\n\n    [Test]\n    procedure T3_Other()\n    begin\n    end;\n}}\n"
        ),
    );
    let o = alrunner(&[
        "test",
        dir.to_str().unwrap(),
        "--no-download",
        "--output-json",
        "--isolation",
        "test",
        "--bc-version",
        "28.5.0.0",
        "--run-selected-only",
        "--test-exact",
        "Codeunit50691.T2_Changes",
        "--test-exact",
        "Codeunit50691.T3_Reads",
        "--test-exact",
        "Codeunit50692.T1_Changes",
        "--test-exact",
        "Codeunit50692.T2_Reads",
    ]);
    let doc = json_of(&o);
    // T1_Reads is declared before test a and left out: main's refusal of the read after the unmeasured change.
    assert_eq!(row(&doc, "Codeunit50691.T3_Reads")["status"], "error", "{doc}");
    // Only T3_Other, after test b, is left out: the E1 cell, served through the assumption.
    let served = row(&doc, "Codeunit50692.T2_Reads");
    assert_eq!(
        (&served["status"], &served["flagged"]),
        (&"pass".into(), &true.into()),
        "{doc}"
    );
}

/// Issue 9744 (review round 1): under --parity a disabled first `[Test]` method does not run, so test a of the E1 cell
/// of corpus PR 1624 (assumption `runner-function-storage`) is no longer the codeunit's first test. That is a shape no
/// cell measures: the read after the change is refused, as with a selection that leaves an earlier test out.
#[test]
fn parity_without_the_first_test_refuses_a_runner_function_sequence_read() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("seq");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000009746", "SeqParity", &[]),
    );
    write(
        &dir,
        "src/Tests.al",
        "codeunit 50730 \"Seq Install\"\n{\n    Subtype = Install;\n\n    trigger OnInstallAppPerCompany()\n    begin\n        NumberSequence.Insert('CLS1', 100, 1, false);\n        if NumberSequence.Next('CLS1', false) = 0 then;\n    end;\n}\n\n\
         codeunit 50731 \"Seq Parity\"\n{\n    Subtype = Test;\n\n    var\n        Base: BigInteger;\n\n    [Test]\n    procedure T0_Disabled()\n    begin\n    end;\n\n    [Test]\n    procedure T1_Changes()\n    begin\n        Base := NumberSequence.Current('CLS1', false);\n        Commit();\n        if NumberSequence.Next('CLS1', false) = 0 then;\n    end;\n\n    [Test]\n    procedure T2_Reads()\n    begin\n        if NumberSequence.Current('CLS1', false) <> Base + 1 then\n            Error('current %1, base %2', NumberSequence.Current('CLS1', false), Base);\n    end;\n}\n",
    );
    let list = d.path().join("DisabledTests");
    write(
        &list.join("SeqParity"),
        "a.json",
        r#"[{"codeunitId":50731,"codeunitName":"Seq Parity","method":"T0_Disabled"}]"#,
    );
    let o = alrunner(&[
        "test",
        dir.to_str().unwrap(),
        "--no-download",
        "--output-json",
        "--isolation",
        "test",
        "--bc-version",
        "28.5.0.0",
        "--disabled-tests",
        list.to_str().unwrap(),
        "--parity",
    ]);
    let doc = json_of(&o);
    assert!(!doc.to_string().contains("T0_Disabled"), "{doc}");
    let reads = row(&doc, "Codeunit50731.T2_Reads");
    assert_eq!(
        (&reads["status"], &reads["notRun"]),
        (&"error".into(), &true.into()),
        "{doc}"
    );
    assert!(
        reads["message"]
            .as_str()
            .unwrap()
            .contains("changed number sequence 'CLS1' that existed before it"),
        "{doc}"
    );
}

/// No count and no order of the draws beside a trapped error changes what the later tests read: corpus PR 2379
/// (SqBesideShapesFunction.al, "LT SQBS L1 C" to "L4 F": two Ranges, a Next first, two Nexts, a Range of 2) and corpus PR 2437
/// (SqReportsAndDrawsFunction.al, "LT SQBR T1 C" to "T8 F", a Range alone among them; SqSendFormsFunction.al, "LT SQSF X1 C" to
/// "X2 F": a Commit() before each of two Nexts, then an asserterror or a guarded run that fails). A trap beside a Next with no
/// Commit() before it is read through `runner-function-next-kept`, without the trapped-error id (review of PR 10908, round 1, MED
/// 1 and MED 2).
#[test]
fn a_trap_beside_any_draws_is_served() {
    const APP: &str = r#"codeunit 50708 "TK Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var
        Name: Text;
    begin
        foreach Name in 'TK1|TK2|TK3|TK4|TK5|TK6'.Split('|') do begin
            NumberSequence.Insert(Name, 100, 1);
            if NumberSequence.Next(Name) = 0 then;
        end;
    end;
}
codeunit 50709 "TK Next Only"
{
    Subtype = Test;
    [Test] procedure A_Empty() begin end;
    [Test] procedure B_Draws() begin if NumberSequence.Next('TK1') = 0 then; asserterror Error('on purpose'); end;
    [Test] procedure C_Reads() begin if NumberSequence.Current('TK1') <> 101 then Error('current'); end;
}
codeunit 50710 "TK Range Only"
{
    Subtype = Test;
    [Test] procedure A_Empty() begin end;
    [Test] procedure B_Draws() begin if NumberSequence.Range('TK2', 3) = 0 then; asserterror Error('on purpose'); end;
    [Test] procedure C_Reads() begin if NumberSequence.Current('TK2') <> 103 then Error('current'); end;
}
codeunit 50711 "TK Both"
{
    Subtype = Test;
    [Test] procedure A_Empty() begin end;
    [Test] procedure B_Draws()
    begin
        if NumberSequence.Range('TK3', 3) = 0 then;
        if NumberSequence.Next('TK3') = 0 then;
        asserterror Error('on purpose');
    end;
    [Test] procedure C_Reads() begin if NumberSequence.Current('TK3') <> 104 then Error('current'); end;
}
codeunit 50728 "TK Range Of Two"
{
    Subtype = Test;
    [Test] procedure A_Empty() begin end;
    [Test] procedure B_Draws()
    begin
        if NumberSequence.Range('TK4', 2) = 0 then;
        if NumberSequence.Next('TK4') = 0 then;
        asserterror Error('on purpose');
    end;
    [Test] procedure C_Reads() begin if NumberSequence.Current('TK4') <> 103 then Error('current'); end;
}
codeunit 50729 "TK Commits And Nexts"
{
    Subtype = Test;
    [Test] procedure A_Empty() begin end;
    [Test] procedure B_Draws()
    begin
        Commit();
        if NumberSequence.Next('TK5') = 0 then;
        Commit();
        if NumberSequence.Next('TK5') = 0 then;
        asserterror Error('on purpose');
    end;
    [Test] procedure C_Reads() begin if NumberSequence.Current('TK5') <> 102 then Error('current'); end;
}
codeunit 50730 "TK Failing Run"
{
    trigger OnRun()
    begin
        Error('on purpose');
    end;
}
codeunit 50731 "TK Commits And Failed Run"
{
    Subtype = Test;
    [Test] procedure A_Empty() begin end;
    [Test] procedure B_Draws()
    begin
        Commit();
        if NumberSequence.Next('TK6') = 0 then;
        Commit();
        if NumberSequence.Next('TK6') = 0 then;
        if Codeunit.Run(Codeunit::"TK Failing Run") then Error('the run did not fail');
    end;
    [Test] procedure C_Reads() begin if NumberSequence.Current('TK6') <> 102 then Error('current'); end;
}
"#;
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("trap-kinds");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000010909", "TrapKinds", &[]),
    );
    write(&dir, "src/Tests.al", APP);
    let junit = dir.join("out.xml");
    for bc in ["27.5.0.0", "28.5.0.0", "29.0.0.0"] {
        let o = alrunner(&[
            "test",
            dir.to_str().unwrap(),
            "--no-download",
            "--output-json",
            "--isolation",
            "test",
            "--bc-version",
            bc,
            "--junit",
            junit.to_str().unwrap(),
        ]);
        let doc = json_of(&o);
        let xml = std::fs::read_to_string(&junit).unwrap();
        let next_only = xml
            .lines()
            .find(|l| l.contains("<testcase classname=\"TK Next Only\" name=\"C_Reads\""))
            .unwrap_or_default();
        assert!(
            next_only.contains("runner-function-next-kept") && !next_only.contains("trapped-error"),
            "{bc}: {next_only}"
        );
        assert_eq!(row(&doc, "Codeunit50709.C_Reads")["status"], "pass", "{bc}: {doc}");
        for codeunit in [50710, 50711, 50728, 50729, 50731] {
            let read = row(&doc, &format!("Codeunit{codeunit}.C_Reads"));
            assert_eq!(
                (&read["status"], &read["flagged"]),
                (&"pass".into(), &true.into()),
                "{bc} {codeunit}: {doc}"
            );
        }
    }
}

/// An asserterror inside a Codeunit.Run undoes no number either (corpus PR 3133, SqReportLevelsFunction.al, "LT SQRL L10 F").
#[test]
fn an_asserterror_inside_a_run_undoes_no_number() {
    const APP: &str = r#"codeunit 50712 "TR Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    begin
        NumberSequence.Insert('TR1', 100, 1);
        if NumberSequence.Next('TR1') = 0 then;
    end;
}
codeunit 50713 "TR Trapping Run"
{
    trigger OnRun()
    begin
        asserterror Error('on purpose');
    end;
}
codeunit 50714 "TR Trap In Run"
{
    Subtype = Test;
    [Test] procedure A_Empty() begin end;
    [Test] procedure B_Draws()
    begin
        if NumberSequence.Range('TR1', 3) = 0 then;
        if NumberSequence.Next('TR1') = 0 then;
        if not Codeunit.Run(Codeunit::"TR Trapping Run") then Error('the run failed');
    end;
    [Test] procedure C_Reads() begin if NumberSequence.Current('TR1') <> 104 then Error('current'); end;
}
"#;
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("trap-in-run");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000010910", "TrapInRun", &[]),
    );
    write(&dir, "src/Tests.al", APP);
    for bc in ["27.5.0.0", "28.5.0.0", "29.0.0.0"] {
        let o = alrunner(&[
            "test",
            dir.to_str().unwrap(),
            "--no-download",
            "--output-json",
            "--isolation",
            "test",
            "--bc-version",
            bc,
        ]);
        let doc = json_of(&o);
        assert_eq!(row(&doc, "Codeunit50714.B_Draws")["status"], "pass", "{bc}: {doc}");
        assert_eq!(row(&doc, "Codeunit50714.C_Reads")["status"], "pass", "{bc}: {doc}");
    }
}

/// Issue 9941 (review round 1): an excluded test does not run. Under `--isolation test` (a runner with TestIsolation =
/// Function) the NumberSequence and IsolatedStorage log of a codeunit is kept only when the tests that run are its
/// `[Test]` methods in declaration order from the first one, none left out between them (al-testrun `run.rs`
/// `runs_from_the_first_test`), as with `--run-selected-only` and `--parity`. So an excluded test that is not the last one
/// turns the log off for the whole codeunit, and the read in test b of the E1 cell of corpus PR 1624 (assumption
/// `runner-function-storage`) is not run. Main ran the excluded test and served the read (flagged), from a run of a
/// program BC does not run; no cell measures a codeunit with a test left out. Without the exclusion it is still served.
#[test]
fn an_excluded_later_test_refuses_a_runner_function_sequence_read() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("seq");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000009945", "SeqExcluded", &[]),
    );
    write(
        &dir,
        "src/Tests.al",
        "codeunit 50740 \"Seq Install\"\n{\n    Subtype = Install;\n\n    trigger OnInstallAppPerCompany()\n    begin\n        NumberSequence.Insert('CLS1', 100, 1, false);\n        if NumberSequence.Next('CLS1', false) = 0 then;\n    end;\n}\n\n\
         codeunit 50741 \"Seq Excluded\"\n{\n    Subtype = Test;\n\n    var\n        Base: BigInteger;\n\n    [Test]\n    procedure T1_Changes()\n    begin\n        Base := NumberSequence.Current('CLS1', false);\n        Commit();\n        if NumberSequence.Next('CLS1', false) = 0 then;\n    end;\n\n    [Test]\n    procedure T2_Reads()\n    begin\n        if NumberSequence.Current('CLS1', false) <> Base + 1 then\n            Error('current %1, base %2', NumberSequence.Current('CLS1', false), Base);\n    end;\n\n    [Test]\n    procedure T3_Excluded()\n    begin\n    end;\n\n    [Test]\n    procedure T4_Other()\n    begin\n    end;\n}\n",
    );
    let run = |extra: &[&str]| {
        let mut args = vec![
            "test",
            dir.to_str().unwrap(),
            "--no-download",
            "--output-json",
            "--isolation",
            "test",
            "--bc-version",
            "28.5.0.0",
        ];
        args.extend_from_slice(extra);
        json_of(&alrunner(&args))
    };
    let doc = run(&[]);
    let served = row(&doc, "Codeunit50741.T2_Reads");
    assert_eq!(
        (&served["status"], &served["flagged"]),
        (&"pass".into(), &true.into()),
        "{doc}"
    );
    let doc = run(&["--exclude-test-exact", "Codeunit50741.T3_Excluded"]);
    assert!(!doc.to_string().contains("T3_Excluded"), "{doc}");
    let reads = row(&doc, "Codeunit50741.T2_Reads");
    assert_eq!(
        (&reads["status"], &reads["notRun"]),
        (&"error".into(), &true.into()),
        "{doc}"
    );
    assert!(
        reads["message"]
            .as_str()
            .unwrap()
            .contains("changed number sequence 'CLS1' that existed before it"),
        "{doc}"
    );
}

/// Issue 6133 (finding 3): `AL_PROFILE` writes its file when the run ends, also for a run shorter than the profiler's
/// periodic write (5 s), such as one test with `--run-selected-only`.
#[test]
fn al_profile_writes_its_file_at_the_end_of_a_short_run() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("prof");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000006133", "Prof", &[]),
    );
    write(
        &dir,
        "src/Tests.al",
        "codeunit 50682 \"Prof Tests\"\n{\n    Subtype = Test;\n\n    [Test]\n    procedure Loop()\n    var\n        i: Integer;\n        n: Integer;\n    begin\n        for i := 1 to 20000 do\n            n += i;\n    end;\n}\n",
    );
    let file = d.path().join("profile.txt");
    let o = Command::new(env!("CARGO_BIN_EXE_al-runner"))
        .args([
            "test",
            dir.to_str().unwrap(),
            "--no-download",
            "--test-exact",
            "Codeunit50682.Loop",
            "--run-selected-only",
        ])
        .env("AL_CHECK_THREADS", "2")
        .env("AL_LOWER_THREADS", "2")
        .env("AL_TEST_THREADS", "2")
        .env("ALRUNNER_NO_PATH_NOTE", "1")
        .env("AL_PROFILE", &file)
        .env("AL_PROFILE_US", "50")
        .output()
        .unwrap();
    assert_eq!(code(&o), 0, "{}", text(&o));
    let profile = std::fs::read_to_string(&file).unwrap_or_default();
    assert!(profile.starts_with("samples "), "no profile written: {profile:?}");
}

/// Issue 6924: the profile file splits the self samples by statement (file and line) and lists the record operations
/// per routine, so the time inside FindLast or Insert is no longer only self time of the calling routine.
#[test]
fn al_profile_names_the_statement_and_builtin_of_a_sample() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("prof");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000006924", "Prof", &[]),
    );
    write(
        &dir,
        "src/Tests.al",
        "table 50683 \"Prof Row\"\n{\n    fields\n    {\n        field(1; Id; Integer) { }\n        field(2; Grp; Integer) { }\n    }\n    keys\n    {\n        key(PK; Id) { }\n        key(G; Grp, Id) { }\n    }\n}\n\ncodeunit 50684 \"Prof Tests\"\n{\n    Subtype = Test;\n\n    [Test]\n    procedure Loop()\n    var\n        r: Record \"Prof Row\" temporary;\n        i: Integer;\n    begin\n        for i := 1 to 3000 do begin\n            r.Id := i;\n            r.Grp := i mod 7;\n            r.Insert();\n        end;\n        r.SetCurrentKey(Grp, Id);\n        for i := 1 to 3000 do begin\n            r.SetRange(Grp, i mod 7);\n            r.FindLast();\n        end;\n    end;\n}\n",
    );
    let file = d.path().join("profile.txt");
    let o = Command::new(env!("CARGO_BIN_EXE_al-runner"))
        .args([
            "test",
            dir.to_str().unwrap(),
            "--no-download",
            "--test-exact",
            "Codeunit50684.Loop",
            "--run-selected-only",
        ])
        .env("AL_CHECK_THREADS", "2")
        .env("AL_LOWER_THREADS", "2")
        .env("AL_TEST_THREADS", "2")
        .env("ALRUNNER_NO_PATH_NOTE", "1")
        .env("AL_PROFILE", &file)
        .env("AL_PROFILE_US", "20")
        .output()
        .unwrap();
    assert_eq!(code(&o), 0, "{}", text(&o));
    let profile = std::fs::read_to_string(&file).unwrap_or_default();
    let section = profile.split("\nby statement").nth(1).unwrap_or_default();
    assert!(section.contains("Tests.al:"), "no statement lines: {profile}");
    // The record operations are counted per routine (exactly, not only when a sample landed in them).
    assert!(
        profile.contains("FindLast \"Prof Row\" (temporary)") && profile.contains("Insert \"Prof Row\" (temporary)"),
        "no record operations named: {profile}"
    );
}

/// ADR-074: `--isolation required` follows the TestRunnerHub of the bc-linux driver; BcContainerHelper has no hub, so the
/// two together are an error before anything runs.
#[test]
fn isolation_required_with_the_bccontainerhelper_driver_is_an_error() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("driver");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000007817", "Driver", &[]),
    );
    write(
        &dir,
        "src/Tests.al",
        "codeunit 50690 \"Driver Tests\" { Subtype = Test; [Test] procedure T() begin end; }\n",
    );
    let a = dir.to_str().unwrap();
    let o = alrunner(&[
        "test",
        a,
        "--no-download",
        "--test-driver",
        "bccontainerhelper",
        "--isolation",
        "required",
    ]);
    assert_ne!(code(&o), 0, "{}", text(&o));
    assert!(
        text(&o).contains("--test-driver bccontainerhelper has no hub"),
        "{}",
        text(&o)
    );
    let o = alrunner(&["test", a, "--no-download", "--test-driver", "bccontainerhelper"]);
    assert_eq!(code(&o), 0, "{}", text(&o));
}

/// Corpus PR 1749 (assumption `runner-function-no-commit`) measured its cells on BC 28.4 and 29 alone: N1, one Next on a
/// sequence of every company with no Commit() in test a, which the next test reads kept. BC 27 inherits the answer of 28
/// and BC 30 that of 29 (al-version `runner_function_no_commit_measured`): the reader is a flagged pass (main refused the read
/// there), and the test that changed the sequence is not flagged.
#[test]
fn an_unmeasured_major_inherits_the_no_commit_runner_cells_flagged() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("seq");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000009886", "Seq", &[]),
    );
    write(
        &dir,
        "src/Tests.al",
        "codeunit 50693 \"Seq Install\"\n{\n    Subtype = Install;\n\n    trigger OnInstallAppPerCompany()\n    begin\n        NumberSequence.Insert('NC1', 100, 1, false);\n        if NumberSequence.Next('NC1', false) = 0 then;\n    end;\n}\n\n\
         codeunit 50694 \"Seq No Commit\"\n{\n    Subtype = Test;\n\n    var\n        Base: BigInteger;\n\n    [Test]\n    procedure T1_Next()\n    begin\n        Base := NumberSequence.Current('NC1', false);\n        if NumberSequence.Next('NC1', false) = 0 then;\n    end;\n\n    [Test]\n    procedure T2_Reads()\n    begin\n        if NumberSequence.Current('NC1', false) <> Base + 1 then\n            Error('current %1, base %2', NumberSequence.Current('NC1', false), Base);\n    end;\n}\n",
    );
    for bc in ["27.5.0.0", "30.0.0.0"] {
        let o = alrunner(&[
            "test",
            dir.to_str().unwrap(),
            "--no-download",
            "--output-json",
            "--isolation",
            "test",
            "--bc-version",
            bc,
        ]);
        let doc = json_of(&o);
        let read = row(&doc, "Codeunit50694.T2_Reads");
        assert_eq!(
            (&read["status"], &read["flagged"]),
            (&"pass".into(), &true.into()),
            "{bc}: {doc}"
        );
        // The mark is the reader's: the test that changed the sequence does not read the inherited answer.
        assert_ne!(row(&doc, "Codeunit50694.T1_Next")["flagged"], true, "{bc}: {doc}");
    }
}

/// Two test codeunits for [`a_range_and_a_commit_before_a_next_are_kept_for_every_later_test`]: `SR1` is of every company,
/// `SR2` of the company. Test A draws, B and C each read Current and take one Next.
const RANGE_COMMIT_APP: &str = r#"codeunit 50670 "SR Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    begin
        NumberSequence.Insert('SR1', 100, 1, false);
        NumberSequence.Insert('SR2', 100, 1);
        if NumberSequence.Next('SR1', false) + NumberSequence.Next('SR2') = 0 then;
    end;
}
codeunit 50671 "SR Range"
{
    Subtype = Test;
    var Base: BigInteger;
    local procedure ReadThenNext(Expected: BigInteger)
    begin
        if NumberSequence.Current('SR1', false) <> Base + Expected then
            Error('current %1, base %2', NumberSequence.Current('SR1', false), Base);
        if NumberSequence.Next('SR1', false) = 0 then;
    end;
    [Test] procedure A_Range()
    begin
        Base := NumberSequence.Current('SR1', false);
        if NumberSequence.Range('SR1', 3, false) = 0 then;
    end;
    [Test] procedure B_Reads() begin ReadThenNext(3); end;
    [Test] procedure C_Reads() begin ReadThenNext(4); end;
}
codeunit 50672 "SR Commit Next"
{
    Subtype = Test;
    var Base: BigInteger;
    local procedure ReadThenNext(Expected: BigInteger)
    begin
        if NumberSequence.Current('SR2') <> Base + Expected then
            Error('current %1, base %2', NumberSequence.Current('SR2'), Base);
        if NumberSequence.Next('SR2') = 0 then;
    end;
    [Test] procedure A_CommitNextCommitNext()
    begin
        Base := NumberSequence.Current('SR2');
        Commit();
        if NumberSequence.Next('SR2') = 0 then;
        Commit();
        if NumberSequence.Next('SR2') = 0 then;
    end;
    [Test] procedure B_Reads() begin ReadThenNext(2); end;
    [Test] procedure C_Reads() begin ReadThenNext(3); end;
}
"#;

/// Corpus PR 2260 (assumption `runner-function-range-commit`, SqRangeCommitFunction.al "LT SQRC R1 F" and "LT SQRC P4 C"): a
/// test's Range, and its Nexts after and between `Commit()` statements, are kept for every later test on BC 27, 28 and 29, and
/// on a later major, which inherits the answer of 29
/// (flagged `version-inherits-nearest-measured`).
#[test]
fn a_range_and_a_commit_before_a_next_are_kept_for_every_later_test() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("range");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000010628", "Range", &[]),
    );
    write(&dir, "src/Tests.al", RANGE_COMMIT_APP);
    let junit = dir.join("out.xml");
    for bc in ["27.5.0.0", "28.5.0.0", "29.0.0.0", "30.0.0.0"] {
        let o = alrunner(&[
            "test",
            dir.to_str().unwrap(),
            "--no-download",
            "--output-json",
            "--isolation",
            "test",
            "--bc-version",
            bc,
            "--junit",
            junit.to_str().unwrap(),
        ]);
        let doc = json_of(&o);
        for reader in [
            "Codeunit50671.B_Reads",
            "Codeunit50671.C_Reads",
            "Codeunit50672.B_Reads",
            "Codeunit50672.C_Reads",
        ] {
            let read = row(&doc, reader);
            assert_eq!(read["status"], "pass", "{bc} {reader}: {doc}");
            assert_eq!(read["flagged"], true, "{bc} {reader}: {doc}");
        }
        let inherits = std::fs::read_to_string(&junit)
            .unwrap()
            .contains("version-inherits-nearest-measured");
        assert_eq!(inherits, bc.starts_with("30."), "{bc}");
        for draws in ["Codeunit50671.A_Range", "Codeunit50672.A_CommitNextCommitNext"] {
            assert_eq!(row(&doc, draws)["status"], "pass", "{bc} {draws}: {doc}");
            assert_ne!(row(&doc, draws)["flagged"], true, "{bc} {draws}: {doc}");
        }
    }
}

/// The first-test cells R1 of corpus PR 1749 and E2 of corpus PR 1624 (one `Commit()`, then one `Range` or `Next`) keep their own
/// assumption for the next test, as on main. The test after it reads the numbers on `runner-function-range-commit`, measured on
/// BC 27, 28 and 29 by corpus PR 2260 ("LT SQRC R3 F", "LT SQRC K3 C") and corpus PR 2286 ("LT SQRS C1 F").
#[test]
fn the_first_test_cells_keep_their_assumption_for_the_next_test_and_the_new_one_serves_the_rest() {
    const APP: &str = r#"codeunit 50673 "SF Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    begin
        NumberSequence.Insert('SF1', 100, 1, false);
        NumberSequence.Insert('SF2', 100, 1);
        if NumberSequence.Next('SF1', false) + NumberSequence.Next('SF2') = 0 then;
    end;
}
codeunit 50674 "SF Range"
{
    Subtype = Test;
    local procedure Expect(Expected: BigInteger)
    begin
        if NumberSequence.Current('SF1', false) <> Expected then Error('current %1', NumberSequence.Current('SF1', false));
    end;
    [Test] procedure A_Draws() begin Commit(); if NumberSequence.Range('SF1', 3, false) = 0 then; end;
    [Test] procedure B_Reads() begin Expect(103); end;
    [Test] procedure C_Reads() begin Expect(103); end;
}
codeunit 50675 "SF Next"
{
    Subtype = Test;
    local procedure Expect(Expected: BigInteger)
    begin
        if NumberSequence.Current('SF2') <> Expected then Error('current %1', NumberSequence.Current('SF2'));
    end;
    [Test] procedure A_Draws() begin Commit(); if NumberSequence.Next('SF2') = 0 then; end;
    [Test] procedure B_Reads() begin Expect(101); end;
    [Test] procedure C_Reads() begin Expect(101); end;
}
"#;
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("first");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000010827", "First", &[]),
    );
    write(&dir, "src/Tests.al", APP);
    let junit = dir.join("out.xml");
    for bc in ["27.5.0.0", "28.5.0.0", "29.0.0.0"] {
        let o = alrunner(&[
            "test",
            dir.to_str().unwrap(),
            "--no-download",
            "--output-json",
            "--isolation",
            "test",
            "--bc-version",
            bc,
            "--junit",
            junit.to_str().unwrap(),
        ]);
        let doc = json_of(&o);
        let xml = std::fs::read_to_string(&junit).unwrap();
        for (codeunit, class, id) in [
            (50674, "SF Range", "runner-function-no-commit"),
            (50675, "SF Next", "runner-function-storage"),
        ] {
            let ids = |test: &str| {
                let case = format!("<testcase classname=\"{class}\" name=\"{test}\"");
                xml.lines().find(|l| l.contains(&case)).unwrap_or_default()
            };
            let (next, after) = (ids("B_Reads"), ids("C_Reads"));
            assert!(next.contains(id) && !next.contains("range-commit"), "{bc}: {next}");
            assert!(after.contains("runner-function-range-commit"), "{bc}: {after}");
            assert!(
                !after.contains(id) && !after.contains("version-inherits"),
                "{bc}: {after}"
            );
            let read = row(&doc, &format!("Codeunit{codeunit}.C_Reads"));
            assert_eq!(read["status"], "pass", "{bc} {codeunit}: {doc}");
        }
    }
}

/// A first-test cell (E2 of corpus PR 1624: one `Commit()`, then `Next`) with a guarded Codeunit.Run in the same test: the cell has
/// no run, so its reader in the next test carries `runner-function-codeunit-run` (corpus PR 2341) beside the cell's own
/// assumption, and the test after it carries it alone (review of PR 10901, round 1).
#[test]
fn a_run_beside_a_first_test_cell_marks_the_next_reader_too() {
    const APP: &str = r#"codeunit 50676 "SR Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    begin
        NumberSequence.Insert('SR2', 100, 1);
        if NumberSequence.Next('SR2') = 0 then;
    end;
}
codeunit 50677 "SR Reader"
{
    trigger OnRun()
    begin
        if NumberSequence.Current('SR2') = 0 then;
    end;
}
codeunit 50678 "SR Next Run"
{
    Subtype = Test;
    local procedure Expect(Expected: BigInteger)
    begin
        if NumberSequence.Current('SR2') <> Expected then Error('current %1', NumberSequence.Current('SR2'));
    end;
    [Test] procedure A_Draws() begin Commit(); if NumberSequence.Next('SR2') = 0 then; if Codeunit.Run(Codeunit::"SR Reader") then; end;
    [Test] procedure B_Reads() begin Expect(101); end;
    [Test] procedure C_Reads() begin Expect(101); end;
}
"#;
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("first-run");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000010901", "FirstRun", &[]),
    );
    write(&dir, "src/Tests.al", APP);
    let junit = dir.join("out.xml");
    for bc in ["27.5.0.0", "28.5.0.0", "29.0.0.0"] {
        let o = alrunner(&[
            "test",
            dir.to_str().unwrap(),
            "--no-download",
            "--output-json",
            "--isolation",
            "test",
            "--bc-version",
            bc,
            "--junit",
            junit.to_str().unwrap(),
        ]);
        let doc = json_of(&o);
        let xml = std::fs::read_to_string(&junit).unwrap();
        let ids = |test: &str| {
            let case = format!("<testcase classname=\"SR Next Run\" name=\"{test}\"");
            xml.lines().find(|l| l.contains(&case)).unwrap_or_default()
        };
        let (next, after) = (ids("B_Reads"), ids("C_Reads"));
        assert!(
            next.contains("runner-function-storage") && next.contains("runner-function-codeunit-run"),
            "{bc}: {next}"
        );
        assert!(
            after.contains("runner-function-codeunit-run") && !after.contains("runner-function-storage"),
            "{bc}: {after}"
        );
        for reader in ["B_Reads", "C_Reads"] {
            let read = row(&doc, &format!("Codeunit50678.{reader}"));
            assert_eq!(read["status"], "pass", "{bc} {reader}: {doc}");
        }
    }
}

/// A test between the draws and a read that only reads and then fails keeps what `runner-function-range-commit` serves
/// (corpus PR 2379, SqBesideShapesFunction.al, "LT SQBS M1 C" and "M1 F"). One that runs a step no cell has (a page) ends it, and
/// the later read keeps main's refusal (review of PR 10908, round 1, MED 3). One that fails without a read keeps the
/// draws (corpus PR 3105, SqFailedTestFunction.al, "LT SQFT H1 C"), and so does one that also inserted a row (corpus PR 3133,
/// SqFailedTestStepsFunction.al, "LT SQFN N13 F").
#[test]
fn a_failed_test_between_the_draws_and_a_read_keeps_them_and_a_page_test_ends_them() {
    const APP: &str = r#"codeunit 50703 "MB Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var
        Name: Text;
    begin
        foreach Name in 'MB1|MB2|MB3|MB4|MB5'.Split('|') do begin
            NumberSequence.Insert(Name, 100, 1);
            if NumberSequence.Next(Name) = 0 then;
        end;
    end;
}
page 50704 "MB Page"
{
    PageType = Card;
}
codeunit 50705 "MB Failed Between"
{
    Subtype = Test;
    [Test] procedure A_Empty() begin end;
    [Test] procedure B_Draws() begin if NumberSequence.Range('MB1', 3) = 0 then; end;
    [Test] procedure C_Fails() begin if NumberSequence.Current('MB1') = 0 then; Error('on purpose'); end;
    [Test] procedure D_Reads() begin if NumberSequence.Current('MB1') <> 103 then Error('current'); end;
}
codeunit 50706 "MB Page Between"
{
    Subtype = Test;
    [Test] procedure A_Empty() begin end;
    [Test] procedure B_Draws() begin if NumberSequence.Range('MB2', 3) = 0 then; end;
    [Test] procedure C_Page()
    var
        P: TestPage "MB Page";
    begin
        P.OpenView();
        P.Close();
    end;
    [Test] procedure D_Reads() begin if NumberSequence.Current('MB2') <> 103 then Error('current'); end;
}
codeunit 50707 "MB Read Between"
{
    Subtype = Test;
    [Test] procedure A_Empty() begin end;
    [Test] procedure B_Draws() begin if NumberSequence.Range('MB3', 3) = 0 then; end;
    [Test] procedure C_Reads() begin if NumberSequence.Current('MB3') <> 103 then Error('current'); end;
    [Test] procedure D_Reads() begin if NumberSequence.Current('MB3') <> 103 then Error('current'); end;
}
table 50708 "MB Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
}
codeunit 50709 "MB Error Between"
{
    Subtype = Test;
    [Test] procedure A_Empty() begin end;
    [Test] procedure B_Draws() begin if NumberSequence.Range('MB4', 3) = 0 then; end;
    [Test] procedure C_Fails() begin Error('on purpose'); end;
    [Test] procedure D_Reads() begin if NumberSequence.Current('MB4') <> 103 then Error('current'); end;
}
codeunit 50710 "MB Row Between"
{
    Subtype = Test;
    [Test] procedure A_Empty() begin end;
    [Test] procedure B_Draws() begin if NumberSequence.Range('MB5', 3) = 0 then; end;
    [Test] procedure C_Fails()
    var
        Row: Record "MB Row";
    begin
        if NumberSequence.Current('MB5') = 0 then;
        Row.Insert(false);
        Error('on purpose');
    end;
    [Test] procedure D_Reads() begin if NumberSequence.Current('MB5') <> 103 then Error('current'); end;
}
"#;
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("between");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000010908", "Between", &[]),
    );
    write(&dir, "src/Tests.al", APP);
    for bc in ["27.5.0.0", "28.5.0.0", "29.0.0.0"] {
        let o = alrunner(&[
            "test",
            dir.to_str().unwrap(),
            "--no-download",
            "--output-json",
            "--isolation",
            "test",
            "--bc-version",
            bc,
        ]);
        let doc = json_of(&o);
        assert_eq!(row(&doc, "Codeunit50705.C_Fails")["status"], "fail", "{bc}: {doc}");
        let read = row(&doc, "Codeunit50705.D_Reads");
        assert_eq!(
            (&read["status"], &read["flagged"]),
            (&"pass".into(), &true.into()),
            "{bc}: {doc}"
        );
        assert_eq!(row(&doc, "Codeunit50706.D_Reads")["status"], "error", "{bc}: {doc}");
        for test in ["Codeunit50709", "Codeunit50710"] {
            assert_eq!(
                row(&doc, &format!("{test}.C_Fails"))["status"],
                "fail",
                "{bc} {test}: {doc}"
            );
            assert_eq!(
                row(&doc, &format!("{test}.D_Reads"))["status"],
                "pass",
                "{bc} {test}: {doc}"
            );
        }
        for reader in ["C_Reads", "D_Reads"] {
            let read = row(&doc, &format!("Codeunit50707.{reader}"));
            assert_eq!(read["status"], "pass", "{bc} {reader}: {doc}");
        }
    }
}

/// The same for a sequence that `runner-function-codeunit-run` serves (a Codeunit.Run beside the Range): the failed test keeps
/// it (corpus PR 2379, "LT SQBS M1 C"), and no cell has a page there, so main's answer stays, a flagged pass.
#[test]
fn a_failed_or_page_test_after_a_run_beside_the_draws_keeps_mains_flagged_pass() {
    const APP: &str = r#"codeunit 50713 "MR Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var
        Name: Text;
    begin
        foreach Name in 'MR1|MR2|MR3'.Split('|') do begin
            NumberSequence.Insert(Name, 100, 1);
            if NumberSequence.Next(Name) = 0 then;
        end;
    end;
}
codeunit 50714 "MR Quiet Run"
{
    trigger OnRun()
    begin
    end;
}
page 50715 "MR Page"
{
    PageType = Card;
}
codeunit 50716 "MR Failed Between"
{
    Subtype = Test;
    [Test] procedure A_Empty() begin end;
    [Test] procedure B_Draws() begin Codeunit.Run(Codeunit::"MR Quiet Run"); if NumberSequence.Range('MR1', 3) = 0 then; end;
    [Test] procedure C_Fails() begin if NumberSequence.Current('MR1') = 0 then; Error('on purpose'); end;
    [Test] procedure D_Reads() begin if NumberSequence.Current('MR1') <> 103 then Error('current'); end;
}
codeunit 50717 "MR Page Between"
{
    Subtype = Test;
    [Test] procedure A_Empty() begin end;
    [Test] procedure B_Draws() begin Codeunit.Run(Codeunit::"MR Quiet Run"); if NumberSequence.Range('MR2', 3) = 0 then; end;
    [Test] procedure C_Page()
    var
        P: TestPage "MR Page";
    begin
        P.OpenView();
        P.Close();
    end;
    [Test] procedure D_Reads() begin if NumberSequence.Current('MR2') <> 103 then Error('current'); end;
}
codeunit 50718 "MR Read Between"
{
    Subtype = Test;
    [Test] procedure A_Empty() begin end;
    [Test] procedure B_Draws() begin Codeunit.Run(Codeunit::"MR Quiet Run"); if NumberSequence.Range('MR3', 3) = 0 then; end;
    [Test] procedure C_Reads() begin if NumberSequence.Current('MR3') <> 103 then Error('current'); end;
    [Test] procedure D_Reads() begin if NumberSequence.Current('MR3') <> 103 then Error('current'); end;
}
"#;
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("run-between");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000010913", "RunBetween", &[]),
    );
    write(&dir, "src/Tests.al", APP);
    for bc in ["27.5.0.0", "28.5.0.0", "29.0.0.0"] {
        let o = alrunner(&[
            "test",
            dir.to_str().unwrap(),
            "--no-download",
            "--output-json",
            "--isolation",
            "test",
            "--bc-version",
            bc,
        ]);
        let doc = json_of(&o);
        assert_eq!(row(&doc, "Codeunit50716.C_Fails")["status"], "fail", "{bc}: {doc}");
        for reader in ["Codeunit50716.D_Reads", "Codeunit50717.D_Reads"] {
            let read = row(&doc, reader);
            assert_eq!(
                (&read["status"], &read["flagged"]),
                (&"pass".into(), &true.into()),
                "{bc} {reader}: {doc}"
            );
        }
        for reader in ["C_Reads", "D_Reads"] {
            let read = row(&doc, &format!("Codeunit50718.{reader}"));
            assert_eq!(read["status"], "pass", "{bc} {reader}: {doc}");
        }
    }
}

/// A sequence that `runner-function-trapped-error` serves (Range(3), Next and an asserterror in the drawing test, as A2 of
/// corpus PR 2342), with a test between the draws and the read that fails (corpus PR 2379, "LT SQBS M4 F") or opens a TestPage (no
/// cell: a TestPage does not open in the session the probe runs in; main's answer, a flagged pass).
#[test]
fn a_failed_or_page_test_after_a_trap_beside_the_draws_keeps_mains_flagged_pass() {
    const APP: &str = r#"codeunit 50719 "MT Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var
        Name: Text;
    begin
        foreach Name in 'MT1|MT2|MT3'.Split('|') do begin
            NumberSequence.Insert(Name, 100, 1);
            if NumberSequence.Next(Name) = 0 then;
        end;
    end;
}
page 50720 "MT Page"
{
    PageType = Card;
}
codeunit 50721 "MT Failed Between"
{
    Subtype = Test;
    [Test] procedure A_Empty() begin end;
    [Test] procedure B_Draws()
    begin
        if NumberSequence.Range('MT1', 3) = 0 then;
        if NumberSequence.Next('MT1') = 0 then;
        asserterror Error('trap');
    end;
    [Test] procedure C_Fails() begin if NumberSequence.Current('MT1') = 0 then; Error('on purpose'); end;
    [Test] procedure D_Reads() begin if NumberSequence.Current('MT1') <> 104 then Error('current'); end;
}
codeunit 50722 "MT Page Between"
{
    Subtype = Test;
    [Test] procedure A_Empty() begin end;
    [Test] procedure B_Draws()
    begin
        if NumberSequence.Range('MT2', 3) = 0 then;
        if NumberSequence.Next('MT2') = 0 then;
        asserterror Error('trap');
    end;
    [Test] procedure C_Page()
    var
        P: TestPage "MT Page";
    begin
        P.OpenView();
        P.Close();
    end;
    [Test] procedure D_Reads() begin if NumberSequence.Current('MT2') <> 104 then Error('current'); end;
}
codeunit 50723 "MT Read Between"
{
    Subtype = Test;
    [Test] procedure A_Empty() begin end;
    [Test] procedure B_Draws()
    begin
        if NumberSequence.Range('MT3', 3) = 0 then;
        if NumberSequence.Next('MT3') = 0 then;
        asserterror Error('trap');
    end;
    [Test] procedure C_Reads() begin if NumberSequence.Current('MT3') <> 104 then Error('current'); end;
    [Test] procedure D_Reads() begin if NumberSequence.Current('MT3') <> 104 then Error('current'); end;
}
"#;
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("trap-between");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000010949", "TrapBetween", &[]),
    );
    write(&dir, "src/Tests.al", APP);
    for bc in ["27.5.0.0", "28.5.0.0", "29.0.0.0"] {
        let o = alrunner(&[
            "test",
            dir.to_str().unwrap(),
            "--no-download",
            "--output-json",
            "--isolation",
            "test",
            "--bc-version",
            bc,
        ]);
        let doc = json_of(&o);
        assert_eq!(row(&doc, "Codeunit50721.C_Fails")["status"], "fail", "{bc}: {doc}");
        for reader in ["Codeunit50721.D_Reads", "Codeunit50722.D_Reads"] {
            let read = row(&doc, reader);
            assert_eq!(
                (&read["status"], &read["flagged"]),
                (&"pass".into(), &true.into()),
                "{bc} {reader}: {doc}"
            );
        }
        for reader in ["C_Reads", "D_Reads"] {
            let read = row(&doc, &format!("Codeunit50723.{reader}"));
            assert_eq!(read["status"], "pass", "{bc} {reader}: {doc}");
        }
    }
}

/// A test between the draws and a read that passed, drew nothing on the sequence and only trapped an error or ran a codeunit
/// undoes no draw: corpus PR 2379, "LT SQBS M7 C" and "M8 F" (an asserterror), "M9 C" and "M10 F" (a guarded run that fails), "M11 C"
/// and "M12 F" (one that ends well).
#[test]
fn a_test_between_that_traps_an_error_or_runs_a_codeunit_keeps_the_draws() {
    const APP: &str = r#"codeunit 50742 "MT Install Between"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var
        Name: Text;
    begin
        foreach Name in 'MT6|MT7|MT8'.Split('|') do begin
            NumberSequence.Insert(Name, 100, 1);
            if NumberSequence.Next(Name) = 0 then;
        end;
    end;
}
codeunit 50743 "MT Quiet"
{
    trigger OnRun()
    begin
    end;
}
codeunit 50744 "MT Traps Between"
{
    Subtype = Test;
    [Test] procedure A_Empty() begin end;
    [Test] procedure B_Draws()
    begin
        if NumberSequence.Range('MT6', 3) = 0 then;
        if NumberSequence.Next('MT6') = 0 then;
        asserterror Error('trap');
    end;
    [Test] procedure C_Traps()
    begin
        if NumberSequence.Current('MT6') <> 104 then Error('current');
        asserterror Error('trap');
    end;
    [Test] procedure D_Reads() begin if NumberSequence.Current('MT6') <> 104 then Error('current'); end;
}
codeunit 50745 "MT Runs Between"
{
    Subtype = Test;
    [Test] procedure A_Empty() begin end;
    [Test] procedure B_Draws()
    begin
        if NumberSequence.Range('MT7', 3) = 0 then;
        if NumberSequence.Next('MT7') = 0 then;
        asserterror Error('trap');
    end;
    [Test] procedure C_Runs()
    begin
        if NumberSequence.Current('MT7') <> 104 then Error('current');
        if not Codeunit.Run(Codeunit::"MT Quiet") then Error('run');
    end;
    [Test] procedure D_Reads() begin if NumberSequence.Current('MT7') <> 104 then Error('current'); end;
}
codeunit 50746 "MT Range Traps Between"
{
    Subtype = Test;
    [Test] procedure A_Empty() begin end;
    [Test] procedure B_Draws()
    begin
        if NumberSequence.Range('MT8', 3) = 0 then;
        if NumberSequence.Next('MT8') = 0 then;
    end;
    [Test] procedure C_Traps()
    begin
        if NumberSequence.Current('MT8') <> 104 then Error('current');
        asserterror Error('trap');
    end;
    [Test] procedure D_Reads() begin if NumberSequence.Current('MT8') <> 104 then Error('current'); end;
}
"#;
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("trap-or-run-between");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000010952", "TrapOrRunBetween", &[]),
    );
    write(&dir, "src/Tests.al", APP);
    for bc in ["27.5.0.0", "28.5.0.0", "29.0.0.0"] {
        let o = alrunner(&[
            "test",
            dir.to_str().unwrap(),
            "--no-download",
            "--output-json",
            "--isolation",
            "test",
            "--bc-version",
            bc,
        ]);
        let doc = json_of(&o);
        for (codeunit, between) in [(50744, "C_Traps"), (50745, "C_Runs"), (50746, "C_Traps")] {
            for passer in ["B_Draws", between] {
                let test = row(&doc, &format!("Codeunit{codeunit}.{passer}"));
                assert_eq!(test["status"], "pass", "{bc} {codeunit} {passer}: {doc}");
            }
            let read = row(&doc, &format!("Codeunit{codeunit}.D_Reads"));
            assert_eq!(read["status"], "pass", "{bc} {codeunit}: {doc}");
            assert_eq!(read["flagged"], true, "{bc} {codeunit}: {doc}");
        }
    }
}

/// CompanySpecific = true names the sequence the overload without it reaches: a sequence inserted with true is drawn by
/// Next(Name) (codeunits/run-onrun/SeqOverloads.al:66-83, true_next 1arg/1), and Insert(Name, Seed, Increment) makes one that
/// Exists(Name, true) sees (session-system/TestNumberSequence.al:21-26). So the C cells of corpus PR 2342
/// (SqTrappedErrorFunction.al:8) measure a trap beside draws with CompanySpecific = true too, and the later read is served as
/// theirs, a flagged pass (review of PR 10949).
#[test]
fn a_trap_beside_draws_with_company_specific_true_is_served_as_without_it() {
    const APP: &str = r#"codeunit 50726 "MT Install True"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    begin
        NumberSequence.Insert('MT5', 100, 1, true);
        if NumberSequence.Next('MT5', true) = 0 then;
    end;
}
codeunit 50727 "MT Range True"
{
    Subtype = Test;
    [Test] procedure A_Empty() begin end;
    [Test] procedure B_Draws()
    begin
        if NumberSequence.Range('MT5', 3, true) = 0 then;
        if NumberSequence.Next('MT5', true) = 0 then;
        asserterror Error('trap');
    end;
    [Test] procedure C_Reads() begin if NumberSequence.Current('MT5', true) <> 104 then Error('current'); end;
}
"#;
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("trap-range-true");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000010951", "TrapRangeTrue", &[]),
    );
    write(&dir, "src/Tests.al", APP);
    for bc in ["27.5.0.0", "28.5.0.0", "29.0.0.0"] {
        let o = alrunner(&[
            "test",
            dir.to_str().unwrap(),
            "--no-download",
            "--output-json",
            "--isolation",
            "test",
            "--bc-version",
            bc,
        ]);
        let doc = json_of(&o);
        assert_eq!(row(&doc, "Codeunit50727.B_Draws")["status"], "pass", "{bc}: {doc}");
        let read = row(&doc, "Codeunit50727.C_Reads");
        assert_eq!(read["status"], "pass", "{bc}: {doc}");
        assert_eq!(read["flagged"], true, "{bc}: {doc}");
    }
}

/// Issue 9941: a test that `--exclude-test-exact` or `--exclude-test` leaves out does not run, also when the rest of
/// its codeunit runs whole (no `--run-selected-only`): it costs no time, and its global does not reach the later tests,
/// as BC's test tool skips a test method that is not enabled (issue 5611). The siblings no option names still run.
#[test]
fn an_excluded_test_does_not_run_while_the_rest_of_its_codeunit_runs() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("excluded");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000009941", "Excluded", &[]),
    );
    write(
        &dir,
        "src/Tests.al",
        "codeunit 50941 \"Excluded Tests\"\n{\n    Subtype = Test;\n\n    var\n        Counter: Integer;\n\n    [Test]\n    procedure A_Left()\n    begin\n        Counter += 1;\n    end;\n\n    [Test]\n    procedure B_Runs()\n    begin\n        Counter += 10;\n    end;\n\n    [Test]\n    procedure C_Reads()\n    begin\n        if Counter <> 10 then\n            Error('counter=%1', Counter);\n    end;\n}\n",
    );
    let a = dir.to_str().unwrap();
    for (option, name) in [
        ("--exclude-test-exact", "Codeunit50941.A_Left"),
        ("--exclude-test", "A_Lef"),
    ] {
        let o = alrunner(&["test", a, "--no-download", option, name]);
        assert_eq!(code(&o), 0, "{option}: {}", text(&o));
        assert!(text(&o).contains("Tests: 2 total, 2 passed"), "{option}: {}", text(&o));
        // With a selection, the selected test's codeunit runs whole but for the excluded test.
        let o = alrunner(&["test", a, "--no-download", "--test-exact", "C_Reads", option, name]);
        assert_eq!(code(&o), 0, "{option}: {}", text(&o));
        assert!(text(&o).contains("Tests: 1 total, 1 passed"), "{option}: {}", text(&o));
    }
}

/// The app of [`a_test_end_under_function_isolation_puts_the_saved_page_values_back`]: a List with a source table that a
/// ModalPageHandler closes by OK, a Card that the test closes by `Close()`, and a CardPart (a page type no cell has).
const SAVE_VALUES_APP: &str = r#"table 50960 "SV Row" { fields { field(1; "Code"; Code[10]) { } } keys { key(PK; "Code") { Clustered = true; } } }
page 50961 "SV List"
{
    PageType = List; SourceTable = "SV Row"; SaveValues = true;
    layout { area(Content) { field(EC; EV) { trigger OnValidate() begin Cnt += 1; end; } field(CntC; Cnt) { Editable = false; } } }
    var EV: Text[30]; Cnt: Integer;
}
page 50962 "SV Card"
{
    PageType = Card; SaveValues = true;
    layout { area(Content) { field(EC; EV) { trigger OnValidate() begin Cnt += 1; end; } field(CntC; Cnt) { Editable = false; } } }
    var EV: Text[30]; Cnt: Integer;
}
page 50963 "SV Part"
{
    PageType = CardPart; SaveValues = true;
    layout { area(Content) { field(EC; EV) { trigger OnValidate() begin Cnt += 1; end; } field(CntC; Cnt) { Editable = false; } } }
    var EV: Text[30]; Cnt: Integer;
}
codeunit 50964 "SV Modal"
{
    Subtype = Test;
    var Seen: Text;
    [ModalPageHandler] procedure Handler(var TP: TestPage "SV List")
    begin
        Seen := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value(); TP.EC.SetValue('va'); TP.OK().Invoke();
    end;
    [Test] [HandlerFunctions('Handler')] procedure A_Stores() begin Page.RunModal(Page::"SV List"); end;
    [Test] [HandlerFunctions('Handler')] procedure B_Opens()
    begin
        Page.RunModal(Page::"SV List");
        if Seen <> 'E=[] Cnt=0' then Error('opened with %1', Seen);
    end;
}
codeunit 50965 "SV Close"
{
    Subtype = Test;
    local procedure Visit(): Text
    var TP: TestPage "SV Card"; Seen: Text;
    begin
        TP.OpenEdit(); Seen := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value(); TP.EC.SetValue('va'); TP.Close(); exit(Seen);
    end;
    [Test] procedure A_Stores() begin Visit(); end;
    [Test] procedure B_Opens() var Seen: Text; begin Seen := Visit(); if Seen <> 'E=[] Cnt=0' then Error('opened with %1', Seen); end;
}
codeunit 50966 "SV Card Part"
{
    Subtype = Test;
    local procedure Visit(): Text
    var TP: TestPage "SV Part"; Seen: Text;
    begin
        TP.OpenEdit(); Seen := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value(); TP.EC.SetValue('va'); TP.OK().Invoke(); exit(Seen);
    end;
    [Test] procedure A_Stores() begin Visit(); end;
    [Test] procedure B_Opens() var Seen: Text; begin Seen := Visit(); if Seen <> 'E=[] Cnt=0' then Error('opened with %1', Seen); end;
}
"#;

/// Tests that store a SaveValues Card value and end with an unhandled error (corpus PR 2030, `SdSaveValuesFailed.Codeunit.al`,
/// cells FC and FR, BC 27.5, 28.5 and 29.0 / 28.5 and 29.0). The Card is read by `Visit`, which says what it held.
const SAVE_VALUES_FAILED_APP: &str = r#"page 50971 "SVF Card"
{
    PageType = Card; SaveValues = true;
    layout { area(Content) { field(EC; EV) { trigger OnValidate() begin Cnt += 1; end; } field(CntC; Cnt) { Editable = false; } } }
    var EV: Text[30]; Cnt: Integer;
}
page 50973 "SVF Card Req"
{
    PageType = Card; SaveValues = true;
    layout { area(Content) { field(EC; EV) { trigger OnValidate() begin Cnt += 1; end; } field(CntC; Cnt) { Editable = false; } } }
    var EV: Text[30]; Cnt: Integer;
}
codeunit 50972 "SVF Failed"
{
    Subtype = Test;
    local procedure Visit(V: Text): Text
    var TP: TestPage "SVF Card"; Seen: Text;
    begin
        TP.OpenEdit(); Seen := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value(); if V <> '' then TP.EC.SetValue(V); TP.OK().Invoke(); exit(Seen);
    end;
    local procedure Expect(Seen: Text; Want: Text) begin if Seen <> Want then Error('opened with %1', Seen); end;
    [Test] procedure A_StoresCommitsAndFails() begin Visit('va'); Commit(); Error('fails on purpose'); end;
    [Test] procedure B_Opens() begin Expect(Visit(''), 'E=[] Cnt=0'); end;
    [Test] procedure C_StoresAndFailsWithoutCommit() begin Visit('vb'); Error('fails on purpose'); end;
    [Test] procedure D_Opens() begin Expect(Visit(''), 'E=[] Cnt=0'); end;
    [Test] procedure E_StoresAfterTheFailures() begin Expect(Visit('vz'), 'E=[] Cnt=0'); end;
    [Test] procedure F_Opens() begin Expect(Visit(''), 'E=[] Cnt=0'); end;
}
codeunit 50974 "SVF Failed Req"
{
    Subtype = Test;
    RequiredTestIsolation = Function;
    local procedure Visit(V: Text): Text
    var TP: TestPage "SVF Card Req"; Seen: Text;
    begin
        TP.OpenEdit(); Seen := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value(); if V <> '' then TP.EC.SetValue(V); TP.OK().Invoke(); exit(Seen);
    end;
    local procedure Expect(Seen: Text; Want: Text) begin if Seen <> Want then Error('opened with %1', Seen); end;
    [Test] procedure A_StoresCommitsAndFails() begin Visit('va'); Commit(); Error('fails on purpose'); end;
    [Test] procedure B_Opens() begin Expect(Visit(''), 'E=[] Cnt=0'); end;
}
codeunit 50975 "SVF Refused"
{
    Subtype = Test;
    local procedure Visit(V: Text): Text
    var TP: TestPage "SVF Card"; Seen: Text;
    begin
        TP.OpenEdit(); Seen := 'E=[' + TP.EC.Value() + '] Cnt=' + TP.CntC.Value(); if V <> '' then TP.EC.SetValue(V); TP.OK().Invoke(); exit(Seen);
    end;
    [Test] procedure A_Stores() begin Visit('va'); end;
    [Test] procedure B_IsRefused() begin Codeunit.Run(Codeunit::"Missing"); end;
    [Test] procedure C_StoresAfterTheRefusal() begin Visit('vb'); end;
    [Test] procedure D_Opens() begin if Visit('') <> 'E=[] Cnt=0' then Error('opened with the value of a test that stored after the refusal'); end;
}
"#;

/// Issue 10450 (assumption `page-save-values-function-isolation`, corpus PR 2030): a test that ends with an unhandled
/// error after a Commit(). Under al-runner's own runner and under the hub on 28 and 29 its end puts the checkpoint's
/// values back like a passed test's: the next test and the ones after it open blank, a flagged pass. Under the test route on BC
/// 27.5 (Codeunit isolation) the values survive between the tests (nothing is put back, as on main): the observing test fails, unflagged.
#[test]
fn a_failed_test_under_function_isolation_puts_the_page_values_back_under_both_runners_by_version() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("svf");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000010451", "SVF", &[]),
    );
    write(&dir, "src/Tests.al", SAVE_VALUES_FAILED_APP);
    let junit = d.path().join("junit.xml");
    let run = |bc: &str, isolation: &str| {
        let args = [
            "test",
            dir.to_str().unwrap(),
            "--no-download",
            "--output-json",
            "--junit",
        ];
        let args = [
            &args[..],
            &[junit.to_str().unwrap(), "--isolation", isolation, "--bc-version", bc],
        ]
        .concat();
        (json_of(&alrunner(&args)), std::fs::read_to_string(&junit).unwrap())
    };
    for bc in ["27.5.0.0", "29.0.0.0", "30.0.0.0"] {
        let (doc, xml) = run(bc, "test");
        for (name, status) in [
            ("A_StoresCommitsAndFails", "fail"),
            ("B_Opens", "pass"),
            ("C_StoresAndFailsWithoutCommit", "fail"),
            ("D_Opens", "pass"),
            ("E_StoresAfterTheFailures", "pass"),
            ("F_Opens", "pass"),
        ] {
            assert_eq!(
                row(&doc, &format!("Codeunit50972.{name}"))["status"],
                status,
                "{bc} {name}: {doc}"
            );
        }
        // The tests after a failed one open blank through the put-back of the failed test's end: flagged.
        // A test that was refused puts nothing back at its own end; the tests after it are served by their own end.
        assert_eq!(row(&doc, "Codeunit50975.B_IsRefused")["status"], "error", "{bc}: {doc}");
        assert_eq!(row(&doc, "Codeunit50975.D_Opens")["status"], "pass", "{bc}: {doc}");
        assert!(xml.contains("page-save-values-function-isolation"), "{bc}: {xml}");
    }
    for bc in ["28.5.0.0", "29.0.0.0"] {
        let (doc, xml) = run(bc, "required");
        assert_eq!(row(&doc, "Codeunit50974.B_Opens")["status"], "pass", "{bc}: {doc}");
        assert!(xml.contains("page-save-values-function-isolation"), "{bc}: {xml}");
    }
    // BC 27.5: the test route (runner 130450) runs the codeunit under Codeunit isolation, the values survive (corpus PR 2030, local BC 27.5).
    let (doc, xml) = run("27.5.0.0", "required");
    let b = row(&doc, "Codeunit50974.B_Opens");
    assert_eq!(b["status"], "fail", "{doc}");
    assert!(
        b["message"].as_str().unwrap().contains("opened with E=[va] Cnt=1"),
        "{doc}"
    );
    assert!(!xml.contains("page-save-values-function-isolation"), "{xml}");
}

/// Issue 10450 (assumption `page-save-values-function-isolation`, corpus PR 2030): under al-runner's own runner with
/// TestIsolation = Function the end of a test puts back what the SaveValues pages stored, so the next test opens them
/// without the values: a flagged pass, for a page with a source table closed by OK in a ModalPageHandler and for a Card
/// closed by `Close()`. A page type no cell has (a CardPart) and TestIsolation = Codeunit keep
/// main's result: the next test sees the value. A major no cell ran on inherits, with the inherited mark.
#[test]
fn a_test_end_under_function_isolation_puts_the_saved_page_values_back() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("sv");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000010450", "SV", &[]),
    );
    write(&dir, "src/Tests.al", SAVE_VALUES_APP);
    let junit = d.path().join("junit.xml");
    // The document of the run, and per test the assumption ids of its JUnit row.
    let run = |more: &[&str]| {
        let mut args = vec!["test", dir.to_str().unwrap(), "--no-download", "--output-json"];
        args.extend(["--junit", junit.to_str().unwrap()]);
        args.extend(more);
        let doc = json_of(&alrunner(&args));
        (doc, std::fs::read_to_string(&junit).unwrap())
    };
    let ids = |xml: &str, codeunit: &str, method: &str| -> Vec<String> {
        let case = format!("<testcase classname=\"{codeunit}\" name=\"{method}\"");
        let rest = &xml[xml.find(&case).unwrap_or_else(|| panic!("{case}: {xml}"))..];
        let rest = &rest[..rest[1..].find("<testcase").map_or(rest.len(), |i| i + 1)];
        const PROPERTY: &str = "<property name=\"assumptions\" value=\"";
        let Some(at) = rest.find(PROPERTY) else {
            return Vec::new();
        };
        let value = &rest[at + PROPERTY.len()..];
        value[..value.find('"').unwrap()].split(',').map(String::from).collect()
    };
    const ID: &str = "page-save-values-function-isolation";
    const INHERITS: &str = "version-inherits-nearest-measured";
    let seen = "opened with E=[va] Cnt=1";
    for (bc, inherited) in [("27.5.0.0", false), ("29.0.0.0", false), ("30.0.0.0", true)] {
        let (doc, xml) = run(&["--isolation", "test", "--bc-version", bc]);
        for (served, codeunit) in [
            ("Codeunit50964.B_Opens", "SV Modal"),
            ("Codeunit50965.B_Opens", "SV Close"),
        ] {
            assert_eq!(row(&doc, served)["status"], "pass", "{bc} {served}: {doc}");
            let ids = ids(&xml, codeunit, "B_Opens");
            assert!(ids.contains(&ID.to_string()), "{bc} {served}: {xml}");
            assert_eq!(ids.contains(&INHERITS.to_string()), inherited, "{bc} {served}: {xml}");
        }
        // The test that stores opens the page before any test end put it back: no mark.
        assert!(ids(&xml, "SV Modal", "A_Stores").is_empty(), "{bc}: {xml}");
        let part = row(&doc, "Codeunit50966.B_Opens");
        assert_eq!(part["status"], "fail", "{bc}: {doc}");
        assert!(part["message"].as_str().unwrap().contains(seen), "{bc}: {doc}");
        assert!(ids(&xml, "SV Card Part", "B_Opens").is_empty(), "{bc}: {xml}");
    }
    {
        let main_kept = ["--isolation", "codeunit", "--bc-version", "29.0.0.0"];
        let (doc, xml) = run(&main_kept);
        for (name, codeunit) in [
            ("Codeunit50964.B_Opens", "SV Modal"),
            ("Codeunit50965.B_Opens", "SV Close"),
            ("Codeunit50966.B_Opens", "SV Card Part"),
        ] {
            let t = row(&doc, name);
            assert_eq!(t["status"], "fail", "{main_kept:?} {name}: {doc}");
            assert!(
                t["message"].as_str().unwrap().contains(seen),
                "{main_kept:?} {name}: {doc}"
            );
            assert!(ids(&xml, codeunit, "B_Opens").is_empty(), "{main_kept:?} {name}: {xml}");
        }
    }
}

/// A request page with SaveValues whose controls are bound to record fields, an array element and variables, saved by a
/// static Report.Run (the runtime writes an Object Options row for such a save).
const SAVE_VALUES_REQUEST_APP: &str = r#"table 50980 "SVR Set"
{ fields { field(1; Id; Integer) { } field(2; T; Text[30]) { } field(3; I; Integer) { } } keys { key(PK; Id) { } } }
report 50981 "SVR Places"
{
    ProcessingOnly = true;
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { field(RT; Rec1.T) { } field(RI; Rec1.I) { } field(A1; Arr[1]) { } field(TV; TV) { } field(NV; NV) { } } }
    }
    var Rec1: Record "SVR Set"; Arr: array[2] of Text[30]; TV: Text[30]; NV: Integer;
}
codeunit 50982 "SVR Tests"
{
    Subtype = Test;
    [Test] [HandlerFunctions('Store')] procedure A_Stores() begin Report.Run(Report::"SVR Places"); end;
    [Test] [HandlerFunctions('Read')] procedure B_Opens() begin Report.Run(Report::"SVR Places"); end;
    [RequestPageHandler]
    procedure Store(var P: TestRequestPage "SVR Places")
    begin
        P.RT.SetValue('rt'); P.RI.SetValue(7); P.A1.SetValue('a1'); P.TV.SetValue('tv'); P.NV.SetValue(8); P.OK().Invoke();
    end;
    [RequestPageHandler]
    procedure Read(var P: TestRequestPage "SVR Places")
    var Seen: Text;
    begin
        Seen := P.RT.Value() + '|' + P.RI.Value() + '|' + P.A1.Value() + '|' + P.TV.Value() + '|' + P.NV.Value();
        P.OK().Invoke();
        if Seen <> '|0|||0' then Error('opened with %1', Seen);
    end;
}
"#;

/// Assumption `page-save-values-function-isolation` (al-runner PR 12658): saved request page values are database rows to
/// BC, so under TestIsolation = Function the next test opens the page blank, whatever is bound to the control; under
/// TestIsolation = Codeunit it sees them.
#[test]
fn a_test_end_under_function_isolation_puts_every_saved_request_page_value_back() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("svr");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000012658", "SVR", &[]),
    );
    write(&dir, "src/Tests.al", SAVE_VALUES_REQUEST_APP);
    let run = |isolation: &str| {
        let dir = dir.to_str().unwrap();
        json_of(&alrunner(&[
            "test",
            dir,
            "--no-download",
            "--output-json",
            "--isolation",
            isolation,
            "--bc-version",
            "28.5.0.0",
        ]))
    };
    let doc = run("test");
    assert_eq!(row(&doc, "Codeunit50982.B_Opens")["status"], "pass", "{doc}");
    let doc = run("codeunit");
    let b = row(&doc, "Codeunit50982.B_Opens");
    assert_eq!(b["status"], "fail", "{doc}");
    assert!(
        b["message"].as_str().unwrap().contains("opened with rt|7|a1|tv|8"),
        "{doc}"
    );
}

/// Three tests before a reader that no cell of corpus PRs 2260 and 2286 has (pull request 10827, review round 2), each with a
/// reader that keeps main's refusal: a Range on a sequence with a negative increment (HIGH 1); a test before the drawing one
/// under TransactionModel AutoRollback that writes a row and makes no NumberSequence or IsolatedStorage call (HIGH 2); a Commit
/// under `[CommitBehavior(Error)]` whose error a used TryFunction caught, between two draws (HIGH 3).
const RANGE_COMMIT_UNMEASURED_APP: &str = r#"codeunit 50760 "SU Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    begin
        NumberSequence.Insert('SU1', 100, -1);
        NumberSequence.Insert('SU2', 100, 1);
        NumberSequence.Insert('SU3', 100, 1);
        if NumberSequence.Next('SU1') + NumberSequence.Next('SU2') + NumberSequence.Next('SU3') = 0 then;
    end;
}
table 50761 "SU Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 50762 "SU Descending"
{
    Subtype = Test;
    [Test] procedure A_Range()
    begin
        if NumberSequence.Range('SU1', 3) = 0 then;
    end;
    [Test] procedure B_Reads()
    begin
        if NumberSequence.Current('SU1') = 0 then;
    end;
}
codeunit 50763 "SU Rollback Before"
{
    Subtype = Test;
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure A_WritesRow()
    var
        Row: Record "SU Row";
    begin
        Row.Id := 1;
        Row.Insert();
    end;
    [Test] procedure B_Range()
    begin
        if NumberSequence.Range('SU2', 3) = 0 then;
    end;
    [Test] procedure C_Reads()
    begin
        if NumberSequence.Current('SU2') = 0 then;
    end;
}
codeunit 50764 "SU Blocked Commit"
{
    Subtype = Test;
    [CommitBehavior(CommitBehavior::Error)]
    local procedure BlockedCommit()
    begin
        Commit();
    end;
    [TryFunction]
    local procedure TryBlockedCommit()
    begin
        BlockedCommit();
    end;
    [Test] procedure A_NextTryRange()
    begin
        if NumberSequence.Next('SU3') = 0 then;
        if TryBlockedCommit() then
            Error('the Commit gave no error');
        if NumberSequence.Range('SU3', 3) = 0 then;
    end;
    [Test] procedure B_Reads()
    begin
        if NumberSequence.Current('SU3') = 0 then;
    end;
}
"#;

/// [`RANGE_COMMIT_UNMEASURED_APP`]: each reader gets main's refusal of a read after a change no cell measures, never the
/// `runner-function-range-commit` pass. The one after a row under AutoRollback is measured (corpus PR 3133, "LT SQRL M2 C").
#[test]
fn a_descending_sequence_and_a_caught_commit_error_keep_mains_refusal() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("unmeasured");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000010827", "Unmeasured", &[]),
    );
    write(&dir, "src/Tests.al", RANGE_COMMIT_UNMEASURED_APP);
    let o = alrunner(&[
        "test",
        dir.to_str().unwrap(),
        "--no-download",
        "--output-json",
        "--isolation",
        "test",
        "--bc-version",
        "29.0.0.0",
    ]);
    let doc = json_of(&o);
    for (reader, status) in [
        ("Codeunit50762.B_Reads", "error"),
        ("Codeunit50763.C_Reads", "pass"),
        ("Codeunit50764.B_Reads", "error"),
    ] {
        assert_eq!(row(&doc, reader)["status"], status, "{reader}: {doc}");
    }
}
