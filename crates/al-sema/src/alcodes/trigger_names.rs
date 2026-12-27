//! Which triggers a place of an object may declare: one table, "place -> the trigger names it accepts". A name outside
//! the list of its place is AL0162; a trigger in an enum, an enum extension, a permission set or a permission set
//! extension is the AL0104 and AL0198 pair, and one in an interface is AL0612. A place without a list here is not judged.
//!
//! Every list is the complete one: the AL compilers 16.2 (System package of the 27 series) and 30.0 (of the 29 series)
//! agree on it for every trigger name their own assemblies and Microsoft's apps hold. The must-not-compile cases that
//! pin a rejection of each place: tables 0318, 0320, 5500; table extension 5501; page 0317; page extension 0004, 0017,
//! 0018, 1241; page field control 2755, 2756; codeunit 0316, 0319; report 0321; report extension 5502; its
//! `modify` of a data item 1672; query 5503; xmlport 5504; request pages 0948, 0949, 5410, 6328-6330; kinds without
//! triggers 5505, 5506, 5508, 5509; interface 1776. Which names beyond those cases are accepted or rejected, and the
//! cases the pinned corpus does not hold yet: assumption `trigger-names-per-place`.

use super::{offset_of, push};
use crate::workspace::{Diagnostic, Workspace};
use al_builtins::assumptions::Assumption;
use al_syntax::{SyntaxKind, ast};

const PAGE: &[&str] = &[
    "OnAfterGetCurrRecord",
    "OnAfterGetRecord",
    "OnClosePage",
    "OnDeleteRecord",
    "OnFindRecord",
    "OnInit",
    "OnInsertRecord",
    "OnModifyRecord",
    "OnNewRecord",
    "OnNextRecord",
    "OnOpenPage",
    "OnPageBackgroundTaskCompleted",
    "OnPageBackgroundTaskError",
    "OnQueryClosePage",
];

/// A page extension and the request page of a report extension: [`PAGE`] without OnInit, OnFindRecord and OnNextRecord.
const PAGE_EXTENSION: &[&str] = &[
    "OnAfterGetCurrRecord",
    "OnAfterGetRecord",
    "OnClosePage",
    "OnDeleteRecord",
    "OnInsertRecord",
    "OnModifyRecord",
    "OnNewRecord",
    "OnOpenPage",
    "OnPageBackgroundTaskCompleted",
    "OnPageBackgroundTaskError",
    "OnQueryClosePage",
];

/// A field control of a page's `layout`.
const PAGE_FIELD: &[&str] = &[
    "OnAfterLookup",
    "OnAssistEdit",
    "OnControlAddIn",
    "OnDrillDown",
    "OnLookup",
    "OnValidate",
];

const TABLE: &[&str] = &["OnDelete", "OnInsert", "OnModify", "OnRename"];

const TABLE_EXTENSION: &[&str] = &[
    "OnAfterDelete",
    "OnAfterInsert",
    "OnAfterModify",
    "OnAfterRename",
    "OnBeforeDelete",
    "OnBeforeInsert",
    "OnBeforeModify",
    "OnBeforeRename",
    "OnDelete",
    "OnInsert",
    "OnModify",
    "OnRename",
];

const CODEUNIT: &[&str] = &[
    "OnAfterTestRun",
    "OnBeforeTestRun",
    "OnCheckPreconditionsPerCompany",
    "OnCheckPreconditionsPerDatabase",
    "OnInstallAppPerCompany",
    "OnInstallAppPerDatabase",
    "OnRun",
    "OnUpgradePerCompany",
    "OnUpgradePerDatabase",
    "OnValidateUpgradePerCompany",
    "OnValidateUpgradePerDatabase",
];

const REPORT: &[&str] = &["OnInitReport", "OnPostReport", "OnPreRendering", "OnPreReport"];

const REPORT_EXTENSION: &[&str] = &["OnPostReport", "OnPreRendering", "OnPreReport"];

