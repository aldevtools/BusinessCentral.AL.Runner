//! The request page of a report that two run-changing reportextensions of two apps with no dependency path between them extend,
//! each with OnOpenPage and OnClosePage and one field after the same base field (al-runner issue 7358; corpus
//! corpus:"RPT Indep Ext Tests"/IndependentApps_ReportOne_RequestPageOrder, corpus:"RPT Indep Ext Tests"/IndependentApps_ReportTwo_RequestPageOrder): the triggers run base first, then in the run
//! order, and the parameters text lists the report's fields, then the extensions' in that order. A flagged pass (assumption
//! `report-ext-independent-app-order`). Every neighbor shape runs as ordinary code (al-runner issue 10580), with the trace BC 28.5
//! gives, except a third extension that only extends the request page and SaveValues.

use super::reportext_xapp_order::run_marked;
use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;

/// What the generated objects differ in from the pinned shape.
#[derive(Clone, Copy, Default)]
struct Shape {
    /// The triggers of each extension's request page (default: OnOpenPage and OnClosePage that log).
    triggers: Option<&'static str>,
    /// More in the extension's field (default: nothing).
    field_extra: &'static str,
    /// The base field D's extension adds after (default: BaseOpt).
    d_anchor: Option<&'static str>,
    /// The log codeunit is not SingleInstance.
    plain_log: bool,
    /// The report's request page states SaveValues.
    save_values: bool,
    /// D's app depends on B's app.
    path: bool,
    /// The report's app also has a reportextension that only extends the request page.
    third: bool,
    /// The layout of the report's request page (default: the one field BaseOpt, as in the pin).
    base_layout: Option<&'static str>,
    /// The triggers of the report's request page (default: OnOpenPage and OnClosePage that log).
    base_triggers: Option<&'static str>,
    /// Properties of the report's request page (default: none).
    base_props: &'static str,
    /// The type of each extension's field variable (default: Boolean).
    ext_type: Option<&'static str>,
    /// An attribute on the log codeunit's procedure Add (default: none).
    add_attribute: &'static str,
    /// The body of the log codeunit's procedure Add (default: append the entry).
    add_body: Option<&'static str>,
    /// The test procedure's body (default: `PINNED_TEST`).
    test: Option<&'static str>,
    /// The request page handler's body (default: OK).
    handler: Option<&'static str>,
    /// Another procedure of the test codeunit (default: none).
    helper: &'static str,
}

const LOGGED: &str = "trigger OnOpenPage() begin Log.Add('{tag}:rp open'); end; trigger OnClosePage() begin Log.Add('{tag}:rp close'); end;";

/// The pinned base request page: one field, ApplicationArea and Caption (corpus:report:"RPT XA Indep One").
const BASE_LAYOUT: &str = "area(Content) { field(BaseOpt; BaseOptValue) { ApplicationArea = All; Caption = 'Base'; } }";

