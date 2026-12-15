//! The order in which the triggers of several table extensions of one table run: the OnBeforeValidate and OnAfterValidate
//! triggers they add to one field (`Session::ext_validate_order`), and the order of their table-level triggers
//! (`Session::ext_triggers_in_order`, where those run).
//!
//! - Two extensions of one app run in the order of their object ids, both before and after the field's own OnValidate
//!   (corpus:"LT P163 Validate Ext"/P163_Validate_TwoExtensionsOnOneField_Order, P163_Validate_TwoExtensionsOnOneField_Order: 73328 "Ext A"
//!   then 73329 "Ext B"; corpus:"W4 TE Tests"/TwoExtensions_ValidateFromCode `ext1.before;ext2.before;base.onvalidate;ext1.after;ext2.after;`,
//!   68065 "Ext One" then 68066 "Ext Two"). In both pins the id order is also the order of the names.
//! - When the name order differs from the id order, or with three extensions in one app, on a table of that same app, the
//!   id order is assumed (`same-app-table-ext-order-by-id`: corpus PR 1739); `same_app_order` is the one predicate. On a
//!   table of another app these shapes refuse, as four or more extensions in one app do. Table-level triggers of two or
//!   three extensions of one app keep the id order and note the assumption, except the pinned pair on OnInsert and
//!   OnModify (`pinned_table_level_pair`).
//! - Extensions of different apps run app by app (al-runner issue 6486). BC keeps one ordered list of the extensions of a
//!   table and every extension trigger filters it ([`Session::ext_lists`], worked out once per table): the apps that hold
//!   an extension of the table, whatever it declares, are the roots of a depth-first walk in ascending app id, an app's
//!   dependencies (also apps with no extension of the table) before it, an app placed once; inside an app the extensions
//!   run in ascending object id. An app that declares no extension of the table is no root; an app that does not declare
//!   the running trigger is skipped. Not read: the trigger, the number of apps, the publisher, the table's app, the caller,
//!   the trigger body, the publish order. Cells: corpus PR 2284 `ExtensionTriggers_FiveApps_DependenciesFirst` (`V R Q S1
//!   S2 W`: R, of a higher app id than S1, runs first because Q depends on it; Z, of lower id, depends on S2 and extends
//!   nothing, so it does not move S2) and TxMatrixTests.al K1 to K8 (an app that extends another table or that extends the
//!   table with a field only; partial declaration of the Insert, Modify, Rename and Validate triggers; publisher
//!   Microsoft; two extensions per app), corpus:"LT Y20 Cross App Validate"/Y20_CrossApp_ValidateOrder
//!   (`xa;xb;xd;xc;main`), corpus PR 1812 XRecPartialDepTests.al and corpus PR 1802 XRecMsMultiAppsTests.al (insert and
//!   delete triggers, B, D, C), corpus PR 1739 SaoOrderTests.al (inside an app). [`Session::ext_triggers_in_order`] and
//!   [`Session::ext_validate_order`] only filter that list; where the cells do not measure the shape (three or more extensions in each of several apps, other than
//!   OnBeforeInsert, OnAfterInsert and OnAfterDelete) main's order stays (id order; for Validate the visit order from every app), unflagged;
//!   an implied dependency that moves the apps is marked (`application-floor-implies-dependencies`) where it changes the order. Flagged
//!   (assumption `cross-app-table-ext-trigger-order`) per run list, where the bodies with code run in another order than
//!   main's ([`Session::order_of_code`]) and the shape is not pinned by corpus PRs 1812 and 1802.

use crate::Session;
use crate::dispatch::{app_id_keys, dependency_walk};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_data::TableDef;
use al_ir::{Objects, Stmt};

type Triggers = Vec<(usize, usize)>;

