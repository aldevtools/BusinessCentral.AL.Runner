//! The order in which the report extensions that change a report's run apply: the one owner of that order (dataset, triggers,
//! Report.WordXmlPart).
//!
//! Pinned:
//! - one app: object id order (corpus:"Probe Report Ext Base Members"/Extensions_ShareTheBaseReportsInstance_AndRunInObjectIdOrder, ADR-025);
//! - apps that a dependency path orders: dependency order, where the object ids rise along the path (al-runner issue 6653;
//!   corpus:"LT Y64 Xapp Run Order": A <- B <- C <- the test app);
//! - two apps with no dependency path between them: app B before app D, whatever their extensions' object ids and names
//!   (corpus:"RPT Indep Ext Tests"/IndependentApps_ReportOne_DatasetAndTriggerOrder, corpus:"RPT Indep Ext Tests"/IndependentApps_ReportTwo_DatasetAndTriggerOrder, al-runner issue 7358; the two reports swap
//!   the order of the extension ids and names). The request page triggers of the same pair run in that order too
//!   (corpus:"RPT Indep Ext Tests"/IndependentApps_ReportOne_RequestPageOrder, corpus:"RPT Indep Ext Tests"/IndependentApps_ReportTwo_RequestPageOrder; `ext_request_page.rs` admits the shape).
//!
//! Assumed (assumption `report-ext-independent-app-order`, a flagged pass until the corpus probe lands): two apps with no
//! dependency path apply by app id where the app name sorts the same way. The one measured pair does not tell that rule
//! from the publisher (descending), the publish order (descending) or the SQL order of the app id (descending), which
//! all put B first (al-language-xapp-b and -d app.json; the corpus CI publishes D before B). The reporter's own case needs
//! an order (al-runner issue 7358).
//!
//! Everything else is refused: other apps on a path with ids against it, more than two apps where one pair has no path, and two
//! apps without a path whose app id and app name sort differently. The refusal stops the report's run, not a variable of the
//! report: it is kept in `ir::Report::extension_order`, apart from `unsupported` (the reasons a variable is refused for), and
//! `ir::Report::run_refusal` reads both where the report runs (al-vm `Session::report_schema`, al-testrun `written.rs`).
//!
//! The order report extensions that change a run apply in (dataset, triggers, Report.WordXmlPart):
//! object id within an app, dependency order along a path, app id for two independent apps
//! (assumption `report-ext-independent-app-order`); and `page_extension_key`, the order page
//! extensions apply in (the merge in `build_shared` and the join order of the linked page); and
//! `table_extension_order`, the order in which BC compiles the files of table extensions; and
//! `enum_value_order`, the order AL sees the values of an extended enum in. Entry points:
//! `report_extension_order`, `page_extension_key`, `table_extension_order`, `enum_value_order`.

use crate::workspace::Workspace;
use al_builtins::assumptions::Assumption;
use std::cmp::Ordering;

/// The report extensions in the order they apply, and the unprobed assumptions that order rests on.
pub(crate) struct ExtOrder {
    pub(crate) exts: Vec<usize>,
    pub(crate) assumes: Vec<Assumption>,
    /// Exactly two extensions, of two apps with no dependency path between them: the shape of
    /// corpus:"RPT Indep Ext Tests" (one extension in app B, one in app D).
    pub(crate) independent_pair: bool,
}

