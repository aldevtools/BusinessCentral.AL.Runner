//! Which triggers a place of an object may declare: one table, "place -> the trigger names it accepts". A name outside
//! the list of its place is AL0162; a trigger in an enum, an enum extension, a permission set or a permission set
//! extension is the AL0104 and AL0198 pair, which [`member_order`] gives, and one in an interface is AL0612. A place
//! without a list here is not judged, and neither is a trigger that alc does not read ([`Unread::stops_before`]). A
//! name is compared with its quotes (6364 of corpus PR 2960).
//!
//! [`member_order`]: super::member_order
//!
//! Every list is the complete one: the AL compilers 16.2 (System package of the 27 series) and 30.0 (of the 29 series)
//! agree on it for every trigger name their own assemblies and Microsoft's apps hold. The must-not-compile cases that
//! pin a rejection of each place: tables 0318, 0320, 5500; table extension 5501; page 0317; page extension 0004, 0017,
//! 0018, 1241; page field control 2755, 2756; codeunit 0316, 0319; report 0321; report extension 5502; its
//! `modify` of a data item 1672; query 5503; xmlport 5504; request pages 0948, 0949, 5410, 6328-6330; kinds without
//! triggers 5505, 5506, 5508, 5509; interface 1776. Which names beyond those cases are accepted or rejected, and the
//! cases the pinned corpus does not hold yet: assumption `trigger-names-per-place`.

use super::member_order::Unread;
use super::push;
use crate::workspace::{Diagnostic, Workspace};
use al_builtins::assumptions::Assumption;
use al_syntax::{SyntaxKind, ast};
use std::collections::HashSet;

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

/// Kinds that have no triggers at all: the compiler stops reading the object at one, in the walk of [`member_order`].
///
/// [`member_order`]: super::member_order
pub(super) const NO_TRIGGERS: &[&str] = &["enum", "enumextension", "permissionset", "permissionsetextension"];

/// AL0612 at the name of each trigger of an interface that has a body (1776). The compiler gives it after its first
/// stage, so not in an app with an error of that stage (`syntax_errors`). A trigger with an attribute or a var
/// section, an event handler, and an interface whose procedure has a body give other errors too: not judged.
pub(super) fn check_interfaces(
    ws: &Workspace,
    objects: impl Iterator<Item = usize>,
    syntax_errors: &HashSet<usize>,
    out: &mut Vec<Diagnostic>,
) {
    for oi in objects.filter(|&oi| !syntax_errors.contains(&ws.objects[oi].app)) {
        let obj = ws.object_ast(oi);
        if obj.kind() != "interface" || obj.routines().any(|r| r.body().is_some()) {
            continue;
        }
        for t in obj.triggers() {
            let plain = t.body().is_some()
                && !t.is_event_handler()
                && t.attributes().next().is_none()
                && !t.syntax().children().any(|n| n.kind() == SyntaxKind::VarSection);
            if let Some(name) = t.written_name().filter(|_| plain) {
                let text = "An interface member must be a 'procedure'.";
                push(out, ws, ws.objects[oi].file, name.start, "AL0612", text.into());
            }
        }
    }
}

/// AL0162 at the name of each trigger that its place does not accept, up to where the compiler stops reading.
pub(super) fn check(ws: &Workspace, oi: usize, obj: &ast::Object, unread: &Unread, out: &mut Vec<Diagnostic>) {
    let _rests_on = Assumption::TriggerNamesPerPlace;
    let kind = obj.kind();
    let file = ws.objects[oi].file;
    let mut judge = |list: &[&str], triggers: &mut dyn Iterator<Item = ast::Routine>| {
        // A section's members of routine shape hold its procedures too.
        for t in triggers.filter(|t| t.syntax().kind() == SyntaxKind::Trigger) {
            // `trigger Variable::Event(..)` handles an event of a control add-in or .NET variable, not a trigger name.
            let Some(name) = t.written_name().filter(|_| !t.is_event_handler()) else {
                continue;
            };
            // The name with its quotes: `"OnRun"` is no trigger name.
            if list.iter().any(|l| l.eq_ignore_ascii_case(name.text)) || unread.stops_before(t.syntax()) {
                continue;
            }
            let text = format!(
                "'{}' is not a valid trigger for this object type. Check the object documentation for supported triggers.",
                name.text
            );
            push(out, ws, file, name.start, "AL0162", text);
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