/// What is known of the id order of the table extensions of one app that declare one trigger.
#[derive(Debug, PartialEq, Eq)]
enum SameAppOrder {
    /// One extension, or two whose name order is their id order (the pins of the module header, OnBeforeValidate and
    /// OnAfterValidate only).
    Pinned,
    /// Two whose name order differs from their id order, or three: corpus PR 1739
    /// (table-objects/extensions/same-app-order/SaoOrderTests.al), whose tables T1 and T3 have two extensions whose name
    /// order differs from the id order, and T4 three extensions whose id, name and file orders all differ, each on fields
    /// declared by the table with and without an OnValidate, through Record.Validate, FieldRef.Validate and
    /// TestPage SetValue, and through the twelve table-level triggers. Each table is in the app of its extensions.
    Assumed,
    /// Four or more, or two with one object id.
    Unknown,
}

/// The one predicate: `exts`, distinct table extensions of one app, each declaring the trigger once.
fn same_app_order(objects: &Objects, exts: &[usize]) -> SameAppOrder {
    let mut by_id = exts.to_vec();
    by_id.sort_by_key(|&o| objects[o].id);
    if by_id.windows(2).any(|w| objects[w[0]].id == objects[w[1]].id) {
        return SameAppOrder::Unknown;
    }
    let mut by_name = by_id.clone();
    by_name.sort_by_key(|&o| objects[o].name.to_ascii_lowercase());
    match by_id.len() {
        0 | 1 => SameAppOrder::Pinned,
        2 if by_id == by_name => SameAppOrder::Pinned,
        2 | 3 => SameAppOrder::Assumed,
        _ => SameAppOrder::Unknown,
    }
}

impl Session {
    /// The OnBeforeValidate and OnAfterValidate triggers table extensions declare for `field`, in the order they run.
    pub(crate) fn ext_validate_order(
        &self,
        t: &TableDef,
        field: &al_ir::Field,
    ) -> Result<(Triggers, Triggers), Signal> {
        let (before, after) = (field.ext_before_validate.clone(), field.ext_after_validate.clone());
        if before.len() <= 1 && after.len() <= 1 {
            return Ok((before, after));
        }
        let refuse = || {
            Err(Signal::unsupported(format!(
                "Validate of {}.{}: more than one table extension declares OnBeforeValidate or OnAfterValidate for it (their order is not pinned)",
                t.name, field.name
            )))
        };
        let program = &self.engine.program;
        let objects = &program.objects;
        let mut involved: Vec<usize> = before.iter().chain(&after).map(|&(o, _)| o).collect();
        involved.sort_unstable();
        involved.dedup();
        if [&before, &after]
            .iter()
            .any(|l| (1..l.len()).any(|i| l[..i].iter().any(|x| x.0 == l[i].0)))
        {
            return refuse();
        }
        let mut apps: Vec<usize> = involved.iter().map(|&o| objects[o].app as usize).collect();
        apps.sort_unstable();
        apps.dedup();
        // Within one app: the pinned pair; the assumed shapes only for a field the table declares, with every extension in
        // the table's own app (the probe's shape: corpus PR 1739 tables 63001-63004 and their extensions are of one app).
        let table_app = objects[t.object as usize].app as usize;
        let assumed_shape = apps == [table_app] && field.declared_in == Some(t.object);
        let mut assumed = false;
        for &app in &apps {
            let of_app: Vec<usize> = involved
                .iter()
                .copied()
                .filter(|&o| objects[o].app as usize == app)
                .collect();
            match same_app_order(objects, &of_app) {
                SameAppOrder::Pinned => {}
                SameAppOrder::Assumed if assumed_shape => assumed = true,
                SameAppOrder::Assumed | SameAppOrder::Unknown => return refuse(),
            }
        }
        if assumed {
            assume(Assumption::SameAppTableExtOrderById);
        }
        let by = |l: &Triggers, order: &[usize]| {
            let mut l = l.clone();
            l.sort_by_key(|&(o, _)| (order.iter().position(|&a| a == objects[o].app as usize), objects[o].id));
            l
        };
        if apps.len() == 1 {
            return Ok((by(&before, &apps), by(&after, &apps)));
        }
        // Across apps: the list of [`Self::ext_sorted`] where its cells measure the shape, else the visit order from every
        // app, which is what main answered. Flagged where it runs the bodies with code in another order than that.
        let Some(main_order) = self.visit_order(&apps) else {
            return refuse();
        };
        let (main_before, main_after) = (by(&before, &main_order), by(&after, &main_order));
        let (new_before, new_after) = match (
            self.ext_sorted(t.object as usize, "OnValidate", &before),
            self.ext_sorted(t.object as usize, "OnValidate", &after),
        ) {
            (Some(b), Some(a)) => (b, a),
            _ => (main_before.clone(), main_after.clone()),
        };
        if self.order_of_code(&new_before) != self.order_of_code(&main_before)
            || self.order_of_code(&new_after) != self.order_of_code(&main_after)
        {
            assume(Assumption::CrossAppTableExtTriggerOrder);
        }
        Ok((new_before, new_after))
    }

