//! Triggers on the request page of a run-changing reportextension of the report's own app (al-runner issue 6924; al-sema
//! `lower/ext_request_triggers.rs`, al-vm `pages/request_ext_triggers.rs`): the pinned kinds run
//! (corpus:"LT Y64 LP Tests"/Y64_ReportExt_RequestPageAndExtensionLocals), a call on a report variable and an error raised while the page is open
//! refuse, and every other trigger kind or body keeps the lowering refusal. Also the extension control on a base variable
//! that no base control shows (corpus:"LT W9 RpExt Controls"/Run_NoBaseControl_ReachesTheRun).

use al_test_cli::report::Outcome;

fn outcomes(src: &str) -> Vec<(String, Outcome)> {
    al_testkit::outcomes_in(src, "T")
}

const COMMON: &str = r#"
table 50100 "Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
codeunit 50101 "Log" { SingleInstance = true; var E: Text;
  procedure Add(X: Text) begin E += X + ';'; end;
  procedure Put(X: Text) begin E := X; end;
  procedure Notify() begin Message('n'); end;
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
    tests_handled(body, "RP.F1.SetValue(true); RP.OK().Invoke();")
}

/// The test codeunit: `body` in a test with a handler whose body is `handler`.
fn tests_handled(body: &str, handler: &str) -> String {
    format!(
        r#"codeunit 50104 "T" {{ Subtype = Test; var L: Codeunit "Log";
  [Test] [HandlerFunctions('H')] procedure Run() var Rep: Report "R"; Got: Text; begin {body} end;
  [RequestPageHandler] procedure H(var RP: TestRequestPage "R") begin {handler} end; }}"#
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

/// BC runs OnValidate and the extension's OnAfterValidate a second time when OnValidate left another value in the control's
/// variable (BC 28.5: `Opt := false` after `SetValue(true)`, directly and in a procedure, and with a line logged before it;
/// al-runner issue 11532), so the page refuses there. The same value written again runs once (BC 28.5).
#[test]
fn an_onvalidate_that_leaves_another_value_refuses() {
    for validate in ["Opt := false;", "SetOpt();", "L.Add('base validate'); Opt := not Opt;"] {
        let with_proc = report(validate, "").replace(
            "  var L: Codeunit \"Log\"; Opt",
            "  procedure SetOpt() begin Opt := false; end;\n  var L: Codeunit \"Log\"; Opt",
        );
        let src = format!("{COMMON}{with_proc}{}{}", extension(PINNED_RP), tests(STATIC_RUN));
        let o = outcomes(&src);
        let [(_, o)] = &o[..] else { panic!("{o:?}") };
        refused(o, "al-runner issue 11532");
    }
    let o = outcome("L.Add('base validate'); Opt := true;", "", PINNED_RP, STATIC_RUN);
    assert!(matches!(o, Outcome::Pass), "{o:?}");
}