fn base(s: Shape) -> String {
    let single = if s.plain_log { "" } else { "SingleInstance = true;" };
    let save = if s.save_values {
        "SaveValues = true;"
    } else {
        s.base_props
    };
    let layout = s.base_layout.unwrap_or(BASE_LAYOUT);
    let triggers = s
        .base_triggers
        .unwrap_or("trigger OnOpenPage() begin Log.Add('base:rp open'); end; trigger OnClosePage() begin Log.Add('base:rp close'); end;");
    let attribute = s.add_attribute;
    let add = s.add_body.unwrap_or("L += E + ';';");
    let third = if s.third {
        r#"reportextension 63103 "XR Ext C" extends "XR Report" { requestpage { layout { addlast(Content) { field(CField; CValue) { } } } } var CValue: Boolean; }"#
    } else {
        ""
    };
    format!(
        r#"
table 63100 "XR Row" {{ fields {{ field(1; Id; Integer) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
codeunit 63101 "XR Log" {{ {single} var L: Text; {attribute} procedure Add(E: Text) begin {add} end; procedure Take(): Text var R: Text; begin R := L; L := ''; exit(R); end; }}
report 63102 "XR Report"
{{
    dataset {{ dataitem(Row; "XR Row") {{ }} }}
    requestpage
    {{
        {save}
        layout {{ {layout} }}
        {triggers}
    }}
    var Log: Codeunit "XR Log"; BaseOptValue: Boolean; OtherOptValue: Boolean;
}}
{third}
"#
    )
}

fn ext(id: u32, tag: &str, anchor: &str, s: Shape) -> String {
    let triggers = s.triggers.unwrap_or(LOGGED).replace("{tag}", tag);
    let extra = s.field_extra;
    let ty = s.ext_type.unwrap_or("Boolean");
    format!(
        r#"
reportextension {id} "XR Ext {tag}" extends "XR Report"
{{
    dataset {{ modify(Row) {{ trigger OnBeforePreDataItem() begin Log.Add('{tag}:pre'); end; }} }}
    requestpage
    {{
        layout {{ addafter({anchor}) {{ field({tag}Field; {tag}Value) {{ ApplicationArea = All; Caption = '{tag}'; {extra} }} }} }}
        {triggers}
    }}
    var Log: Codeunit "XR Log"; {tag}Value: {ty};
}}"#
    )
}

/// The pinned call: `Report.RunRequestPage(id)`, the handler calls OK only (corpus:"RPT Indep Ext Tests"/ObserveRequestPage,
/// corpus:"RPT Indep Ext Tests"/OneHandler, corpus:"RPT Indep Ext Tests"/TwoHandler).
const PINNED_TEST: &str = r#"
        Log.Take();
        P := Report.RunRequestPage(Report::"XR Report");
        Got := Log.Take();
        if Got <> 'base:rp open;B:rp open;D:rp open;base:rp close;B:rp close;D:rp close;' then
            Error('log: %1', Got);
        if StrPos(P, '<Field name="BaseOptValue">false</Field><Field name="BValue">false</Field><Field name="DValue">false</Field>') = 0 then
            Error('options: %1', P);"#;

fn test(s: Shape) -> String {
    let body = s.test.unwrap_or(PINNED_TEST);
    let handler = s.handler.unwrap_or("RP.OK().Invoke();");
    let helper = s.helper;
    format!(
        r#"
codeunit 63190 T
{{
    Subtype = Test;
    [Test] [HandlerFunctions('H')] procedure Run()
    var Log: Codeunit "XR Log"; R: Report "XR Report"; P: Text; Got: Text;
    begin
        {body}
    end;
    [RequestPageHandler] procedure H(var RP: TestRequestPage "XR Report")
    var Log: Codeunit "XR Log";
    begin
        {handler}
    end;
    {helper}
}}"#
    )
}

/// Runs the test with app B (`b_id`) and app D (`d_id`); app ids and names sort B before D.
fn run_shape(b_id: u32, d_id: u32, s: Shape) -> (Outcome, Vec<Assumption>) {
    let a = base(s);
    let b = ext(b_id, "B", "BaseOpt", s);
    let d = ext(d_id, "D", s.d_anchor.unwrap_or("BaseOpt"), s);
    let t = test(s);
    let d_deps: &[usize] = if s.path { &[0, 1] } else { &[0] };
    let names: Vec<String> = (0..4).map(|i| format!("app{i}")).collect();
    let (o, hits) = run_marked(&[(&a, &[]), (&b, &[0]), (&d, d_deps), (&t, &[0, 1, 2])], &names);
    let [(_, outcome)] = &o[..] else { panic!("{o:?}") };
    let hits = hits.into_iter().flat_map(|(_, h)| h).collect();
    (outcome.clone(), hits)
}

fn refused(o: &Outcome, why: &str) -> bool {
    matches!(o, Outcome::NotRun(r) if r.contains(why))
}

/// A base request page with a second field after the anchor.
const TWO_BASE_FIELDS: &str = "area(Content) { field(BaseOpt; BaseOptValue) { ApplicationArea = All; Caption = 'Base'; } field(OtherOpt; OtherOptValue) { ApplicationArea = All; } }";

#[test]
fn the_pinned_shape_runs_base_then_run_order_whatever_the_extension_ids() {
    // B's extension has the lower id and then the higher one: the order is the apps', not the ids'.
    for (b_id, d_id) in [(63110, 63120), (63130, 63111)] {
        let (o, hits) = run_shape(b_id, d_id, Shape::default());
        assert_eq!(o, Outcome::Pass, "{b_id} {d_id}");
        assert!(hits.is_empty(), "{hits:?}");
    }
}

/// The parameters text's fields, each with its value as written after its name.
fn options(fields: &[(&str, &str)]) -> String {
    fields
        .iter()
        .map(|(name, value)| format!("<Field name=\"{name}\"{value}"))
        .collect()
}

const FALSE: &str = ">false</Field>";

/// The call of `PINNED_TEST`, expecting the log `log` and the fields `fields`.
fn observed(log: &str, fields: &[(&str, &str)]) -> Option<&'static str> {
    let fields = options(fields);
    Some(Box::leak(
        format!(
            r#"
        Log.Take();
        P := Report.RunRequestPage(Report::"XR Report");
        Got := Log.Take();
        if Got <> '{log}' then
            Error('log: %1', Got);
        if StrPos(P, '{fields}') = 0 then
            Error('options: %1', P);"#
        )
        .into_boxed_str(),
    ))
}

/// The pinned log and fields.
const LOG: &str = "base:rp open;B:rp open;D:rp open;base:rp close;B:rp close;D:rp close;";
const FIELDS: &[(&str, &str)] = &[("BaseOptValue", FALSE), ("BValue", FALSE), ("DValue", FALSE)];
const WITH_OTHER: &[(&str, &str)] = &[
    ("BaseOptValue", FALSE),
    ("OtherOptValue", FALSE),
    ("BValue", FALSE),
    ("DValue", FALSE),
];

/// A measured shape: its name, the shape, and the log and fields BC showed.
type Measured<'a> = (&'a str, Shape, &'a str, &'a [(&'a str, &'a str)]);

/// Runs each shape and expects what BC showed: `log` and `fields` of its parameters text, as a flagged pass.
fn runs_as_measured(shapes: &[Measured]) {
    let wrong: Vec<String> = shapes
        .iter()
        .filter_map(|&(what, s, log, fields)| {
            let s = Shape {
                test: observed(log, fields),
                ..s
            };
            let (o, hits) = run_shape(63110, 63120, s);
            (o != Outcome::Pass || hits.is_empty()).then(|| format!("{what}: {o:?} {hits:?}"))
        })
        .collect();
    assert!(wrong.is_empty(), "{wrong:#?}");
}

fn triggers(t: &'static str) -> Shape {
    Shape {
        triggers: Some(t),
        ..Default::default()
    }
}

/// BC 28.5 cells 23 to 27; corpus PR 2655, RpxExtRequestPageTwoApps.al (on corpus master, not pinned).
#[test]
fn other_request_page_triggers_run() {
    let written: &[(&str, &str)] = &[
        ("BaseOptValue", FALSE),
        ("BValue", ">true</Field>"),
        ("DValue", ">true</Field>"),
    ];
    runs_as_measured(&[
        (
            "OnOpenPage alone",
            triggers("trigger OnOpenPage() begin Log.Add('{tag}:rp open'); end;"),
            "base:rp open;B:rp open;D:rp open;base:rp close;",
            FIELDS,
        ),
        (
            "with OnQueryClosePage",
            triggers(
                "trigger OnOpenPage() begin Log.Add('{tag}:rp open'); end; trigger OnClosePage() begin Log.Add('{tag}:rp close'); end; trigger OnQueryClosePage(CloseAction: Action): Boolean begin exit(true); end;",
            ),
            LOG,
            FIELDS,
        ),
        (
            "OnOpenPage writes the variable",
            triggers(
                "trigger OnOpenPage() begin {tag}Value := true; end; trigger OnClosePage() begin Log.Add('{tag}:rp close'); end;",
            ),
            "base:rp open;base:rp close;B:rp close;D:rp close;",
            written,
        ),
        (
            "OnOpenPage logs twice",
            triggers(
                "trigger OnOpenPage() begin Log.Add('{tag}:rp open'); Log.Add('again'); end; trigger OnClosePage() begin Log.Add('{tag}:rp close'); end;",
            ),
            "base:rp open;B:rp open;again;D:rp open;again;base:rp close;B:rp close;D:rp close;",
            FIELDS,
        ),
        (
            "OnOpenPage with a local",
            triggers(
                "trigger OnOpenPage() var X: Integer; begin Log.Add('{tag}:rp open'); end; trigger OnClosePage() begin Log.Add('{tag}:rp close'); end;",
            ),
            LOG,
            FIELDS,
        ),
    ]);
}

/// BC 28.5 cells 28 to 32 run; a third extension that only extends the request page and SaveValues stay refused (33, 34).
/// Corpus PR 2655, RpxExtRequestPageTwoApps.al (on corpus master, not pinned).
#[test]
fn neighbors_of_the_pinned_shape_run_or_keep_a_refusal() {
    let d = Shape::default();
    runs_as_measured(&[
        (
            "a field trigger",
            Shape {
                field_extra: "trigger OnValidate() begin end;",
                ..d
            },
            LOG,
            FIELDS,
        ),
        (
            "a field property",
            Shape {
                field_extra: "Visible = true;",
                ..d
            },
            LOG,
            FIELDS,
        ),
        (
            "another anchor",
            Shape {
                base_layout: Some(TWO_BASE_FIELDS),
                d_anchor: Some("OtherOpt"),
                ..d
            },
            LOG,
            WITH_OTHER,
        ),
        (
            "a log codeunit that is not SingleInstance",
            Shape { plain_log: true, ..d },
            "",
            FIELDS,
        ),
        (
            "a dependency path between the apps",
            Shape { path: true, ..d },
            LOG,
            FIELDS,
        ),
    ]);
    for (s, why) in [
        (Shape { third: true, ..d }, "does not change the run"),
        (Shape { save_values: true, ..d }, "a request page with SaveValues"),
    ] {
        let (o, _) = run_shape(63110, 63120, s);
        assert!(refused(&o, why), "{why}: {o:?}");
    }
}

/// BC 28.5 cells 35 to 45; corpus PR 2655, RpxExtRequestPageTwoApps.al (on corpus master, not pinned).
#[test]
fn a_base_request_page_or_callee_other_than_the_pinned_one_runs() {
    let d = Shape::default();
    let props = |p: &'static str| Shape { base_props: p, ..d };
    let base_triggers = |t: &'static str| Shape {
        base_triggers: Some(t),
        ..d
    };
    let layout = |l: &'static str| Shape {
        base_layout: Some(l),
        ..d
    };
    runs_as_measured(&[
        (
            "OnInit and OnQueryClosePage on the base",
            base_triggers(
                "trigger OnInit() begin Log.Add('base:init'); end; trigger OnOpenPage() begin Log.Add('base:rp open'); end; trigger OnQueryClosePage(CloseAction: Action): Boolean begin Log.Add('base:query'); exit(true); end; trigger OnClosePage() begin Log.Add('base:rp close'); end;",
            ),
            "base:init;base:rp open;B:rp open;D:rp open;base:query;base:rp close;B:rp close;D:rp close;",
            FIELDS,
        ),
        (
            "no trigger on the base",
            base_triggers(""),
            "B:rp open;D:rp open;B:rp close;D:rp close;",
            FIELDS,
        ),
        (
            "a base trigger that does more than log",
            base_triggers(
                "trigger OnOpenPage() begin BaseOptValue := true; end; trigger OnClosePage() begin Log.Add('base:rp close'); end;",
            ),
            "B:rp open;D:rp open;base:rp close;B:rp close;D:rp close;",
            &[("BaseOptValue", ">true</Field>"), ("BValue", FALSE), ("DValue", FALSE)],
        ),
        (
            "SourceTable on the base",
            props("SourceTable = \"XR Row\";"),
            LOG,
            FIELDS,
        ),
        (
            "SaveValues = false stated on the base",
            props("SaveValues = false;"),
            LOG,
            FIELDS,
        ),
        ("a second base field", layout(TWO_BASE_FIELDS), LOG, WITH_OTHER),
        (
            "the anchor inside a group",
            layout(
                "area(Content) { group(G) { field(BaseOpt; BaseOptValue) { ApplicationArea = All; Caption = 'Base'; } } }",
            ),
            LOG,
            FIELDS,
        ),
        (
            "a base field without Caption",
            layout("area(Content) { field(BaseOpt; BaseOptValue) { ApplicationArea = All; } }"),
            LOG,
            FIELDS,
        ),
        (
            "Integer extension fields",
            Shape {
                ext_type: Some("Integer"),
                ..d
            },
            LOG,
            &[
                ("BaseOptValue", FALSE),
                ("BValue", ">0</Field>"),
                ("DValue", ">0</Field>"),
            ],
        ),
        (
            "Text extension fields",
            Shape {
                ext_type: Some("Text[30]"),
                ..d
            },
            LOG,
            &[("BaseOptValue", FALSE), ("BValue", " />"), ("DValue", " />")],
        ),
        (
            "a callee with an attribute",
            Shape {
                add_attribute: "[NonDebuggable]",
                ..d
            },
            LOG,
            FIELDS,
        ),
    ]);
}