    /// The apps in the order main's walk visits them (`walk_order` from every app), restricted to `apps`.
    fn visit_order(&self, apps: &[usize]) -> Option<Vec<usize>> {
        let program = &self.engine.program;
        walk_order(
            &program.apps,
            &self.engine.events.apps,
            &(0..program.apps.len()).collect::<Vec<_>>(),
            apps,
        )
    }

    /// The one ordered list of the table extensions of table `table`, worked out once ([`ExtOrder`]): the apps that hold an
    /// extension of the table are the roots of the walk of [`walk_order`], inside an app the ascending object id. Worked out
    /// with every edge and with the declared edges only: the use marks (`ext_sorted`) where they run the code in another order.
    fn ext_lists(&self, table: usize) -> Option<&ExtLists> {
        let program = &self.engine.program;
        self.engine.table_facts[table]
            .ext_order
            .get_or_init(|| {
                let exts = crate::table_facts::extensions_of(program, table);
                let mut roots: Vec<usize> = exts.iter().map(|&e| program.objects[e].app as usize).collect();
                roots.sort_unstable();
                roots.dedup();
                let list = |apps: Vec<usize>| -> Box<[usize]> {
                    let mut list = exts.to_vec();
                    list.sort_by_key(|&e| {
                        (
                            apps.iter().position(|&a| a == program.objects[e].app as usize),
                            program.objects[e].id,
                        )
                    });
                    list.into()
                };
                let graph = &self.engine.events.apps;
                let walk = |view: crate::app_graph::View<'_>| walk_in(&program.apps, view, &roots, &roots);
                let served = list(walk(graph.view_all())?);
                let declared = graph.both(walk).and_then(|(_, d)| d).map(list);
                Some(ExtLists { served, declared })
            })
            .as_ref()
    }

    /// `triggers` (extension triggers of table `table`, of the trigger family `name`) in the order of [`Self::ext_lists`],
    /// or `None` where the cells do not measure the shape (main's order stays): an implied dependency that moves the apps is
    /// marked here (`application-floor-implies-dependencies`) when it changes the order of the bodies with code.
    /// Measured: one extension per app; two per app in every app (corpus PR 2284 `TwoExtensionsPerApp_InterleavedObjectIds_K7`);
    /// any number per app for OnBeforeInsert, OnAfterInsert and OnAfterDelete (corpus PRs 1829 and 1928).
    fn ext_sorted(&self, table: usize, name: &str, triggers: &[(usize, usize)]) -> Option<Triggers> {
        let lists = self.ext_lists(table)?;
        let objects = &self.engine.program.objects;
        let per_app = |exts: &mut dyn Iterator<Item = usize>| {
            let mut counts = std::collections::BTreeMap::<u32, usize>::new();
            exts.for_each(|e| *counts.entry(objects[e].app).or_default() += 1);
            let mut n: Vec<usize> = counts.into_values().collect();
            n.dedup();
            n
        };
        let counts = |exts: &mut dyn Iterator<Item = usize>| match per_app(exts)[..] {
            [] | [1] | [2] => true,
            _ => matches!(name, "OnBeforeInsert" | "OnAfterInsert" | "OnAfterDelete"),
        };
        if !counts(&mut lists.served.iter().copied()) || !counts(&mut triggers.iter().map(|&(o, _)| o)) {
            return None;
        }
        let by = |list: &[usize]| {
            let mut sorted = triggers.to_vec();
            sorted.sort_by_key(|&(o, _)| list.iter().position(|&e| e == o));
            sorted
        };
        let served = by(&lists.served);
        if let Some(declared) = &lists.declared
            && self.order_of_code(&by(declared)) != self.order_of_code(&served)
        {
            assume(Assumption::ApplicationFloorImpliesDependencies);
        }
        Some(served)
    }

