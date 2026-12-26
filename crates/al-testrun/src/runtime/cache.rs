//! Compiling through the compile cache.
//!
//! Entry points: `compile_with_cache`, `lazy_index`.
use super::*;

/// The index of the lazily read dependency apps from the cache folder, as the `LazyDep`s a workspace
/// loads from (by app; `None` for an app that has its text). `Err(key)`: there is none that fits, and
/// `key` is where to save one.
pub(crate) fn lazy_index(
    cc: &crate::compile_cache::CompileCache,
    apps: &[al_sema::workspace::AppSource],
    manifests: &[Manifest],
    lazy: &[Option<al_sema::LazySource>],
    identities: &[Option<[u8; 32]>],
) -> Result<Vec<Option<al_sema::LazyDep>>, Box<al_cache::Key>> {
    let which: Vec<usize> = (0..apps.len()).filter(|&i| lazy[i].is_some()).collect();
    let refs: Vec<&al_sema::workspace::AppSource> = which.iter().map(|&i| &apps[i]).collect();
    let mans: Vec<Manifest> = which
        .iter()
        .map(|&i| manifests.get(i).cloned().unwrap_or_default())
        .collect();
    let ids: Vec<Option<[u8; 32]>> = which.iter().map(|&i| identities[i]).collect();
    let key = crate::compile_cache::index_key(&refs, &mans, &ids);
    let fits = |index: &Vec<Vec<al_sema::FileIndex>>| {
        index.len() == which.len() && index.iter().zip(&which).all(|(f, &i)| f.len() == apps[i].files.len())
    };
    match (!cc.rebuild)
        .then(|| crate::compile_cache::read_index(&cc.dir, &key))
        .flatten()
    {
        Some(index) if fits(&index) => {
            let mut index = index.into_iter();
            Ok((0..apps.len())
                .map(|i| {
                    lazy[i].as_ref().map(|l| al_sema::LazyDep {
                        index: index.next().expect("one index per lazy app"),
                        loader: l.loader.clone(),
                    })
                })
                .collect())
        }
        _ => Err(Box::new(key)),
    }
}

/// Saves the scan of the lazily read apps of `ws` (loaded with their text) as the index for `key`.
pub(crate) fn save_index(
    cc: &crate::compile_cache::CompileCache,
    ws: &al_sema::Workspace,
    lazy: &[Option<al_sema::LazySource>],
    key: &al_cache::Key,
) {
    let mut all = ws.export_index();
    let index: Vec<Vec<al_sema::FileIndex>> = (0..lazy.len())
        .filter(|&i| lazy[i].is_some())
        .map(|i| std::mem::take(&mut all[i]))
        .collect();
    crate::compile_cache::write_index(&cc.dir, key, &index);
}

/// What the compile with the cache gives: the workspace, its lowering, the report, and the opened layers
/// when the entry was used (the incremental compile reads the dependency facts from them).
pub(crate) type CachedCompile = (
    al_sema::Workspace,
    Lowered,
    Option<crate::compile_cache::CacheReport>,
    Option<crate::compile_cache::Layers>,
);