/// What the run-time gate (al-vm `pages/request_ok_only.rs`) says for every call, close and error it refuses.
const CALL_REFUSAL: &str = "pinned only: Report.RunRequestPage(id) closed by OK";

#[test]
fn a_call_close_or_error_other_than_the_pinned_one_refuses() {
    let shapes = [
        (
            "the handler logs before OK",
            Shape {
                handler: Some("Log.Add('h'); RP.OK().Invoke();"),
                ..Default::default()
            },
        ),
        (
            "the handler catches an error before OK",
            Shape {
                handler: Some("asserterror Error('x'); RP.OK().Invoke();"),
                ..Default::default()
            },
        ),
        (
            "the handler commits before OK",
            Shape {
                handler: Some("Commit(); RP.OK().Invoke();"),
                ..Default::default()
            },
        ),
        (
            "the handler calls OK through a helper procedure",
            Shape {
                handler: Some("DoOk(RP);"),
                helper: "procedure DoOk(var RP: TestRequestPage \"XR Report\") begin RP.OK().Invoke(); end;",
                ..Default::default()
            },
        ),
        (
            "the handler cancels",
            Shape {
                handler: Some("RP.Cancel().Invoke();"),
                ..Default::default()
            },
        ),
        (
            "the handler sets an extension field",
            Shape {
                handler: Some("RP.DField.SetValue(true); RP.OK().Invoke();"),
                ..Default::default()
            },
        ),
        (
            "the handler reads an extension field",
            Shape {
                handler: Some("Log.Add(RP.DField.Value); RP.OK().Invoke();"),
                ..Default::default()
            },
        ),
        (
            "the handler reads a caption",
            Shape {
                handler: Some("Log.Add(RP.BField.Caption); RP.OK().Invoke();"),
                ..Default::default()
            },
        ),
        (
            "Report.Run, the handler saves as XML",
            Shape {
                test: Some("Report.Run(Report::\"XR Report\");"),
                handler: Some("RP.SaveAsXml('p.xml', 'd.xml');"),
                ..Default::default()
            },
        ),
        (
            "a second RunRequestPage with the first one's parameters",
            Shape {
                test: Some(
                    "P := Report.RunRequestPage(Report::\"XR Report\"); P := Report.RunRequestPage(Report::\"XR Report\", P);",
                ),
                ..Default::default()
            },
        ),
        (
            "RunRequestPage of a report variable",
            Shape {
                test: Some("P := R.RunRequestPage();"),
                ..Default::default()
            },
        ),
        (
            "the procedure the base OnOpenPage calls raises an error",
            Shape {
                add_body: Some("if E = 'base:rp open' then Error('boom'); L += E + ';';"),
                ..Default::default()
            },
        ),
    ];
    let ran: Vec<String> = shapes
        .into_iter()
        .map(|(what, s)| (what, run_shape(63110, 63120, s).0))
        .filter(|(_, o)| !refused(o, CALL_REFUSAL))
        .map(|(what, o)| format!("{what}: {o:?}"))
        .collect();
    assert!(ran.is_empty(), "{ran:#?}");
}

#[test]
fn a_request_page_the_gate_does_not_admit_keeps_its_close_by_cancel() {
    // No trigger on the extensions' request pages: main's path, which a Cancel closes ('' parameters, the run gate stays off).
    let (o, hits) = run_shape(
        63110,
        63120,
        Shape {
            triggers: Some(""),
            handler: Some("RP.Cancel().Invoke();"),
            test: Some(
                "P := Report.RunRequestPage(Report::\"XR Report\"); if P <> '' then Error('parameters: %1', P);",
            ),
            ..Default::default()
        },
    );
    assert_eq!(o, Outcome::Pass);
    assert!(hits.is_empty(), "{hits:?}");
}