    /// The table-level trigger `name` of the table extensions of `t` (`ext_triggers`, id order), in the order they run: the
    /// one place both runners (`run_ext_trigger`, `run_insert_delete_ext_trigger`) take them from.
    /// - [`Self::ext_sorted`]: the list of [`Self::ext_lists`] filtered to the extensions that declare `name` (`None`: the
    ///   cells do not measure the shape, main's id order stays). In one app that is the id order, flagged where `note_same_app_ext_order` says.
    /// - Flagged (assumption `cross-app-table-ext-trigger-order`) only where that order differs from the id order for the
    ///   triggers whose body holds code ([`Self::order_of_code`]) and the shape is not one the pinned cells measure (corpus
    ///   PR 1812 XRecPartialDepTests.al header "Extensions of different apps run in the order XApp B, D, C", cells
    ///   `DepSame3_*`; corpus PR 1802 XRecMsMultiAppsTests.al header and `Multi3_*`/`Multi4_*`: B, D, C, then the test app,
    ///   whose extension ids are lower than B's; :1877 and :1913, `Insert_True_XAOrder_SixApps` and
    ///   `Delete_True_XAOrder_SixApps`: six apps M, B, D, C, the test app, F): the insert and delete triggers, one
    ///   extension per app, none in the table's app.
    pub(crate) fn ext_triggers_in_order(&self, t: &TableDef, name: &str) -> Triggers {
        let mut triggers = self.ext_triggers(t, name);
        self.note_same_app_ext_order(t, name, &triggers);
        let Some(order) = self.ext_sorted(t.object as usize, name, &triggers) else {
            return triggers;
        };
        if self.order_of_code(&order) != self.order_of_code(&triggers) {
            if !self.cross_app_order_pinned(t, name, &triggers, &order) {
                assume(Assumption::CrossAppTableExtTriggerOrder);
            }
            triggers = order;
        }
        triggers
    }

    /// Whether the insert or delete trigger `name` of `triggers` (one per app, none in the table's app) runs in the order
    /// `order` that corpus PRs 1812 and 1802 pin (see [`Self::ext_triggers_in_order`]): the cells' layouts have no app that
    /// moves the walk and no extension of Microsoft's apps (their order is measured by corpus PR 2284 K6 only), so where the walk from every app (`visit_order`) gives another order, the shape is not pinned.
    fn cross_app_order_pinned(
        &self,
        t: &TableDef,
        name: &str,
        triggers: &[(usize, usize)],
        order: &[(usize, usize)],
    ) -> bool {
        let objects = &self.engine.program.objects;
        let mut apps: Vec<usize> = triggers.iter().map(|&(o, _)| objects[o].app as usize).collect();
        apps.sort_unstable();
        apps.dedup();
        let family = name
            .trim_start_matches("OnBefore")
            .trim_start_matches("OnAfter")
            .trim_start_matches("On");
        let Some(visit) = self.visit_order(&apps) else {
            return false;
        };
        let mut visited = triggers.to_vec();
        visited.sort_by_key(|&(o, _)| visit.iter().position(|&a| a == objects[o].app as usize));
        matches!(family, "Insert" | "Delete")
            && apps.len() == triggers.len()
            && apps.iter().all(|&a| !self.of_microsoft_app(a as u32))
            && !apps.contains(&(objects[t.object as usize].app as usize))
            && self.order_of_code(&visited) == self.order_of_code(order)
    }

