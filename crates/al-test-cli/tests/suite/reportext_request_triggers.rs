//! Triggers on the request page of a run-changing reportextension of the report's own app (al-runner issues 6924 and 10580;
//! al-sema `lower/ext_request_page.rs`, al-vm `pages/request_ext_triggers.rs`): they run as ordinary code, whatever their bodies.
//! The order of the pinned kinds is corpus:"LT Y64 LP Tests"/Y64_ReportExt_RequestPageAndExtensionLocals. The other shapes
//! here were measured on a BC 28.5 standalone app (cells 1 to 22 below), and their corpus cases are on corpus master, not
//! pinned yet (PR 2655, RpxExtRequestPageShapes.al). Still refused: SaveValues, and an OnValidate that leaves another value in
//! its own control. Also the extension control on a base variable that no base control shows
//! (corpus:"LT W9 RpExt Controls"/Run_NoBaseControl_ReachesTheRun).

use crate::reportext_xapp_order::run_marked;
use al_builtins::assumptions::Assumption;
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

/// Fails unless the triggers logged exactly `log` since the last `Take`.
fn expect_log(log: &str) -> String {
    format!("Got := L.Take();\n  if Got <> '{log}' then Error('log %1', Got);")
}

/// `Report.RunModal`, then the trigger log `log`.
fn static_run(log: &str) -> String {
    format!("Report.RunModal(Report::\"R\", true); {}", expect_log(log))
}

/// The log of the pinned extension request page `PINNED_RP` and a run.
const PINNED_LOG: &str = "base open;ext open;base validate;ext after;base pre;ext pre note=;";

fn outcome(validate: &str, rp_props: &str, rp: &str, body: &str) -> Outcome {
    let src = format!("{COMMON}{}{}{}", report(validate, rp_props), extension(rp), tests(body));
    let o = outcomes(&src);
    let [(_, outcome)] = &o[..] else { panic!("{o:?}") };
    outcome.clone()
}

/// `outcome` of a run whose triggers call `Message('n')` once: the test fails unless the message is the only one.
fn notified(validate: &str, rp: &str, log: &str) -> Outcome {
    let test = tests(&format!(
        "{} if Msgs <> 'n;' then Error('messages %1', Msgs);",
        static_run(log)
    ))
    .replace("HandlerFunctions('H')", "HandlerFunctions('H,M')")
    .replace("var L: Codeunit \"Log\";\n", "var L: Codeunit \"Log\"; Msgs: Text;\n")
    .replace(
        "  [RequestPageHandler]",
        "  [MessageHandler] procedure M(Msg: Text[1024]) begin Msgs += Msg + ';'; end;\n  [RequestPageHandler]",
    );
    let src = format!("{COMMON}{}{}{test}", report(validate, ""), extension(rp));
    let o = outcomes(&src);
    let [(_, outcome)] = &o[..] else { panic!("{o:?}") };
    outcome.clone()
}

fn passes(o: &Outcome, what: &str) {
    assert!(matches!(o, Outcome::Pass), "{what}: {o:?}");
}

fn refused(o: &Outcome, why: &str) {
    assert!(
        matches!(o, Outcome::NotRun(r) if r.contains(why)),
        "expected a refusal with `{why}`, got {o:?}"
    );
}

const VALIDATE: &str = "L.Add('base validate');";

#[test]
fn the_pinned_kinds_run_in_the_pinned_order() {
    passes(&outcome(VALIDATE, "", PINNED_RP, &static_run(PINNED_LOG)), "pinned");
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
        let src = format!(
            "{COMMON}{with_proc}{}{}",
            extension(PINNED_RP),
            tests(&static_run(PINNED_LOG))
        );
        let o = outcomes(&src);
        let [(_, o)] = &o[..] else { panic!("{o:?}") };
        refused(o, "al-runner issue 11532");
    }
    let o = outcome(
        "L.Add('base validate'); Opt := true;",
        "",
        PINNED_RP,
        &static_run(PINNED_LOG),
    );
    passes(&o, "the same value");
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
    passes(&o, "veto");
}