/// The compile of a run with the compile cache (ADR-022): the key of the dependency apps the cache
/// holds (the first `n_dep` apps), the entry from the cache folder or built now, then the cached compile.
/// The dependency apps after them stand on a workspace app and are compiled with the workspace.
/// An entry that does not fit or is damaged is ignored (and removed), and the run compiles without
/// it; with `require` it is an error instead.
#[allow(clippy::too_many_arguments)]
pub(crate) fn compile_with_cache(
    cc: &crate::compile_cache::CompileCache,
    mut apps: Vec<al_sema::workspace::AppSource>,
    n_dep: usize,
    kinds: Vec<al_sema::AppKind>,
    manifests: &[Manifest],
    symbols: &BTreeSet<String>,
    target: Option<&al_version::Target>,
    lazy: &[Option<al_sema::LazySource>],
    identities: &[Option<[u8; 32]>],
    roots: al_sema::check::Roots,
) -> Result<CachedCompile, String> {
    use crate::compile_cache as cache;
    let dep_symbols = super::internals_grant::dependency_symbols(&kinds, manifests);
    // The text of a lazily read app is read when something needs it: building an entry does, a hit
    // does not. Each app is filled once. Building the layers fills only the cached dependency apps (the first
    // `n_dep`); the ones after them (a dependency app on a workspace app) are filled when the index is built
    // (al-runner issue 6044: one flag for all left them without text, so their objects were missing).
    let filled = std::cell::RefCell::new(vec![false; lazy.len()]);
    let fill = |apps: &mut [al_sema::workspace::AppSource]| {
        let mut filled = filled.borrow_mut();
        for ((a, l), done) in apps.iter_mut().zip(lazy).zip(filled.iter_mut()) {
            if let Some(l) = l {
                if !std::mem::replace(done, true) {
                    l.fill(a);
                }
            }
        }
    };
    let (layers, mut report) = cache::open_or_build_with(
        cc,
        &mut apps[..n_dep],
        &manifests[..n_dep],
        target,
        &identities[..n_dep.min(identities.len())],
        &mut |a| fill(a),
    )?;
    // `open_or_build_with` checked that the layers fit each other.
    let stack = layers.shared_stack().map_err(|why| format!("compile cache: {why}"))?;
    report.objects = stack.len();
    report.parse_problems = layers.parse_problems();
    let catalog = catalog_for(target);
    let started = std::time::Instant::now();
    // A lazily read app is loaded from its index when there is one: its sources are neither read nor
    // scanned. Otherwise they are read now (once), scanned, and the index is saved.
    let ws = if lazy.iter().any(Option::is_some) {
        match lazy_index(cc, &apps, manifests, lazy, identities) {
            Ok(deps) => {
                report.source_index = Some("read");
                super::internals_grant::load_workspace(apps, kinds, symbols, &dep_symbols, deps, manifests)
            }
            Err(key) => {
                fill(&mut apps);
                let ws =
                    super::internals_grant::load_workspace(apps, kinds, symbols, &dep_symbols, Vec::new(), manifests);
                save_index(cc, &ws, lazy, &key);
                report.source_index = Some("built");
                ws
            }
        }
    } else {
        super::internals_grant::load_workspace(apps, kinds, symbols, &dep_symbols, Vec::new(), manifests)
    };
    let load = started.elapsed();
    match al_sema::lower::compile_loaded_cached(ws, load, &catalog, roots.clone(), stack) {
        Ok((ws, lowered)) => {
            report.relowered = (0..report.objects.min(lowered.provided.len()))
                .filter(|&i| lowered.dependency[i] && !lowered.provided[i])
                .count();
            Ok((ws, lowered, Some(report), Some(layers)))
        }
        Err(failed) => {
            let (ws, why) = *failed;
            let note = format!("the entry is not used: {why}");
            eprintln!("compile cache: {note}");
            report.notes.push(note);
            report.hit = false;
            for l in &report.layers {
                let _ = std::fs::remove_file(&l.file);
            }
            if cc.require {
                return Err(format!("--require-compile-cache: {}", report.notes.join("; ")));
            }
            let (ws, lowered) = al_sema::lower::compile_loaded(ws, load, &catalog, roots);
            Ok((ws, lowered, Some(report), None))
        }
    }
}

/// Finds the subscribers of the platform codeunit `Global Triggers` in dependency apps that cannot
/// run (Base Application's `GlobalTriggerManagement` reaches platform tables that have no row
/// provider yet, and `Database::User`) and tells the engine, which refuses to raise an event one
/// of them would receive (`dispatch.rs`). Delete this when nothing is unavailable.
pub fn global_triggers_find_unavailable(engine: &mut Arc<Engine>, lowered: &Lowered) {
    let key = engine.events.global_key;
    let mut unavailable = std::collections::HashMap::new();
    for ((object, event), subs) in &engine.events.subscribers {
        if *object != key {
            continue;
        }
        for s in subs {
            if !lowered.dependency[s.object] {
                continue;
            }
            let Some(why) = blocked_reason(lowered, s.object, s.routine) else {
                continue;
            };
            // A subscriber of an operation nothing used was never compiled; it is never asked.
            if why.contains("not compiled") {
                continue;
            }
            // What its decision reads: record variables of the routines within two calls.
            let mut config = BTreeSet::new();
            let mut level = vec![(s.object, s.routine)];
            for _ in 0..3 {
                let mut next = Vec::new();
                for (o, r) in level {
                    for slot in &lowered.program.objects[o].routines[r].locals {
                        if let al_builtins::value::RtType::Record(t, false) = &slot.ty {
                            config.insert(*t);
                        }
                    }
                    lowered.calls_into(o, r, &mut next);
                }
                level = next;
            }
            let _ = event;
            unavailable.insert(
                (s.object, s.routine),
                al_vm::events::UnavailableGlobal {
                    why,
                    config: config.into_iter().collect(),
                },
            );
        }
    }
    if !unavailable.is_empty() {
        eprintln!(
            "Global Triggers: {} dependency subscriber(s) cannot run; a write that would reach one is not run",
            unavailable.len()
        );
    }
    if let Some(e) = Arc::get_mut(engine) {
        // Set up before the engine has siblings (`Engine::sibling`), which then share it.
        Arc::get_mut(&mut e.events)
            .expect("a new engine's event registry is its own")
            .unavailable_global = unavailable;
    }
}

