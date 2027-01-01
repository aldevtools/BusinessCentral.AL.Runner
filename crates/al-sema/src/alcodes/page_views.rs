//! AL0537 for views on a page that is not a List (al-runner issue 10399) and AL0577 for a view that changes the layout
//! without `SharedLayout = false` (issue 10398). The AL compilers of BC 27, 28 and 29 measured them the same (corpus pull
//! request 2009, assumption `page-member-rules`):
//!
//! - AL0537, once, at the `views` keyword of a page whose `PageType` is absent or one of the 18 of [`NOT_LIST`], in any
//!   letter case (4764), when the section holds a view (4730 to 4750 and 4767; an empty `views` compiles), and of a page
//!   extension or page customization of such a page of the same app when its `views` holds an add block, an empty one
//!   too: addfirst, addlast, addafter and addbefore in both (4719, 4751 to 4759 on a Card page or one without
//!   `PageType`, 4762, 4763, 4766, 4768 and 4769 on each other type; addafter and addbefore also give AL0533 at the
//!   anchor, and the four types that cannot be extended AL0454 or AL0564, which are not ours). `PageType = list` compiles
//!   (tests/al-language/pages/view-layout/ViewsThatCompile.al). An extension of a page of another app is not judged
//!   (4770, 4771, 4773 and 4774 measure List pages, which compile). Nor is an extension's `views` that only modifies.
//! - AL0577 at the `layout` keyword of a view, of a page of any type or added by an extension or customization of a page
//!   of any type of the same app or of a List page of another app (4770 and 4771, page Languages of the System
//!   Application; 4773, page "Customer List" of the Base Application; 4774, a List page of cross-app fixture A, an app
//!   that is not Microsoft's) with any `add` block, whose `SharedLayout` is
//!   absent or `true` in any letter case (4717, 4718, 4720 to 4729, 4750, 4767 to 4771, 4773, 4774; an empty `layout`
//!   counts; the message names the view without its quotes, 4771). A view with filters only compiles, and so does
//!   `SharedLayout = false` with a layout in any letter case (tests/al-language/pages/view-layout, 4771). For a page of
//!   another app the shape is the base page's `PageType`: three apps measured the same, so the app of a List page does
//!   not change the answer, while no case measures a page of another app that is not a List, which is not judged when the
//!   workspace holds it. A page the workspace does not hold has no `PageType` to read and gets the AL0577 of the List
//!   pages (al-runner issue 12907): of a page that does not exist the compiler rejects the object anyway. Nor is
//!   a `SharedLayout` that is no `true` or `false`, a view with more than one `layout` or `SharedLayout`, or with a
//!   property after its `layout`.
//!
//! Neither is judged in an app in which member order finds an error (the AL0104 and AL0198 pair or AL0926): alc gives
//! no AL0537 and no AL0577 there, also for a page or view before the error (corpus pull request 1992, 4438-4462;
//! alcodes.rs `check_workspace_parts`).

use super::{offset_of, push};
use crate::workspace::{Diagnostic, Workspace};
use al_builtins::assumptions::Assumption;
use al_syntax::ast;

/// The page types that reject views (4730 to 4747).
// behavior-coverage: validation-only begin
#[rustfmt::skip]
const NOT_LIST: &[&str] = &[
    "API", "Card", "CardPart", "ConfigurationDialog", "ConfirmationDialog", "Document", "HeadlinePart", "ListPart",
    "ListPlus", "NavigatePage", "PromptDialog", "ReportPreview", "ReportProcessingOnly", "RoleCenter", "StandardDialog",
    "UserControlHost", "Worksheet", "XmlPort",
];
// behavior-coverage: validation-only end