/// A `modify` of a data item in a report extension's `dataset`.
const REPORT_EXTENSION_MODIFY: &[&str] = &[
    "OnAfterAfterGetRecord",
    "OnAfterPostDataItem",
    "OnAfterPreDataItem",
    "OnBeforeAfterGetRecord",
    "OnBeforePostDataItem",
    "OnBeforePreDataItem",
];

const QUERY: &[&str] = &["OnBeforeOpen"];

const XMLPORT: &[&str] = &["OnInitXmlPort", "OnPostXmlPort", "OnPreXmlPort"];

/// The triggers of the object itself, by its keyword.
fn object_list(kind: &str) -> Option<&'static [&'static str]> {
    Some(match kind {
        "table" => TABLE,
        "tableextension" => TABLE_EXTENSION,
        "page" => PAGE,
        "pageextension" => PAGE_EXTENSION,
        "codeunit" => CODEUNIT,
        "report" => REPORT,
        "reportextension" => REPORT_EXTENSION,
        "query" => QUERY,
        "xmlport" => XMLPORT,
        _ => return None,
    })
}

fn request_page_list(kind: &str) -> Option<&'static [&'static str]> {
    match kind {
        "report" | "xmlport" => Some(PAGE),
        "reportextension" => Some(PAGE_EXTENSION),
        _ => None,
    }
}

/// Kinds that have no triggers at all: the compiler's parser stops at one.
const NO_TRIGGERS: &[&str] = &["enum", "enumextension", "permissionset", "permissionsetextension"];

pub(super) fn check(ws: &Workspace, oi: usize, obj: &ast::Object, out: &mut Vec<Diagnostic>) {
    let _rests_on = Assumption::TriggerNamesPerPlace;
    let kind = obj.kind();
    let file = ws.objects[oi].file;
    let at = |t: &ast::Routine| t.keyword_offset().unwrap_or_else(|| offset_of(t.syntax()));
    if NO_TRIGGERS.contains(&kind.as_str()) {
        // Once: the compiler skips the rest of the object (5505, 5506, 5508, 5509).
        if let Some(t) = obj.triggers().next() {
            push(out, ws, file, at(&t), "AL0104", "Syntax error, '}' expected".into());
            push(
                out,
                ws,
                file,
                at(&t),
                "AL0198",
                "Expected one of the application object keywords".into(),
            );
        }
        return;
    }
    if kind == "interface" {
        for t in obj.triggers() {
            push(
                out,
                ws,
                file,
                at(&t),
                "AL0612",
                "An interface member must be a 'procedure'.".into(),
            );
        }
        return;
    }
    let mut judge = |list: &[&str], triggers: &mut dyn Iterator<Item = ast::Routine>| {
        // A section's members of routine shape hold its procedures too.
        for t in triggers.filter(|t| t.syntax().kind() == SyntaxKind::Trigger) {
            let name = t.name();
            // `trigger Variable::Event(..)` handles an event of a control add-in or .NET variable, not a trigger name.
            if name.contains("::") || list.iter().any(|l| l.eq_ignore_ascii_case(&name)) {
                continue;
            }
            let text = format!(
                "'{name}' is not a valid trigger for this object type. Check the object documentation for supported triggers."
            );
            push(out, ws, file, at(&t), "AL0162", text);
        }
    };
    if let Some(list) = object_list(&kind) {
        judge(list, &mut obj.triggers());
    }
    for section in obj.sections() {
        let name = section.name().to_ascii_lowercase();
        match (kind.as_str(), name.as_str()) {
            (_, "requestpage") => {
                if let Some(list) = request_page_list(&kind) {
                    judge(list, &mut section.triggers());
                }
            }
            ("page", "layout") => {
                for control in al_syntax::ast::sections_in(section.syntax()) {
                    if control.name().eq_ignore_ascii_case("field") {
                        judge(PAGE_FIELD, &mut control.triggers());
                    }
                }
            }
            ("reportextension", "dataset") => {
                for modify in section.sections() {
                    if modify.name().eq_ignore_ascii_case("modify") {
                        judge(REPORT_EXTENSION_MODIFY, &mut modify.triggers());
                    }
                }
            }
            _ => {}
        }
    }
}