/// The apps a load that failed gives back, with the reason.
pub(crate) type AppsBack = (Vec<al_sema::workspace::AppSource>, String);

/// The workspace of a compile read from the workspace layer (ADR-022 amendment 2026-11-15, decision 4): the apps loaded
/// as `compile_with_cache` loads them (a lazily read dependency app from its source index), with the workspace apps'
/// files given by `stored` and not parsed. Gives the workspace and where the source index came from; an error gives the
/// apps back with the reason (the caller compiles them fresh).
#[allow(clippy::too_many_arguments)]
pub(crate) fn load_stored_workspace(
    cc: &crate::compile_cache::CompileCache,
    mut apps: Vec<al_sema::workspace::AppSource>,
    kinds: Vec<al_sema::AppKind>,
    manifests: &[Manifest],
    symbols: &BTreeSet<String>,
    lazy: &[Option<al_sema::LazySource>],
    identities: &[Option<[u8; 32]>],
    stored: al_sema::StoredWorkspace,
) -> Result<(al_sema::Workspace, Option<&'static str>), AppsBack> {
    let (deps, source_index, save) = if lazy.iter().any(Option::is_some) {
        match lazy_index(cc, &apps, manifests, lazy, identities) {
            Ok(deps) => (deps, Some("read"), None),
            Err(key) => {
                for (a, l) in apps.iter_mut().zip(lazy) {
                    if let Some(l) = l {
                        l.fill(a);
                    }
                }
                (Vec::new(), Some("built"), Some(key))
            }
        }
    } else {
        (Vec::new(), None, None)
    };
    let ws = super::internals_grant::load_stored(apps, kinds, symbols, deps, stored, manifests)?;
    if let Some(key) = save {
        save_index(cc, &ws, lazy, &key);
    }
    Ok((ws, source_index))
}

/// The program order of a compile with the compile cache, as caller indexes, and how many apps from the first the
/// dependency layers hold: the dependency apps first, Microsoft's before the others (the layers follow this order), then
/// the dependency apps that stand on a workspace app (`on_workspace`), then the workspace's.
pub(crate) fn cache_order(
    apps: &[al_sema::workspace::AppSource],
    kinds: &[al_sema::AppKind],
    manifests: &[Manifest],
    on_workspace: &[bool],
) -> (Vec<usize>, usize) {
    let n_apps = apps.len();
    let in_order = |deps: Vec<usize>| -> Vec<usize> {
        let dep_apps: Vec<&al_sema::workspace::AppSource> = deps.iter().map(|&i| &apps[i]).collect();
        let dep_manifests: Vec<Manifest> = deps
            .iter()
            .map(|&i| manifests.get(i).cloned().unwrap_or_default())
            .collect();
        crate::compile_cache::dependency_order(&dep_apps, &dep_manifests)
            .into_iter()
            .map(|k| deps[k])
            .collect()
    };
    let cached = in_order(
        (0..n_apps)
            .filter(|&i| kinds[i] == al_sema::AppKind::Dependency && !on_workspace[i])
            .collect(),
    );
    let n_cached = cached.len();
    let order = cached
        .into_iter()
        .chain(in_order((0..n_apps).filter(|&i| on_workspace[i]).collect()))
        .chain((0..n_apps).filter(|&i| kinds[i] != al_sema::AppKind::Dependency))
        .collect();
    (order, n_cached)
}