    /// The extensions among `triggers` whose trigger holds a statement ([`Self::order_of_code`]), when there are two or
    /// more and all are of one app, with what [`same_app_order`] knows of their order: the set
    /// [`Self::note_same_app_code_order`] flags.
    fn same_app_code_order(&self, triggers: &[(usize, usize)]) -> Option<(Vec<usize>, SameAppOrder)> {
        self.one_app_order(self.order_of_code(triggers).iter().map(|&(e, _)| e).collect())
    }

    /// Whether trigger `name` of the table extensions of `t` runs in the id order of two or three extensions of one app
    /// whose trigger holds code ([`Self::same_app_code_order`]) on the assumption, outside the pinned pair: asked for the
    /// extension triggers of an insert or delete call outside the placements main served, whose xRec main refused to read
    /// (`records/insert_delete_xrec.rs` `run_insert_delete_ext_trigger`; review of PR 10203 r3, H1). Every other run is
    /// flagged from main's declaring set ([`Self::note_same_app_ext_order`]).
    pub(crate) fn same_app_code_order_assumed(&self, t: &TableDef, name: &str) -> bool {
        self.one_app_order_assumed(t, name, self.same_app_code_order(&self.ext_triggers(t, name)))
    }

    /// `exts` with what [`same_app_order`] knows of their order, when there are two or more and all are of one app.
    fn one_app_order(&self, exts: Vec<usize>) -> Option<(Vec<usize>, SameAppOrder)> {
        let objects = &self.engine.program.objects;
        if exts.len() < 2 || !exts.windows(2).all(|w| objects[w[0]].app == objects[w[1]].app) {
            return None;
        }
        let order = same_app_order(objects, &exts);
        Some((exts, order))
    }

    /// `triggers` without those whose body holds no statement: an empty body cannot show the order it runs in (owner rule
    /// "refuse only observable use"; review of PR 9954 r2, H2, `Rename_True_NoOrderRead`). Where two orders keep the
    /// triggers with code in one order, they run the same code: main's order runs, unflagged.
    fn order_of_code(&self, triggers: &[(usize, usize)]) -> Triggers {
        let objects = &self.engine.program.objects;
        triggers
            .iter()
            .copied()
            .filter(|&(o, r)| {
                objects[o].routines[r]
                    .body
                    .stmts()
                    .iter()
                    .any(|s| !matches!(s, Stmt::Pos(_)))
            })
            .collect()
    }

    /// Notes the assumption when `triggers` (table-level trigger `name` of the table extensions of table `t`, in id order:
    /// `ext_triggers`) run the triggers of two or three extensions of one app (an extension listed twice has its id twice:
    /// [`same_app_order`] knows no order). Clean only for the pinned shape ([`pinned_table_level_pair`]). Main's id order
    /// stays for every other shape, unflagged.
    fn note_same_app_ext_order(&self, t: &TableDef, name: &str, triggers: &[(usize, usize)]) {
        self.note_one_app_order(t, name, self.one_app_order(triggers.iter().map(|&(e, _)| e).collect()));
    }

    /// Notes the assumption when the id order of `set` runs through it ([`Self::one_app_order_assumed`]).
    fn note_one_app_order(&self, t: &TableDef, name: &str, set: Option<(Vec<usize>, SameAppOrder)>) {
        if self.one_app_order_assumed(t, name, set) {
            assume(Assumption::SameAppTableExtOrderById);
        }
    }

