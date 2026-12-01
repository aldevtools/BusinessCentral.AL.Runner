// The scans of production code stop at the first `#[cfg(test)]` of a file; a test module in a file of its own starts with one.
#![cfg(test)]
//! "System Initialization".`OnAfterInitialization` in the test session (`login_init.rs`, al-runner issue 9910). The
//! dependency app stands in for System Application's "System Initialization" (150) and "System Initialization Impl."
//! (151) in the shape of their code: 151's Company Triggers OnCompanyOpen subscriber raises OnAfterInitialization while
//! it holds IsInProgress() true.

use super::*;

const DEP: &str = r#"
codeunit 150 "System Initialization"
{
    procedure IsInProgress(): Boolean var Impl: Codeunit "System Initialization Impl."; begin exit(Impl.IsInProgress()); end;
    [IntegrationEvent(false, false)] internal procedure OnAfterInitialization() begin end;
}
codeunit 151 "System Initialization Impl."
{
    SingleInstance = true;
    var InitializationInProgress: Boolean;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure Init()
    var SystemInitialization: Codeunit "System Initialization";
    begin
        InitializationInProgress := true;
        SystemInitialization.OnAfterInitialization();
        InitializationInProgress := false;
    end;
    procedure IsInProgress(): Boolean begin exit(InitializationInProgress); end;
}
"#;

/// The app under test: a SingleInstance counter subscriber (the issue's shape), the subscriber body `body` of a second
/// one, and a test that reads the counter.
fn main(body: &str) -> String {
    format!(
        r#"
codeunit 51100 "IE Counter"
{{
    SingleInstance = true;
    var Raised: Integer;
    procedure Count(): Integer begin exit(Raised); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnAfterInitialization() begin Raised += 1; end;
}}
codeunit 51101 "IE Other"
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnAfterInitialization() {body}
}}
codeunit 51110 "IE Tests"
{{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test]
    procedure CounterReadsOne()
    var C: Codeunit "IE Counter";
    begin
        if C.Count() <> 1 then Error('count %1', C.Count());
    end;
}}
"#
    )
}

fn not_run_with(body: &str, what: &str) {
    let o = super::tests::outcomes_over_dependency(&main(body), DEP);
    assert!(
        matches!(&o[..], [(_, Outcome::NotRun(why))] if why.contains("OnAfterInitialization") && why.contains(what)),
        "{o:?}"
    );
}

// The issue's shape (corpus PR 1803, LT IE9 Tests A, the single instance counter).
#[test]
fn the_test_session_raises_on_after_initialization_once_before_the_first_test() {
    let o = super::tests::outcomes_over_dependency(&main("begin end;"), DEP);
    assert_eq!(o, vec![("CounterReadsOne".to_string(), Outcome::Pass)]);
}

// Inside the raise "System Initialization".IsInProgress() reads true, in the test false (corpus PR 1803,
// SiInitEventTests.al, LT IE9 Tests A).
#[test]
fn a_subscriber_that_asks_is_in_progress_reads_true_and_the_test_false() {
    let src = main(
        "var S: Codeunit \"System Initialization\"; C: Codeunit \"IE Counter\"; begin C.Saw(S.IsInProgress()); end;",
    )
    .replace(
        "var Raised: Integer;",
        "var Raised: Integer; Seen: Text;\n    procedure Saw(B: Boolean) begin Seen := Format(B); end; procedure SeenText(): Text begin exit(Seen); end;",
    )
    .replace(
        "if C.Count() <> 1 then Error('count %1', C.Count());",
        "if C.SeenText() <> 'Yes' then Error('seen %1', C.SeenText()); if S.IsInProgress() then Error('in progress in the test');",
    )
    .replace("var C: Codeunit \"IE Counter\";\n    begin\n        if C.SeenText", "var C: Codeunit \"IE Counter\"; S: Codeunit \"System Initialization\";\n    begin\n        if C.SeenText");
    let o = super::tests::outcomes_over_dependency(&src, DEP);
    assert_eq!(o, vec![("CounterReadsOne".to_string(), Outcome::Pass)]);
}

#[test]
fn a_subscriber_that_sets_work_date_is_refused() {
    not_run_with("begin WorkDate(20300101D); end;", "WorkDate");
}