/// Each app's place (`al_ir::AppInfo::list_position`) in the list of a pass compiled from source (`cache_order` where
/// `cache_applies`), with `install_list` where the caller lists its apps as published (`published`).
pub(crate) fn caller_list(
    apps: &[al_sema::workspace::AppSource],
    kinds: &[al_sema::AppKind],
    manifests: &[Manifest],
    on_workspace: &[bool],
    cache_applies: bool,
    published: bool,
) -> Vec<usize> {
    let mut fresh = if cache_applies {
        cache_order(apps, kinds, manifests, on_workspace).0
    } else {
        (0..apps.len()).collect()
    };
    if published {
        fresh = install_list(fresh, kinds, manifests);
    }
    let mut list = vec![0; apps.len()];
    for (place, &app) in fresh.iter().enumerate() {
        list[app] = place;
    }
    list
}

/// The list the apps of a run install in (`al_ir::AppInfo::list_position`) when the caller lists them as its environment
/// publishes them (`RunOptions::published_in_order`): `list`, with the partner dependency apps in the caller's order, in
/// the places they hold. Microsoft's apps and the apps under test keep their places (ADR-082 decision 1).
fn install_list(mut list: Vec<usize>, kinds: &[al_sema::AppKind], manifests: &[Manifest]) -> Vec<usize> {
    let partner = |i: usize| {
        kinds[i] == al_sema::AppKind::Dependency
            && manifests
                .get(i)
                .is_some_and(|m| !al_ir::is_microsoft_publisher(&m.publisher))
    };
    let places: Vec<usize> = (0..list.len()).filter(|&p| partner(list[p])).collect();
    let mut as_listed: Vec<usize> = places.iter().map(|&p| list[p]).collect();
    as_listed.sort_unstable();
    for (p, app) in places.into_iter().zip(as_listed) {
        list[p] = app;
    }
    list
}

/// The builtins catalog of a compile for `target` (the runtime's own without one).
pub(crate) fn catalog_for(target: Option<&al_version::Target>) -> al_builtins::catalog::Catalog {
    match target {
        Some(t) => al_builtins::catalog::Catalog::for_target(t),
        None => al_builtins::catalog::Catalog::load(),
    }
}

/// What a run is given in the caller's order: its apps, their kinds and manifests, the suites and the selection.
pub(super) struct Caller<'a> {
    pub(super) apps: Vec<al_sema::workspace::AppSource>,
    pub(super) kinds: Vec<al_sema::AppKind>,
    pub(super) manifests: &'a [Manifest],
    pub(super) suites: &'a [SuiteRun],
    pub(super) only: Option<&'a Vec<(usize, u32)>>,
}

/// A run's inputs in program order, see [`in_program_order_of`].
pub(super) struct InProgramOrder {
    pub(super) apps: Vec<al_sema::workspace::AppSource>,
    pub(super) kinds: Vec<al_sema::AppKind>,
    pub(super) manifests: Vec<Manifest>,
    pub(super) suites: Vec<SuiteRun>,
    pub(super) only: Option<Vec<(usize, u32)>>,
    pub(super) order: Vec<usize>,
}

/// `caller` in program order (`order`: program app -> caller app; `None`: the caller's own): the apps, kinds and
/// manifests of each app in its place, and the app of each suite and selection entry as its program index. Gives the
/// order too (the identity for `None`).
pub(super) fn in_program_order_of(order: Option<Vec<usize>>, caller: Caller<'_>) -> InProgramOrder {
    let Caller {
        apps,
        kinds,
        manifests,
        suites,
        only,
    } = caller;
    let Some(order) = order else {
        let n_apps = apps.len();
        return InProgramOrder {
            apps,
            kinds,
            manifests: manifests.to_vec(),
            suites: suites.to_vec(),
            only: only.cloned(),
            order: (0..n_apps).collect(),
        };
    };
    let mut new_of = vec![0; order.len()];
    for (new, &old) in order.iter().enumerate() {
        new_of[old] = new;
    }
    let mut slots: Vec<Option<al_sema::workspace::AppSource>> = apps.into_iter().map(Some).collect();
    let apps = order.iter().map(|&i| slots[i].take().expect("each app once")).collect();
    let kinds = order.iter().map(|&i| kinds[i]).collect();
    let manifests = order
        .iter()
        .map(|&i| manifests.get(i).cloned().unwrap_or_default())
        .collect();
    let suites = suites
        .iter()
        .map(|s| SuiteRun {
            apps: s.apps.as_ref().map(|apps| apps.iter().map(|a| new_of[*a]).collect()),
            ..s.clone()
        })
        .collect();
    let only = only.map(|v| v.iter().map(|&(a, id)| (new_of[a], id)).collect());
    InProgramOrder {
        apps,
        kinds,
        manifests,
        suites,
        only,
        order,
    }
}