/// A call on a report variable runs the page's triggers like a static call. BC 28.5 cells 1 to 4; corpus PR 2655 and
/// "W3 RpExt Probe"/RunModal_ExtProcedureBeforeRun_ReachesTriggers pin the variable calls.
#[test]
fn a_call_on_a_report_variable_runs_the_triggers() {
    let run = |call: &str, log: &str| {
        passes(
            &outcome(VALIDATE, "", PINNED_RP, &format!("{call} {}", expect_log(log))),
            call,
        );
    };
    run("Rep.RunModal();", PINNED_LOG);
    run(
        "Rep.SetNote('x'); Rep.RunModal();",
        "base open;ext open;base validate;ext after;base pre;ext pre note=x;",
    );
    run("Rep.Run();", PINNED_LOG);
    run(
        "Got := Rep.RunRequestPage(); if StrPos(Got, '<Field name=\"Opt\">true</Field>') = 0 then Error('parameters %1', Got);",
        "base open;ext open;base validate;ext after;",
    );
}

/// The handler's error reaches the caller after the open and validate triggers. BC 28.5 cell 5.
#[test]
fn an_error_while_the_page_is_open_reaches_the_caller() {
    let body = format!(
        "asserterror Report.RunModal(Report::\"R\", true); if GetLastErrorText() <> 'boom' then Error('error %1', GetLastErrorText()); {}",
        expect_log("base open;ext open;base validate;ext after;")
    );
    let src = format!(
        "{COMMON}{}{}{}",
        report(VALIDATE, ""),
        extension(PINNED_RP),
        tests_handled(&body, "RP.F1.SetValue(true); Error('boom');")
    );
    let o = outcomes(&src);
    let [(_, o)] = &o[..] else { panic!("{o:?}") };
    passes(o, "handler error");
}