/// The report extensions `exts` in the order they apply, or why that order is not pinned.
pub(crate) fn report_extension_order(ws: &Workspace, base: usize, exts: &[usize]) -> Result<ExtOrder, String> {
    let pinned = |exts| ExtOrder {
        exts,
        assumes: Vec::new(),
        independent_pair: false,
    };
    let mut by_id = exts.to_vec();
    by_id.sort_by_key(|&e| (ws.objects[e].id, e));
    if by_id.len() < 2 {
        return Ok(pinned(by_id));
    }
    let refused =
        || "reportextensions of different apps change the run (their order across apps is not pinned)".to_string();
    if by_id.iter().any(|&e| ws.objects[e].id.is_none()) {
        return Err(refused());
    }
    let app = |e: usize| ws.objects[e].app;
    let along_path = by_id
        .windows(2)
        .all(|w| app(w[0]) == app(w[1]) || ws.app_sees(app(w[1]), app(w[0])));
    if along_path {
        return Ok(pinned(by_id));
    }
    if let [consumer, owner] = by_id[..]
        && app(consumer) != app(owner)
        && crate::reports::direct_report_dependency(ws, consumer, owner)
        && modifies_dependency_item(ws, base, consumer, owner)
    {
        return Ok(pinned(vec![owner, consumer]));
    }
    let mut apps: Vec<usize> = by_id.iter().map(|&e| app(e)).collect();
    apps.sort_unstable();
    apps.dedup();
    let [a, b] = apps[..] else {
        return Err(refused());
    };
    if ws.app_sees(a, b) || ws.app_sees(b, a) {
        return Err(refused());
    }
    let first = match independent_app_order(ws, a, b) {
        Some(Ordering::Less) => a,
        Some(Ordering::Greater) => b,
        _ => return Err(refused()),
    };
    by_id.sort_by_key(|&e| (app(e) != first, ws.objects[e].id, e));
    Ok(ExtOrder {
        independent_pair: by_id.len() == 2,
        exts: by_id,
        assumes: vec![Assumption::ReportExtIndependentAppOrder],
    })
}

/// A consumer with a lower object ID than the owner whose item it modifies runs after the owner: pinned at
/// corpus:"RPT Dependency Tests"/Report_SaveAs_DependencyExtension_UsesOwnedDataItem, corpus:"RPT Dependency Tests"/AssertDependencyDataset (consumer 61124 in
/// corpus:reportextension:"RPT Dependency Uses Added Rows", owner 61144 in corpus:reportextension:"RPT Dependency Adds Rows").
fn modifies_dependency_item(ws: &Workspace, base: usize, consumer: usize, owner: usize) -> bool {
    // `dependency_dataset_items` gives the owner's items only when the consumer modifies one as pinned.
    crate::reports::dependency_dataset_items(ws, consumer, base)
        .iter()
        .any(|(source, _, _)| *source == owner)
}

/// How app `a` sorts against app `b` when no dependency path orders them: by app id, pinned only where the app name sorts
/// the same way (the module comment).
fn independent_app_order(ws: &Workspace, a: usize, b: usize) -> Option<Ordering> {
    let (x, y) = (ws.apps.get(a)?, ws.apps.get(b)?);
    let by_id = x.id.to_lowercase().cmp(&y.id.to_lowercase());
    let by_name = x.name.to_lowercase().cmp(&y.name.to_lowercase());
    (by_id == by_name && by_id != Ordering::Equal).then_some(by_id)
}

/// The order page extensions (and the request page extensions of a report) apply in: dependencies first, then by object id,
/// then by place in the file. When two modify one property, the later one wins (corpus pages/extensions/
/// corpus:"TP Ext Modify Caption": a higher object id wins within an app, `Twice2Ctl`; the app that depends on the
/// other wins whatever the ids, `FxBoth2Ctl`). The one owner of that order: the merge in `assemble.rs` and the join order of
/// the linked page both read it.
pub(crate) fn page_extension_key(ws: &Workspace, e: usize) -> (u32, u32, u32) {
    let o = &ws.objects[e];
    let id = o.id.map_or(0, |x| x.saturating_add(1));
    (ws.app_depth(o.app) as u32, id, o.offset as u32)
}

/// The key BC orders the files of an app by: the path inside the app as one string, its letters as capitals, by the codes of its
/// characters. Corpus PR 2336 (open), recordref-fieldref/recordref/FieldIndexFolders.al: Order_Folders (a/Ext3.al, a/sub/Ext2.al, aa.al,
/// b/Ext1.al), Order_FileCase (alpha.al, Beta.al, gamma.al), Order_Characters (N-a.al, N.a.al, N.al, N1.al, Na.al, N_a.al; small letters
/// put N_a before Na) and Order_PathParts (a-b/X.al, a.al, a/X.al, a1/X.al). The workspace holds its files by the bytes of their paths,
/// where Beta.al comes first. The corpus compiles on Linux, so `/` stands between the folders here whatever the host writes.
fn file_key(path: &str) -> String {
    path.replace('\\', "/").to_uppercase()
}