/// AL0537 and AL0577 for the `views` section of page, page extension or page customization `oi`.
pub(super) fn check(ws: &Workspace, oi: usize, obj: &ast::Object, out: &mut Vec<Diagnostic>) {
    let kind = obj.kind();
    let page = kind == "page";
    if !page && kind != "pageextension" && kind != "pagecustomization" {
        return;
    }
    let Some(views) = obj.sections().find(|s| section_is(s, "views")) else {
        return;
    };
    let _rests_on = Assumption::PageMemberRules;
    let file = ws.objects[oi].file;
    let adds = |s: &ast::Section| {
        ["addfirst", "addlast", "addafter", "addbefore"]
            .iter()
            .any(|k| section_is(s, k))
    };
    let in_view = |s: &ast::Section| section_is(s, "view");
    // The page the views go on, the views the section declares or adds, and whether the section needs a List page: a
    // page's view does, and so does an extension's add block, an empty one too.
    let (base, new_views, needs_list) = if page {
        let new_views: Vec<ast::Section> = views.sections().filter(in_view).collect();
        let needs_list = !new_views.is_empty();
        (Some(oi), new_views, needs_list)
    } else {
        let blocks: Vec<ast::Section> = views.sections().filter(adds).collect();
        let new_views = blocks.iter().flat_map(|a| a.sections().filter(in_view)).collect();
        (ws.base_page(oi), new_views, !blocks.is_empty())
    };
    let same_app = base.is_some_and(|b| ws.objects[b].app == ws.objects[oi].app);
    if same_app && needs_list && base.is_some_and(|b| not_list(ws, b)) {
        let message = "Declaring views is only supported on pages of type List.".to_string();
        push(out, ws, file, offset_of(views.syntax()), "AL0537", message);
    }
    // A List page of another app: cases 4770 and 4771 (the System Application), 4773 (the Base Application) and 4774
    // (cross-app fixture A). A page the workspace does not hold is one of another app too: the must-not-compile check
    // loads neither Microsoft app, so 4770, 4771 and 4773 have no base page there.
    if same_app || base.is_none_or(|b| is_list(ws, b)) {
        for view in &new_views {
            shared_layout(ws, file, view, out);
        }
    }
}

/// How a property is set among the properties of a body.
enum Setting {
    Absent,
    Once(String),
    Repeated,
}

/// How property `name` is set among `props`.
fn setting(mut props: impl Iterator<Item = ast::Property>, name: &str) -> Setting {
    let mut found = props.by_ref().filter(|p| p.name().eq_ignore_ascii_case(name));
    match (found.next(), found.next()) {
        (None, _) => Setting::Absent,
        (Some(p), None) => Setting::Once(p.value_text()),
        _ => Setting::Repeated,
    }
}

/// Whether page `page`'s `PageType` is absent or one of [`NOT_LIST`].
fn not_list(ws: &Workspace, page: usize) -> bool {
    match setting(ws.object_ast(page).properties(), "PageType") {
        Setting::Absent => true,
        Setting::Once(t) => NOT_LIST.iter().any(|n| n.eq_ignore_ascii_case(&t)),
        Setting::Repeated => false,
    }
}

/// Whether page `page`'s `PageType` is `List`.
fn is_list(ws: &Workspace, page: usize) -> bool {
    matches!(setting(ws.object_ast(page).properties(), "PageType"), Setting::Once(t) if t.eq_ignore_ascii_case("List"))
}

/// AL0577 for `view` when it has a `layout` and its `SharedLayout` is absent or `true`.
fn shared_layout(ws: &Workspace, file: usize, view: &ast::Section, out: &mut Vec<Diagnostic>) {
    let layouts: Vec<ast::Section> = view.sections().filter(|s| section_is(s, "layout")).collect();
    let [layout] = layouts.as_slice() else { return };
    let end = layout.syntax().text_range().end();
    if view.properties().any(|p| p.syntax().text_range().start() >= end) {
        return;
    }
    let unshared = match setting(view.properties(), "SharedLayout") {
        Setting::Absent => true,
        Setting::Once(v) => v.eq_ignore_ascii_case("true"),
        Setting::Repeated => false,
    };
    if unshared {
        let name = view.args().into_iter().next().unwrap_or_default();
        let message = format!(
            "The view '{name}' cannot define layout changes because its property 'SharedLayout' is not set to false."
        );
        push(out, ws, file, offset_of(layout.syntax()), "AL0577", message);
    }
}

fn section_is(s: &ast::Section, keyword: &str) -> bool {
    s.name().eq_ignore_ascii_case(keyword)
}
