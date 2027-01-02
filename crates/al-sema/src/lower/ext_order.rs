//! The order in which the report extensions that change a report's run apply: the one owner of that order (dataset, triggers,
//! Report.WordXmlPart).
//!
//! Pinned:
//! - one app: object id order (corpus:"Probe Report Ext Base Members"/Extensions_ShareTheBaseReportsInstance_AndRunInObjectIdOrder, ADR-025);
//! - apps that a dependency path orders: dependency order, where the object ids rise along the path (al-runner issue 6653;
//!   corpus:"LT Y64 Xapp Run Order": A <- B <- C <- the test app);
//! - apps with no dependency path between any two of them, one extension in each: by app id (as text, ascending), whatever
//!   the extensions' object ids, the app names, the publishers and the publish order: apps B, D, E, F run E, B, D, F
//!   (corpus:"RPT Order Rule Tests"/OrderRule_DatasetColumns, /OrderRule_OnPreReportTriggers, /OrderRule_Labels, /OrderRule_RequestPage;
//!   reports/extensions/IndependentAppsOrderRule.al, al-runner issue 7358); two apps B, D: B first
//!   (corpus:"RPT Indep Ext Tests"/IndependentApps_ReportOne_DatasetAndTriggerOrder, /IndependentApps_ReportTwo_DatasetAndTriggerOrder).
//!   The request page triggers of such apps run in that order too (corpus:"RPT Order Rule Tests"/OrderRule_RequestPage,
//!   corpus:"RPT Indep Ext Tests"/IndependentApps_ReportOne_RequestPageOrder; `ext_request_page.rs` takes the shape).
//!
//! Assumed (assumption `report-ext-independent-app-order`, a flagged pass, open probe branch `probe-10582-several-report-ext`,
//! SeveralExtensionsOrder.al TwoApps_* :96, ThreeApps_* :276, FourApps_* :456, DependencyPath_A2B1_* :492,
//! DependencyPath_A2B2D1_* :528): apps with no dependency path, at least one with several extensions, apply by app id (text,
//! ascending), each app's extensions by object id; one app holding the report's extensions that the other apps depend on (and not
//! on each other) applies first. A dependent app's extension with an object id below the holder's is not measured and is refused.
//!
//! Everything else is refused: other apps on a path with ids against it, and apps where only some pairs have a path. The refusal stops the report's run, not a variable of the report: it is kept in `ir::Report::extension_order`, apart from `unsupported` (the reasons a variable is refused for), and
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
use al_syntax::ast;

/// The report extensions in the order they apply.
pub(crate) struct ExtOrder {
    pub(crate) exts: Vec<usize>,
    /// At least two extensions, one in each of as many apps with no dependency path between any two of them, ordered by app
    /// id: the shape of corpus:"RPT Order Rule Tests" (apps B, D, E, F) and corpus:"RPT Indep Ext Tests" (B, D).
    pub(crate) independent_apps: bool,
    /// The unprobed assumptions the order rests on (the several-in-one-app shape).
    pub(crate) assumes: Vec<Assumption>,
}

/// The order of `exts` (`report_extension_order`), with the reason it is not pinned: then `exts` by object id, whose
/// order the report refuses to use.
pub(crate) fn report_extension_order_or_sorted(
    ws: &Workspace,
    base: usize,
    mut exts: Vec<usize>,
) -> (ExtOrder, Vec<String>) {
    match report_extension_order(ws, base, &exts) {
        Ok(order) => (order, Vec::new()),
        Err(why) => {
            exts.sort_by_key(|&e| (ws.objects[e].id, e));
            let order = ExtOrder {
                exts,
                independent_apps: false,
                assumes: Vec::new(),
            };
            (order, vec![why])
        }
    }
}