/// Whether every character of `path` is one the cells of corpus PR 2336 order (Order_Characters, Order_PathParts): a letter or digit of
/// ASCII, `-`, `.`, `_` and the folder separator. Any other (a space, a letter with an accent, ß) no cell orders.
fn measured_path(path: &str) -> bool {
    path.chars()
        .all(|c| c.is_ascii_alphanumeric() || matches!(c, '-' | '.' | '_' | '/' | '\\'))
}

/// Every table with two or more table extensions, with them by file ([`file_key`]) and then by place in the file (corpus PR 2321,
/// recordref-fieldref/recordref/FieldIndexKeyOrder.al: Order_ThreeExtensions, Order_ThreeFiles) where the cells measure the shape: the
/// table and all its extensions in one app, every path of [`measured_path`]. Any other shape (a table of another app, extensions of two
/// apps, also one that adds no field or key, another character) has `None`: main's order, without a mark, the owner's decision for
/// unmeasured shapes (al-runner pull request 10899, review round 1, HIGH 1, HIGH 2 and MED 1).
pub(crate) fn table_extension_order(ws: &Workspace) -> Vec<(u32, Option<Vec<u32>>)> {
    let order = |t: usize| {
        let mut exts: Vec<usize> = ws.extensions_of(t).iter().copied().filter(|&e| ws.usable(e)).collect();
        if exts.len() < 2 {
            return None;
        }
        let path = |e: usize| ws.files[ws.objects[e].file].path.as_str();
        let measured = exts
            .iter()
            .all(|&e| ws.objects[e].app == ws.objects[t].app && measured_path(path(e)));
        let by_file = measured.then(|| {
            exts.sort_by_cached_key(|&e| (file_key(path(e)), ws.objects[e].offset));
            exts.iter().map(|&e| e as u32).collect()
        });
        Some((t as u32, by_file))
    };
    // Only the tables that take part in the compile: a dependency's table the workspace does not reach keeps its files unread
    // (al-sema tests/lazy_load.rs, a_workspace_that_reaches_nothing_in_the_dependency_reads_none_of_its_files).
    (0..ws.objects.len())
        .filter(|&t| ws.objects[t].kind == al_ir::ObjKind::Table && ws.in_compile(t))
        .filter_map(order)
        .collect()
}

/// The ordinals of each enum whose values BC lists in another order than that of the program (`Members::enum_values`), in BC's order: the
/// values of the enum, then those of its enum extensions by object id, each as declared (corpus PR 2338 (open),
/// table-objects/extensions/extension-list-order/ExtensionListOrder.al: EnumOrdinals_OneFile and EnumOrdinals_Files; the place in the
/// file, the name of the file or of the extension and the ordinals each give another list there). Those cells have the enum and its
/// extensions in one app. An extension of another app keeps the order of the program, as on main and without a mark: the owner's
/// decision for unmeasured shapes (al-runner pull request 10900, review round 1).
pub(crate) fn enum_value_order(ws: &Workspace) -> Vec<(u32, Vec<i32>)> {
    let order = |e: usize| {
        let exts: Vec<usize> = ws.extensions_of(e).iter().copied().filter(|&x| ws.usable(x)).collect();
        if exts.iter().any(|&x| ws.objects[x].app != ws.objects[e].app) {
            return None;
        }
        let mut by_id = exts.clone();
        by_id.sort_by_key(|&x| (ws.objects[x].id, x));
        (by_id != exts).then(|| {
            let ordinals = std::iter::once(e)
                .chain(by_id)
                .flat_map(|x| crate::members::own_enum_values(ws, x))
                .map(|(ordinal, _)| ordinal as i32)
                .collect();
            (e as u32, ordinals)
        })
    };
    (0..ws.objects.len())
        .filter(|&e| ws.objects[e].kind == al_ir::ObjKind::Enum)
        .filter_map(order)
        .collect()
}
