//! Triggers on the request page of a run-changing reportextension of the report's own app (al-runner issue 6924; al-sema
//! `lower/ext_request_triggers.rs`, al-vm `pages/request_ext_triggers.rs`): the pinned kinds run
//! (reports/extensions/Y64LocalProcNames.al:465-477), a call on a report variable and an error raised while the page is open
//! refuse, and every other trigger kind or body keeps the lowering refusal. Also the extension control on a base variable
//! that no base control shows (reports/extensions/W3RpExtRequestPage.al:850).

use al_test_cli::report::Outcome;

fn outcomes(src: &str) -> Vec<(String, Outcome)> {
    al_testkit::outcomes_in(src, "T")
}

const COMMON: &str = r#"
table 50100 "Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
codeunit 50101 "Log" { SingleInstance = true; var E: Text;
  procedure Add(X: Text) begin E += X + ';'; end;
  procedure Take(): Text var R: Text; begin R := E; E := ''; exit(R); end; }
"#;

/// The report: one field F1 with `validate` as its OnValidate body, OnOpenPage logging.
fn report(validate: &str, rp_props: &str) -> String {
    format!(
        r#"report 50102 "R" {{ ProcessingOnly = true; dataset {{ dataitem(Row; "Row") {{ }} }}
  requestpage {{ {rp_props} layout {{ area(Content) {{ field(F1; Opt) {{ ApplicationArea = All;
    trigger OnValidate() begin {validate} end; }} }} }}
    trigger OnOpenPage() begin L.Add('base open'); end; }}
  trigger OnPreReport() begin L.Add('base pre'); end;
  var L: Codeunit "Log"; Opt: Boolean; }}"#
    )
}

/// The extension: `rp` inside its request page, OnPreReport logging, a procedure SetNote.
fn extension(rp: &str) -> String {
    format!(
        r#"reportextension 50103 "E" extends "R" {{ requestpage {{ {rp} }}
  trigger OnPreReport() begin EL.Add('ext pre note=' + Note); end;
  procedure SetNote(N: Text) begin Note := N; end;
  var EL: Codeunit "Log"; Note: Text; Flag: Boolean; }}"#
    )
}

const PINNED_RP: &str = "layout { modify(F1) { trigger OnAfterValidate() begin P('ext after'); end; } }
  trigger OnOpenPage() begin P('ext open'); end;
  local procedure P(W: Text) var Lg: Codeunit \"Log\"; begin Lg.Add(W); end;";

/// The test codeunit: `body` in a test with a handler that sets F1 and closes by OK.
fn tests(body: &str) -> String {
    format!(
        r#"codeunit 50104 "T" {{ Subtype = Test; var L: Codeunit "Log";
  [Test] [HandlerFunctions('H')] procedure Run() var Rep: Report "R"; Got: Text; begin {body} end;
  [RequestPageHandler] procedure H(var RP: TestRequestPage "R") begin RP.F1.SetValue(true); RP.OK().Invoke(); end; }}"#
    )
}

const STATIC_RUN: &str = "Report.RunModal(Report::\"R\", true); Got := L.Take();
  if Got <> 'base open;ext open;base validate;ext after;base pre;ext pre note=;' then Error('log %1', Got);";

fn outcome(validate: &str, rp_props: &str, rp: &str, body: &str) -> Outcome {
    let src = format!("{COMMON}{}{}{}", report(validate, rp_props), extension(rp), tests(body));
    let o = outcomes(&src);
    let [(_, outcome)] = &o[..] else { panic!("{o:?}") };
    outcome.clone()
}

fn refused(o: &Outcome, why: &str) {
    assert!(
        matches!(o, Outcome::NotRun(r) if r.contains(why)),
        "expected a refusal with `{why}`, got {o:?}"
    );
}

const TRIGGER_REFUSAL: &str = "a trigger on the extension's request page";
const VALIDATE: &str = "L.Add('base validate');";

#[test]
fn the_pinned_kinds_run_in_the_pinned_order() {
    let o = outcome(VALIDATE, "", PINNED_RP, STATIC_RUN);
    assert!(matches!(o, Outcome::Pass), "{o:?}");
}