/// The report extensions `exts` in the order they apply, or why that order is not pinned.
pub(crate) fn report_extension_order(ws: &Workspace, base: usize, exts: &[usize]) -> Result<ExtOrder, String> {
    let pinned = |exts| ExtOrder {
        exts,
        independent_apps: false,
        assumes: Vec::new(),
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
    // Extensions that change the run with OnPreRendering alone: a dependency before its dependent, whatever their ids
    // (assumption `report-rendering-payload`; the VM marks it where two or more of those triggers run).
    if by_id.iter().all(|&a| {
        by_id
            .iter()
            .all(|&b| ws.app_sees(app(a), app(b)) || ws.app_sees(app(b), app(a)))
    }) && by_id
        .iter()
        .all(|&e| crate::reports::changes_only_pre_rendering(&ws.object_ast(e)))
    {
        by_id.sort_by_key(|&e| (ws.app_depth(app(e)), ws.objects[e].id, e));
        return Ok(pinned(by_id));
    }
    if let [consumer, owner] = by_id[..]
        && app(consumer) != app(owner)
        && crate::reports::direct_report_dependency(ws, consumer, owner)
        && modifies_dependency_item(ws, base, consumer, owner)
    {
        return Ok(pinned(vec![owner, consumer]));
    }
    // Apps with no dependency path between any two of them (corpus:"RPT Order Rule Tests", corpus:"RPT Indep Ext Tests"), or one app
    // that holds the report's extensions with the others depending on it and not on each other (probe cells `DependencyPath_A2B1_*`,
    // `DependencyPath_A2B2D1_*`). Any other path between the apps stays refused.
    let mut apps: Vec<usize> = by_id.iter().map(|&e| app(e)).collect();
    apps.sort_unstable();
    apps.dedup();
    let holder = apps
        .iter()
        .copied()
        .find(|&p| apps.iter().any(|&q| q != p && ws.app_sees(q, p)));
    let others: Vec<usize> = apps.iter().copied().filter(|&a| Some(a) != holder).collect();
    if others
        .iter()
        .any(|&a| others.iter().any(|&b| a != b && ws.app_sees(a, b)))
        || holder.is_some_and(|p| others.iter().any(|&q| !ws.app_sees(q, p)))
    {
        return Err(refused());
    }
    // The apps' ids as text, lower case: the order between apps that no path orders.
    let ids: Option<Vec<(usize, String)>> = apps
        .iter()
        .map(|&a| ws.apps.get(a).map(|x| (a, x.id.to_lowercase())))
        .collect();
    let Some(ids) = ids else {
        return Err(refused());
    };
    let rank = |e: usize| {
        let a = app(e);
        let id = ids.iter().find(|(x, _)| *x == a).map(|(_, id)| id.clone());
        (holder != Some(a), id, ws.objects[e].id, e)
    };
    if let Some(p) = holder {
        // The holder's extensions apply first. An extension of another app with a lower object id than one of the holder's is
        // measured only where the order of the two cannot be seen (corpus pull request 2717: 99000858 and 99000965 of Base
        // Application against 68753 to 68755).
        let inverted = |h: usize, o: usize| app(h) == p && app(o) != p && ws.objects[h].id > ws.objects[o].id;
        if by_id.iter().any(|&h| {
            by_id
                .iter()
                .any(|&o| inverted(h, o) && crate::reports::extensions_meet(ws, h, o))
        }) {
            return Err(refused());
        }
    }
    let one_each = holder.is_none() && apps.len() == by_id.len();
    by_id.sort_by_key(|&e| rank(e));
    Ok(ExtOrder {
        // Only the one-extension-per-app shape of the pinned cells; a holder app or several extensions of one app rest on the
        // assumption and keep the label writer and the request page gate at main's answer.
        independent_apps: one_each,
        assumes: if one_each {
            Vec::new()
        } else {
            vec![Assumption::ReportExtIndependentAppOrder]
        },
        exts: by_id,
    })
}

/// A consumer with a lower object ID than the owner whose item it modifies runs after the owner: pinned at
/// corpus:"RPT Dependency Tests"/Report_SaveAs_DependencyExtension_UsesOwnedDataItem, corpus:"RPT Dependency Tests"/AssertDependencyDataset (consumer 61124 in
/// corpus:reportextension:"RPT Dependency Uses Added Rows", owner 61144 in corpus:reportextension:"RPT Dependency Adds Rows").
fn modifies_dependency_item(ws: &Workspace, base: usize, consumer: usize, owner: usize) -> bool {
    // Only the pinned addlast items: a pair around an item beside a base item goes on to `extensions_meet`.
    crate::reports::addlast_dependency_items(ws, consumer, base)
        .iter()
        .any(|(source, _, _)| *source == owner)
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
/// characters. Corpus PR 2336, recordref-fieldref/recordref/FieldIndexFolders.al: Order_Folders (a/Ext3.al, a/sub/Ext2.al, aa.al,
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
/// apps, also one that adds no field, another character) has `None`: main's order, without a mark, the owner's decision for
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

/// Assumption `ext-request-trigger-order` when the order of the triggers of the request page extensions `exts`
/// rests on it, `None` when the corpus pins it. Pinned: one extension with no OnBeforeValidate (corpus:reportextension:"LT Y64 LP Report 2 Ext", order at corpus:"LT Y64 LP Tests"/Y64_ReportExt_RequestPageAndExtensionLocals),
/// and two extensions in one file, declared in object id order, with no OnBeforeValidate or OnAfterValidate
/// (W3RpExtRequestPage.al:95-200, order at :250 and :271), and one extension in each of two or more apps that a
/// dependency path orders (object ids rising along it), with no OnBeforeValidate or OnAfterValidate (open, query close
/// and close order at corpus:"LT Y64 Xapp Run Order"/Y64_XappReportExtensions_RequestPageOk, Y64XappRunOrder.al:130-146). Every other count, file and declaration order, and an
/// OnBeforeValidate, run under the assumption.
pub(crate) fn order_assumption(ws: &Workspace, exts: &[(usize, ast::Object)]) -> Option<Assumption> {
    fn below(s: &ast::Section, name: &str) -> bool {
        s.triggers()
            .any(|t| t.is_trigger() && t.name().eq_ignore_ascii_case(name))
            || s.sections().any(|c| below(&c, name))
    }
    let validates = |x: &ast::Object, name: &str| {
        x.sections()
            .filter(|s| s.name().eq_ignore_ascii_case("requestpage"))
            .any(|p| p.sections().any(|c| below(&c, name)))
    };
    let no_validate = |x: &ast::Object| !validates(x, "OnBeforeValidate") && !validates(x, "OnAfterValidate");
    let app = |e: usize| ws.objects[e].app;
    let path_of_apps = exts.len() >= 2
        && exts.iter().all(|(_, x)| no_validate(x))
        && exts.windows(2).all(|w| {
            app(w[0].0) != app(w[1].0)
                && ws.app_sees(app(w[1].0), app(w[0].0))
                && ws.objects[w[0].0].id < ws.objects[w[1].0].id
        });
    if path_of_apps {
        return None;
    }
    let assumed = match exts {
        [(_, x)] => validates(x, "OnBeforeValidate"),
        [(a, x), (b, y)] => {
            let (oa, ob) = (&ws.objects[*a], &ws.objects[*b]);
            let pinned =
                oa.file == ob.file && (oa.id < ob.id) == (oa.offset < ob.offset) && no_validate(x) && no_validate(y);
            !pinned
        }
        _ => true,
    };
    assumed.then_some(Assumption::ExtRequestTriggerOrder)
}