/// The OK an extension's OnQueryClosePage refuses leaves the veto as the last error, also when the platform's Cancel then closes the
/// page and the report does not run (corpus PR 2391, ErqRequestPageMatrix.al N1_Query_Ext1False_OK_HandlerOk).
#[test]
fn a_refused_ok_leaves_the_veto_as_the_last_error() {
    let rp = "trigger OnQueryClosePage(CloseAction: Action): Boolean begin exit(CloseAction <> Action::OK); end;";
    let o = outcome(
        VALIDATE,
        "",
        rp,
        "ClearLastError(); Report.Run(Report::\"R\"); Got := L.Take() + GetLastErrorCode() + '|' + GetLastErrorText();
  if Got <> 'base open;base validate;FormCloseNotAllowed|The page cannot be closed at this time.' then Error('got %1', Got);",
    );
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
    let src = format!(
        "{COMMON}{}{}{}",
        report(VALIDATE, ""),
        extension(PINNED_RP),
        tests_handled(
            "asserterror Report.RunModal(Report::\"R\", true);",
            "RP.F1.SetValue(true); Error('boom');"
        )
    );
    let o = outcomes(&src);
    let [(_, o)] = &o[..] else { panic!("{o:?}") };
    refused(
        o,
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
        // A codeunit procedure whose body is not the pinned log append (corpus:"W3 RpExt Log"/Add).
        "trigger OnOpenPage() begin EL.Notify(); end;",
        "trigger OnOpenPage() begin EL.Put('x'); end;",
        "trigger OnOpenPage() begin P('x'); end; local procedure P(W: Text) var Lg: Codeunit \"Log\"; begin Lg.Put(W); end;",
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

#[test]
fn base_trigger_bodies_outside_the_pinned_kinds_keep_the_refusal() {
    let base = [
        // The base field OnValidate writes a variable of the report.
        ("Opt := false;", ""),
        // It calls a codeunit procedure that is not the pinned log append.
        ("L.Notify();", ""),
        ("L.Put('x');", ""),
        // It calls a request page procedure that writes a variable of the report.
        ("BP();", "local procedure BP() begin Opt := false; end;"),
    ];
    for (validate, rp_props) in base {
        let o = outcome(validate, rp_props, PINNED_RP, STATIC_RUN);
        assert!(
            matches!(&o, Outcome::NotRun(r) if r.contains(TRIGGER_REFUSAL)),
            "{validate}: {o:?}"
        );
    }
}

/// OnInitReport quits, so no request page opens and the variable call answers as on main.
#[test]
fn a_variable_run_after_a_quit_in_on_init_report_answers() {
    let rp = report(VALIDATE, "").replacen(
        "trigger OnPreReport()",
        "trigger OnInitReport() begin CurrReport.Quit(); end; trigger OnPreReport()",
        1,
    );
    let src = format!(
        r#"{COMMON}{rp}{}
codeunit 50104 "T" {{ Subtype = Test; var L: Codeunit "Log";
  [Test] procedure Run() var Rep: Report "R"; begin Rep.Run(); Rep.RunModal(); end; }}"#,
        extension(PINNED_RP)
    );
    let o = outcomes(&src);
    assert!(matches!(&o[..], [(_, Outcome::Pass)]), "{o:?}");
}

/// The shared trace of the corpus fixture (corpus tests/al-language-support/_fixtures/SHTrace.Codeunit.al), named "Log" here: its `Add` writes its table when `WriteTable(true)`
/// was called. `add` replaces the body of `Add`.
fn trace_common(add: &str) -> String {
    format!(
        r#"
table 50100 "Row" {{ fields {{ field(1; Id; Integer) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
table 50105 "SH Trace Entry" {{ fields {{ field(1; Seq; Integer) {{ AutoIncrement = true; }} field(2; Line; Text[250]) {{ }} }}
  keys {{ key(PK; Seq) {{ }} }} }}
codeunit 50101 "Log" {{ SingleInstance = true; var Lines: List of [Text]; AlsoToTable: Boolean; Count: Integer;
  procedure WriteTable(On: Boolean) begin AlsoToTable := On; end;
  {add}
  procedure Take() Result: Text var Line: Text; begin foreach Line in Lines do Result += Line + ';'; Clear(Lines); end; }}
"#
    )
}

const TRACE_ADD: &str = "procedure Add(Line: Text) var Entry: Record \"SH Trace Entry\"; begin Lines.Add(Line);
    if AlsoToTable then begin Entry.Line := CopyStr(Line, 1, MaxStrLen(Entry.Line)); Entry.Insert(); end; end;";

fn trace_outcome(add: &str, body: &str) -> Outcome {
    let src = format!(
        "{}{}{}{}",
        trace_common(add),
        report(VALIDATE, ""),
        extension(PINNED_RP),
        tests(body)
    );
    let o = outcomes(&src);
    let [(_, outcome)] = &o[..] else { panic!("{o:?}") };
    outcome.clone()
}

/// Corpus: "RXO Order Probe"/One_Run_SetBaseFieldThenOk, "W3 RpExt Probe"/Run_ExtensionControls_ReachTheVariablesAndTheRunIsUnchanged,
/// "LT Y64 LP Tests"/Y64_ReportExt_RequestPageAndExtensionLocals: the triggers log through the shared trace.
#[test]
fn the_shared_trace_add_runs_with_its_table_off() {
    let o = trace_outcome(TRACE_ADD, STATIC_RUN);
    assert!(matches!(o, Outcome::Pass), "{o:?}");
}

#[test]
fn a_write_to_the_shared_traces_table_while_the_page_is_open_refuses() {
    let body = format!("L.WriteTable(true); {STATIC_RUN}");
    refused(
        &trace_outcome(TRACE_ADD, &body),
        "a write to the shared trace's table while the page is open",
    );
}

#[test]
fn another_add_body_keeps_the_refusal() {
    let other = TRACE_ADD.replace("Lines.Add(Line);", "Lines.Add(Line); Count += 1;");
    refused(&trace_outcome(&other, STATIC_RUN), TRIGGER_REFUSAL);
}