#[test]
fn a_call_on_a_report_variable_refuses() {
    let why = "a call on a report variable on the request page of report \"R\"";
    refused(&outcome(VALIDATE, "", PINNED_RP, "Rep.RunModal();"), why);
    refused(
        &outcome(VALIDATE, "", PINNED_RP, "Rep.SetNote('x'); Rep.RunModal();"),
        why,
    );
    refused(&outcome(VALIDATE, "", PINNED_RP, "Rep.Run();"), why);
    refused(&outcome(VALIDATE, "", PINNED_RP, "Got := Rep.RunRequestPage();"), why);
}

#[test]
fn an_error_while_the_page_is_open_refuses() {
    let o = outcome(
        "Error('boom');",
        "",
        PINNED_RP,
        "asserterror Report.RunModal(Report::\"R\", true);",
    );
    refused(
        &o,
        "an error raised while the page is open on the request page of report \"R\"",
    );
}

#[test]
fn other_trigger_kinds_and_bodies_keep_the_refusal() {
    let other = [
        // A body that writes a variable of the extension.
        "trigger OnOpenPage() begin Flag := true; end;",
        // A builtin other than Format.
        "trigger OnOpenPage() begin EL.Add(UpperCase('x')); end;",
        // A variable outside Format.
        "trigger OnOpenPage() begin EL.Add(Note); end;",
        // A procedure of the extension outside its request page.
        "trigger OnOpenPage() begin SetNote('x'); end;",
        // Other trigger kinds.
        "trigger OnQueryClosePage(CloseAction: Action): Boolean begin exit(true); end;",
        "layout { addlast(Content) { field(X; Note) { ApplicationArea = All; trigger OnValidate() begin EL.Add('v'); end; } } }",
        // A request page procedure with a var parameter.
        "trigger OnOpenPage() var T: Text; begin P(T); end; local procedure P(var W: Text) begin end;",
    ];
    for rp in other {
        let o = outcome(VALIDATE, "", rp, STATIC_RUN);
        assert!(
            matches!(&o, Outcome::NotRun(r) if r.contains(TRIGGER_REFUSAL)),
            "{rp}: {o:?}"
        );
    }
    refused(
        &outcome(VALIDATE, "SaveValues = true;", PINNED_RP, STATIC_RUN),
        "a request page with SaveValues",
    );
}

#[test]
fn an_extension_control_on_a_base_variable_no_base_control_shows_reaches_the_run() {
    let src = format!(
        r#"{COMMON}
report 50102 "R" {{ ProcessingOnly = true; dataset {{ dataitem(Row; "Row") {{ }} }}
  requestpage {{ layout {{ area(Content) {{ group(G) {{ field(BaseCtl; BaseVal) {{ ApplicationArea = All; }} }} }} }} }}
  trigger OnPreReport() begin L.Add('pre noctl=' + Format(NoCtlVal) + ' base=' + Format(BaseVal)); end;
  protected var BaseVal: Integer; NoCtlVal: Integer; var L: Codeunit "Log"; }}
reportextension 50103 "E" extends "R" {{ requestpage {{ layout {{ addlast(G) {{
  field(ExtNoCtl; NoCtlVal) {{ ApplicationArea = All; }} field(ExtBase; BaseVal) {{ ApplicationArea = All; }} }} }} }}
  trigger OnPreReport() begin end; }}
codeunit 50104 "T" {{ Subtype = Test; var L: Codeunit "Log";
  [Test] [HandlerFunctions('H')] procedure Run() var Got: Text; begin
    Report.Run(Report::"R"); Got := L.Take(); if Got <> 'pre noctl=4 base=0;' then Error('log %1', Got); end;
  [RequestPageHandler] procedure H(var RP: TestRequestPage "R") begin
    RP.ExtNoCtl.SetValue(4); RP.ExtBase.SetValue(6); RP.OK().Invoke(); end; }}"#
    );
    let o = outcomes(&src);
    assert!(matches!(&o[..], [(_, Outcome::Pass)]), "{o:?}");
}
