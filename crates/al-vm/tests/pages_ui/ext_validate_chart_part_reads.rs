//! `Visible()` and `Editable()` of a chart CardPart another app's page extension adds, and of lines columns that declare
//! AutoFormatType, before a TestPage sets a control bound to a page variable (al-runner issue 10470). Corpus PR 2661
//! (pages/extensions/ModifyVariableControlLoadPartReads.al, the tests ModifyVariableControl_AfterChartPartReads_*) measures
//! that the read runs no trigger and the SetValue after it runs what it runs without it; the pass runs through assumption
//! `ext-validate-variable-control-after-chart-part-reads`. The refusal that needs a modal page handler is in
//! al-test-cli tests/suite/ext_validate_chart_part_reads_modal.rs, over the same two AL files.

use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_testkit::{AppSource, Built, text};

const PAGES: &str = include_str!("chart_part_pages.al");

const EXTENSIONS: &str = include_str!("chart_part_extensions.al");

fn run(routine: &str) -> (Result<String, Signal>, bool) {
    let pages = AppSource {
        id: "pages".into(),
        name: "pages".into(),
        dependencies: vec![],
        files: vec![("pages.al".into(), PAGES.into())],
    };
    let extensions = AppSource {
        id: "extensions".into(),
        name: "extensions".into(),
        dependencies: vec!["pages".into()],
        files: vec![("extensions.al".into(), EXTENSIONS.into())],
    };
    let built = Built::new(al_testkit::compile_apps(vec![pages, extensions]));
    assumptions::clear_hits();
    let mut built = built;
    let out = built.run_in("C", routine).map(|v| text(Ok(v)));
    let hit = assumptions::take_hits().contains(&Assumption::ExtValidateVariableControlAfterChartPartReads);
    (out, hit)
}

/// ModifyVariableControlLoadPartReads.al, ModifyVariableControl_AfterChartPartReads_OpenEdit_VisibleOfAddedVariableColumn,
/// _OpenEdit_VisibleOfChartPart, the AllReads cells, _OpenView_AllReads and their _FlagTrue_ cells: the read answers
/// what the column or card declares, runs no trigger, and the SetValue runs the page's OnValidate, the extension's
/// OnAfterValidate and no part trigger.
#[test]
fn a_read_of_a_chart_card_or_a_formatted_column_before_the_set_value_changes_nothing() {
    let set = "page.ViewBy;ext.after.ViewBy;Month[]";
    for (routine, read) in [
        ("ColumnsHidden", "false;false;"),
        ("ColumnsShown", "true;true;"),
        ("ChartHidden", "false;"),
        ("ChartShown", "true;"),
        ("EditableCardOpenEdit", "true;"),
        ("EditableCardOpenView", "false;"),
    ] {
        match run(routine) {
            (Ok(got), true) => assert_eq!(got, format!("{read}[]{set}"), "{routine}"),
            other => panic!("{routine}: expected a flagged result, got {other:?}"),
        }
    }
}

/// Not measured, so refused as on main: a host with no row, and `Editable()` of a card without actions or over a normal table.
#[test]
fn chart_card_reads_the_probe_does_not_measure_are_still_refused() {
    for routine in ["EmptyTable", "NoActionsEditable", "NormalEditable"] {
        match run(routine) {
            (Err(Signal::Unsupported(why)), false) => assert!(
                why.contains("on a control bound to a variable (not pinned)"),
                "{routine}: {why}"
            ),
            other => panic!("{routine}: expected a refusal, got {other:?}"),
        }
    }
}