    /// Whether the id order of `set` (two or more extensions of one app of table `t`, trigger `name`, with what
    /// [`same_app_order`] knows of their order: [`Self::one_app_order`]) runs through the assumption: assumed, or pinned
    /// outside [`pinned_table_level_pair`].
    fn one_app_order_assumed(&self, t: &TableDef, name: &str, set: Option<(Vec<usize>, SameAppOrder)>) -> bool {
        let Some((exts, order)) = set else { return false };
        let objects = &self.engine.program.objects;
        let table_in_ext_app = objects[t.object as usize].app == objects[exts[0]].app;
        match order {
            SameAppOrder::Pinned => !pinned_table_level_pair(name, table_in_ext_app),
            SameAppOrder::Assumed => true,
            SameAppOrder::Unknown => false,
        }
    }
}

/// Two extensions of the table's own app whose name order is their id order, on OnInsert or OnModify: id order
/// (table-objects/PnATableExtTriggers.al:139-172 and :319-321, 70103 "LT PnA TX2 Ext A" then 70104 "Ext B", OnInsert and
/// OnModify; events/TestProbeEventContracts.al:56, :87 and :662, 69800 "PA Ev Row Ext A" then 69801 "Ext B", OnInsert).
/// The other table-level triggers and a table of another app are measured only by the probe of the assumption.
fn pinned_table_level_pair(name: &str, table_in_ext_app: bool) -> bool {
    matches!(name, "OnInsert" | "OnModify") && table_in_ext_app
}

/// The cache of [`Session::ext_lists`] in `table_facts`: the table extensions of a table in the order they run (`served`,
/// every edge of the app graph) and, when the program has implied edges, in the order of the declared edges only.
pub(crate) type ExtOrder = std::sync::OnceLock<Option<ExtLists>>;

/// The two orders of [`ExtOrder`].
#[derive(Debug, Clone)]
pub(crate) struct ExtLists {
    served: Box<[usize]>,
    declared: Option<Box<[usize]>>,
}

/// `keep` (indexes into `apps_of_program`) in the order of a depth-first walk (`dispatch::dependency_walk`) that starts from
/// `roots` in ascending app id and leaves each app's dependencies (also apps with no extension) before it. Where the roots
/// are the apps that hold an extension, an app with no extension is no start: a lower id of such an app that depends on one
/// of them does not move it (corpus PR 2284 `ExtensionTriggers_FiveApps_DependenciesFirst`). Where the roots are every app
/// the order is the subscribers' (`dispatch::visit_orders`; pinned against the other two readings, only the apps no other
/// app depends on and those sorted by publisher, by
/// corpus:"LT TT Subscriber Order Tests"/SubscriberOrder_CompanyOnAfterModifyEvent_TwoTopLevelApps and
/// corpus:"LT XRM Apps Tests"/Insert_True_XAOrder_SixApps: `M;B;D;C;L;F`, the publisher reading gives `B;D;C;L;M;F`). The dependencies are `graph`'s (`app_graph.rs`): `None` where
/// the answer rests on an implied dependency that changes it.
fn walk_order(
    apps_of_program: &[al_ir::AppInfo],
    graph: &crate::app_graph::AppGraph,
    roots: &[usize],
    keep: &[usize],
) -> Option<Vec<usize>> {
    graph.answer(|view| walk_in(apps_of_program, view, roots, keep))
}

/// [`walk_order`] over one view of the app graph (no mark).
fn walk_in(
    apps_of_program: &[al_ir::AppInfo],
    view: crate::app_graph::View<'_>,
    roots: &[usize],
    keep: &[usize],
) -> Option<Vec<usize>> {
    let keys = app_id_keys(apps_of_program);
    let mut roots = roots.to_vec();
    roots.sort_by(|&a, &b| keys[a].cmp(&keys[b]));
    let order: Vec<usize> = dependency_walk(apps_of_program.len(), view, &roots)
        .into_iter()
        .filter(|a| keep.contains(a))
        .collect();
    (order.len() == keep.len()).then_some(order)
}