/// Each extension body and trigger kind, with the trace BC 28.5 gives (cells 8 to 17; corpus PR 2655, RpxExtRequestPageShapes.al
/// cases Report_RequestPage_Ext*). A request page with SaveValues stays refused (cell 18).
#[test]
fn other_trigger_kinds_and_bodies_run() {
    const PLAIN: &str = "base open;base validate;base pre;ext pre note=;";
    let other = [
        // Cell 8: a body that writes a variable of the extension.
        ("trigger OnOpenPage() begin Flag := true; end;", PLAIN),
        // Cell 9: a builtin other than Format.
        (
            "trigger OnOpenPage() begin EL.Add(UpperCase('x')); end;",
            "base open;X;base validate;base pre;ext pre note=;",
        ),
        // Cell 10: a variable outside Format.
        (
            "trigger OnOpenPage() begin EL.Add(Note); end;",
            "base open;;base validate;base pre;ext pre note=;",
        ),
        // Cell 11: a procedure of the extension outside its request page.
        (
            "trigger OnOpenPage() begin SetNote('x'); end;",
            "base open;base validate;base pre;ext pre note=x;",
        ),
        // Cells 12 and 13: other trigger kinds.
        (
            "trigger OnQueryClosePage(CloseAction: Action): Boolean begin exit(true); end;",
            PLAIN,
        ),
        (
            "layout { addlast(Content) { field(X; Note) { ApplicationArea = All; trigger OnValidate() begin EL.Add('v'); end; } } }",
            PLAIN,
        ),
        // Cells 15 and 16: a codeunit procedure that replaces the log.
        (
            "trigger OnOpenPage() begin EL.Put('x'); end;",
            "xbase validate;base pre;ext pre note=;",
        ),
        (
            "trigger OnOpenPage() begin P('x'); end; local procedure P(W: Text) var Lg: Codeunit \"Log\"; begin Lg.Put(W); end;",
            "xbase validate;base pre;ext pre note=;",
        ),
        // Cell 17: a request page procedure with a var parameter.
        (
            "trigger OnOpenPage() var T: Text; begin P(T); end; local procedure P(var W: Text) begin end;",
            PLAIN,
        ),
    ];
    for (rp, log) in other {
        passes(&outcome(VALIDATE, "", rp, &static_run(log)), rp);
    }
    // Cell 14: a message from the extension's OnOpenPage.
    passes(
        &notified(VALIDATE, "trigger OnOpenPage() begin EL.Notify(); end;", PLAIN),
        "message",
    );
    refused(
        &outcome(VALIDATE, "SaveValues = true;", PINNED_RP, &static_run(PINNED_LOG)),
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

/// The base field's OnValidate with the bodies of BC 28.5 cells 19 to 22 (corpus PR 2655, Report_RequestPage_OnValidate*): a
/// message and a replaced log run (20, 21); a body that leaves another value in the control's variable refuses, since BC runs
/// it twice (19, 22; al-runner issue 11532).
#[test]
fn base_trigger_bodies_run_unless_they_rewrite_the_control() {
    passes(
        &notified(
            "L.Notify();",
            PINNED_RP,
            "base open;ext open;ext after;base pre;ext pre note=;",
        ),
        "message",
    );
    let o = outcome(
        "L.Put('x');",
        "",
        PINNED_RP,
        &static_run("xext after;base pre;ext pre note=;"),
    );
    passes(&o, "replaced log");
    for (validate, rp_props) in [
        ("Opt := false;", ""),
        ("BP();", "local procedure BP() begin Opt := false; end;"),
    ] {
        let o = outcome(validate, rp_props, PINNED_RP, &static_run(PINNED_LOG));
        refused(&o, "al-runner issue 11532");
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
    let o = trace_outcome(TRACE_ADD, &static_run(PINNED_LOG));
    passes(&o, "table off");
}

/// The trace writes its table while the page is open (BC 28.5 cell 6).
#[test]
fn a_write_to_the_shared_traces_table_while_the_page_is_open_runs() {
    let body = format!("L.WriteTable(true); {}", static_run(PINNED_LOG));
    passes(&trace_outcome(TRACE_ADD, &body), "table on");
}

/// The log callee's body does not decide (BC 28.5 cell 7).
#[test]
fn another_add_body_runs() {
    let other = TRACE_ADD.replace("Lines.Add(Line);", "Lines.Add(Line); Count += 1;");
    passes(&trace_outcome(&other, &static_run(PINNED_LOG)), "counting Add");
}

/// Lookup, AssistEdit and DrillDown of a field the extension adds are corpus PR 2391 `N1_Kind_*`, not pinned: a run of a page
/// that declares one is a flagged pass, and so is an AssistEdit of a base field, which runs OnAfterGetCurrRecord once more.
#[test]
fn an_unpinned_field_trigger_of_the_extension_flags_the_run() {
    let flagged = |rp: &str, handler: &str| {
        let src = format!(
            "{COMMON}{}{}{}",
            // The base field F1 gets an OnAssistEdit, for the handler to invoke.
            report(VALIDATE, "").replace(
                "trigger OnValidate()",
                "trigger OnAssistEdit() begin end; trigger OnValidate()"
            ),
            extension(rp),
            tests_handled("Report.RunModal(Report::\"R\", true);", handler)
        );
        let (o, hits) = run_marked(&[(&src, &[])], &["app".to_string()]);
        let [(_, outcome)] = &o[..] else { panic!("{o:?}") };
        passes(outcome, rp);
        let hits: Vec<Assumption> = hits.into_iter().flat_map(|(_, h)| h).collect();
        assert!(hits.contains(&Assumption::RpextRequestPageSteps), "{rp}: {hits:?}");
    };
    for trigger in [
        "OnLookup(var T: Text): Boolean begin exit(false); end;",
        "OnAssistEdit() begin end;",
        "OnDrillDown() begin end;",
    ] {
        let rp = format!(
            "layout {{ addlast(Content) {{ field(X; Note) {{ ApplicationArea = All; trigger {trigger} }} }} }}"
        );
        flagged(&rp, "RP.OK().Invoke();");
    }
    flagged(
        "trigger OnOpenPage() begin end;",
        "RP.F1.AssistEdit(); RP.OK().Invoke();",
    );
}

/// Runs `src` and fails unless its one test passed as a step of `rpext-request-page-steps`.
fn flagged_pass(src: &str, what: &str) {
    let (o, hits) = run_marked(&[(src, &[])], &["app".to_string()]);
    let [(_, outcome)] = &o[..] else { panic!("{o:?}") };
    passes(outcome, what);
    let hits: Vec<Assumption> = hits.into_iter().flat_map(|(_, h)| h).collect();
    assert!(hits.contains(&Assumption::RpextRequestPageSteps), "{what}: {hits:?}");
}

/// A report without extension: an OnClosePage error at a page left open, and at OK for a report variable and RunRequestPage, is
/// the closing error (corpus PR 2966 `NoExt_OnClosePageError_*`).
#[test]
fn an_on_close_page_error_without_extension_closes_the_page_in_every_measured_form() {
    let base = report("", "").replace(
        "trigger OnOpenPage() begin L.Add('base open'); end;",
        "trigger OnClosePage() begin Error('boom'); end;",
    );
    for (call, handler) in [
        ("Report.RunModal(Report::\"R\")", ""),
        ("Rep.RunModal()", ""),
        ("Rep.RunModal()", "RP.OK().Invoke();"),
        ("Got := Report.RunRequestPage(Report::\"R\")", "RP.OK().Invoke();"),
    ] {
        let body = format!(
            "asserterror {call}; if GetLastErrorText() <> 'One or more errors occurred while closing the page.\\\\boom' then \
             Error(GetLastErrorText());"
        );
        flagged_pass(&format!("{COMMON}{base}{}", tests_handled(&body, handler)), call);
    }
}

/// An OnQueryClosePage error at OK, Cancel or a page left open shows as a message and the report runs, without and with an
/// extension (corpus PR 2966 `NoExt_QueryCloseError_*`, `ExtQuery_ExtQueryCloseError_*`).
#[test]
fn a_query_close_error_shows_a_message_and_the_report_runs() {
    let raising = "trigger OnQueryClosePage(A: Action): Boolean begin Error('q boom'); end;";
    let base = report("", "").replace("trigger OnOpenPage()", &format!("{raising} trigger OnOpenPage()"));
    let plain = report("", "");
    for (handler, log) in [
        ("RP.OK().Invoke();", "base open;msg:q boom;msg:q boom;base pre;"),
        ("RP.Cancel().Invoke();", "base open;msg:q boom;msg:q boom;base pre;"),
        ("", "base open;msg:q boom;base pre;"),
    ] {
        let body = format!(
            "Report.RunModal(Report::\"R\"); if GetLastErrorText() <> 'q boom' then Error(GetLastErrorText()); \
             Got := L.Take(); if Got <> '{log}' then Error('log %1', Got);"
        );
        let test = tests_handled(&body, handler)
            .replace("HandlerFunctions('H')", "HandlerFunctions('H,M')")
            .replace(
                "  [RequestPageHandler]",
                "  [MessageHandler] procedure M(Msg: Text[1024]) begin L.Add('msg:' + Msg); end;\n  [RequestPageHandler]",
            );
        flagged_pass(&format!("{COMMON}{base}{test}"), handler);
        let ext_test = test.replace("base pre;'", "base pre;ext pre note=;'");
        flagged_pass(&format!("{COMMON}{plain}{}{ext_test}", extension(raising)), handler);
    }
}

/// An AssistEdit runs the report's OnAfterGetCurrRecord and then the extension's, with and without a source table, and the
/// report's alone without an extension (corpus PR 2966 `AssistEdit_BothTriggers*`, `AssistEdit_ReportTrigger_NoExt`). A
/// source-table page where the extension alone declares the trigger is refused.
#[test]
fn an_assist_edit_reruns_after_get_current_record_in_each_declaration() {
    let own = "trigger OnAfterGetCurrRecord() begin L.Add('bag'); end; ";
    let ext = "trigger OnAfterGetCurrRecord() begin E.Add('eag'); end;";
    for (source, own, ext, log) in [
        (false, own, Some(ext), "bag;eag;bag;eag;"),
        (true, own, Some(ext), "bag;eag;bag;eag;"),
        (true, "", Some(ext), "eag;eag;"),
        (false, own, None, "bag;bag;"),
    ] {
        let source = if source { "SourceTable = \"Row\";" } else { "" };
        let base = report("", source).replace("trigger OnValidate() begin  end;", "trigger OnAssistEdit() begin end;");
        let base = base.replace(
            "trigger OnOpenPage() begin L.Add('base open'); end;",
            &format!("{own}trigger OnOpenPage() begin end;"),
        );
        let body = format!(
            "Row.Id := 1; Row.Insert(); Commit(); Report.RunModal(Report::\"R\"); Got := L.Take(); \
             if Got <> '{log}base pre;{}' then Error('log %1', Got);",
            if ext.is_some() { "ext pre note=;" } else { "" }
        );
        let test = tests_handled(&body, "RP.F1.AssistEdit(); RP.OK().Invoke();").replace(
            "var L: Codeunit \"Log\";",
            "var L: Codeunit \"Log\"; Row: Record \"Row\";",
        );
        let ext = ext.map_or(String::new(), |t| {
            extension(t).replace("var EL:", "var E: Codeunit \"Log\"; EL:")
        });
        let src = format!("{COMMON}{base}{ext}{test}");
        if source.is_empty() || !own.is_empty() {
            flagged_pass(&src, log);
        } else {
            let o = outcomes(&src);
            let [(_, outcome)] = &o[..] else { panic!("{o:?}") };
            refused(outcome, "OnAfterGetCurrRecord on the extension's request page");
        }
    }
}

/// BC 27.5 and 28.5, standalone app: an AssistEdit also reruns the report's own OnAfterGetCurrRecord.
#[test]
fn an_assist_edit_reruns_the_reports_own_after_get_current_record() {
    let src = format!(
        r#"{COMMON}{}{}{}"#,
        report("", "")
            .replace("trigger OnValidate() begin  end;", "trigger OnAssistEdit() begin end;",)
            .replace(
                "trigger OnOpenPage()",
                "trigger OnAfterGetCurrRecord() begin L.Add('bag'); end; trigger OnOpenPage()",
            ),
        extension("trigger OnOpenPage() begin end;"),
        tests_handled(
            "Report.RunModal(Report::\"R\"); Got := L.Take(); if Got <> 'base open;bag;bag;base pre;ext pre note=;' then Error('log %1', Got);",
            "RP.F1.AssistEdit(); RP.OK().Invoke();",
        )
    );
    let o = outcomes(&src);
    let [(_, outcome)] = &o[..] else { panic!("{o:?}") };
    passes(outcome, "assist edit");
}

/// BC 27.5 and 28.5, standalone app: the handler's error stays, and the OnQueryClosePage error of the platform's close is a message.
#[test]
fn a_query_close_error_after_a_handler_error_is_shown_as_a_message() {
    let test = tests_handled(
        "asserterror Report.RunModal(Report::\"R\"); if GetLastErrorText() <> 'handler boom' then Error(GetLastErrorText()); Got := L.Take(); if Got <> 'base open;msg:q boom;' then Error('log %1', Got);",
        "Error('handler boom');",
    )
    .replace("HandlerFunctions('H')", "HandlerFunctions('H,M')")
    .replace(
        "  [RequestPageHandler]",
        "  [MessageHandler] procedure M(Msg: Text[1024]) begin L.Add('msg:' + Msg); end;\n  [RequestPageHandler]",
    );
    let src = format!(
        "{COMMON}{}{}{test}",
        report("", ""),
        extension("trigger OnQueryClosePage(A: Action): Boolean begin Error('q boom'); end;")
    );
    let o = outcomes(&src);
    let [(_, outcome)] = &o[..] else { panic!("{o:?}") };
    passes(outcome, "query close message");
}

/// The unhandled message of an OnQueryClosePage error ends the handler (corpus PR 2391 N1_Err_Ext1_ErrorQuery_OK). A handler that
/// catches that error and ends with another one, also with the same text, is not measured and keeps main's refusal.
#[test]
fn a_handler_that_caught_the_query_close_message_is_refused() {
    let ext = extension("trigger OnQueryClosePage(A: Action): Boolean begin Error('q boom'); end;");
    let body = "asserterror Report.RunModal(Report::\"R\"); \
                if GetLastErrorText() <> 'Unhandled UI: Message q boom' then Error(GetLastErrorText());";
    let src = |handler: &str| format!("{COMMON}{}{ext}{}", report("", ""), tests_handled(body, handler));
    flagged_pass(&src("RP.OK().Invoke();"), "the query's own message");
    for handler in [
        "asserterror RP.OK().Invoke(); Message('q boom');",
        "asserterror RP.Cancel().Invoke(); Message('q boom');",
        "asserterror RP.OK().Invoke(); RP.OK().Invoke();",
    ] {
        let o = outcomes(&src(handler));
        let [(_, outcome)] = &o[..] else { panic!("{o:?}") };
        refused(
            outcome,
            "a request page handler error with an error in OnQueryClosePage",
        );
    }
}

/// BC runs the report after a RunRequestPage whose page closed with an OnQueryClosePage error (corpus PR 2966
/// `ExtQuery_ExtQueryCloseError_RunRequestPage_Ok`). The runner does not, so it keeps main's refusal.
#[test]
fn a_run_request_page_with_a_query_close_error_is_refused() {
    let test = tests_handled("Got := Report.RunRequestPage(Report::\"R\");", "RP.OK().Invoke();")
        .replace("HandlerFunctions('H')", "HandlerFunctions('H,M')")
        .replace(
            "  [RequestPageHandler]",
            "  [MessageHandler] procedure M(Msg: Text[1024]) begin end;\n  [RequestPageHandler]",
        );
    let src = format!(
        "{COMMON}{}{}{test}",
        report("", ""),
        extension("trigger OnQueryClosePage(A: Action): Boolean begin Error('q boom'); end;")
    );
    let o = outcomes(&src);
    let [(_, outcome)] = &o[..] else { panic!("{o:?}") };
    refused(outcome, "an OnQueryClosePage that raises");
}
