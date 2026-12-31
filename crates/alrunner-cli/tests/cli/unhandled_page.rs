//! al-runner issue 12632: a test that fails on a UI call no handler takes also reports the errors before it.

use super::*;

const APP: &str = r#"
page 50200 "Errors Shown" { }
codeunit 50201 "Posting"
{
    trigger OnRun()
    begin
        Fail();
    end;

    procedure Fail()
    begin
        Error('its ID is already assigned');
    end;
}
codeunit 50202 "Page Tests"
{
    Subtype = Test;

    [Test]
    procedure CaughtThenPage()
    var
        Posting: Codeunit "Posting";
    begin
        if Codeunit.Run(Codeunit::"Posting") then;
        ClearLastError();
        Page.RunModal(Page::"Errors Shown");
    end;

    [Test]
    procedure ManyCaughtThenMessage()
    var
        I: Integer;
    begin
        for I := 1 to 5 do
            if not Try(I) then;
        Message('posting failed');
    end;

    [Test]
    procedure CollectedThenPage()
    begin
        Collect();
    end;

    [Test]
    procedure CaughtThenOwnError()
    begin
        if not Try(9) then;
        Error('plain failure');
    end;

    [Test]
    procedure NothingBeforePage()
    begin
        Page.RunModal(Page::"Errors Shown");
    end;

    [TryFunction]
    local procedure Try(I: Integer)
    begin
        Error('attempt %1', I);
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure Collect()
    var
        Info: ErrorInfo;
    begin
        Info.Message := 'line 10000 has no amount';
        Info.Collectible := true;
        Error(Info);
        Page.RunModal(Page::"Errors Shown");
    end;
}
"#;

/// The lines of `out` under the failed test's line, up to the next test.
fn block(out: &str, test: &str) -> String {
    let mut lines = out.lines().skip_while(|l| !l.contains(&format!(".{test}: ")));
    let head = lines
        .next()
        .unwrap_or_else(|| panic!("no failure line for {test} in {out}"));
    let tail = lines.take_while(|l| l.starts_with("          "));
    std::iter::once(head).chain(tail).collect::<Vec<_>>().join("\n")
}

#[test]
fn a_failure_on_an_unhandled_ui_call_shows_the_errors_before_it() {
    let d = tempfile::tempdir().unwrap();
    let app = one_file_app(
        d.path(),
        "unhandled",
        "11111111-0000-0000-0000-000000012632",
        "Unhandled",
        "src/Tests.al",
        APP,
    );
    let junit = d.path().join("junit.xml");
    let a = app.to_str().unwrap();
    let o = alrunner(&["test", a, "--no-download", "--junit", junit.to_str().unwrap()]);
    let out = text(&o);
    assert_eq!(code(&o), 1, "{out}");

    let caught = block(&out, "CaughtThenPage");
    assert!(caught.contains("Unhandled UI: ModalPage 50200"), "{out}");
    assert!(
        caught.contains("caught before the failure: its ID is already assigned (\"Posting\"(CodeUnit 50201).Fail"),
        "{out}"
    );

    let many = block(&out, "ManyCaughtThenMessage");
    let at = |i: u32| many.find(&format!("caught before the failure: attempt {i} "));
    assert!(at(5).is_some() && at(5) < at(4) && at(4) < at(3), "{out}");
    assert!(at(2).is_none(), "{out}");
    assert!(many.contains("2 more caught errors not shown"), "{out}");

    let collected = block(&out, "CollectedThenPage");
    assert!(
        collected.contains("collected before the failure: line 10000 has no amount"),
        "{out}"
    );

    for quiet in ["CaughtThenOwnError", "NothingBeforePage"] {
        assert!(!block(&out, quiet).contains("before the failure"), "{out}");
    }

    let xml = std::fs::read_to_string(&junit).unwrap();
    assert!(xml.contains("name=\"errorBeforeFailure\""), "{xml}");

    let o = alrunner(&["test", a, "--no-download", "--output-json"]);
    let doc = json_of(&o);
    let caught = row(&doc, "Codeunit50202.CaughtThenPage");
    assert!(
        caught["errorsBeforeFailure"][0]
            .as_str()
            .unwrap()
            .contains("already assigned"),
        "{caught}"
    );
    assert!(
        !caught["message"].as_str().unwrap().contains("already assigned"),
        "{caught}"
    );
    let nothing = row(&doc, "Codeunit50202.NothingBeforePage");
    assert!(nothing.get("errorsBeforeFailure").is_none(), "{doc}");
}
