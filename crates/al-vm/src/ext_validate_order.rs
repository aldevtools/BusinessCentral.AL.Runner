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
//!   table and every extension trigger filters it ([`Session::ext_order`], worked out once per table): the apps that hold
//!   an extension of the table are the roots of a depth-first walk in ascending app id, an app's dependencies (also apps
//!   with no extension) before it, an app placed once; inside an app the extensions run in ascending object id. Not read:
//!   the trigger, the number of apps, the publisher, the table's app, the caller, the trigger body. Cells: corpus
//!   PR 2284 `ExtensionTriggers_FiveApps_DependenciesFirst` (`V R Q S1 S2 W`: R, of a higher app id than S1, runs first
//!   because Q depends on it; Z, of lower id, depends on S2 and extends nothing, so it does not move S2),
//!   corpus:"LT Y20 Cross App Validate"/Y20_CrossApp_ValidateOrder (`xa;xb;xd;xc;main`), corpus PR 1812 XRecPartialDepTests.al
//!   and corpus PR 1802 XRecMsMultiAppsTests.al (insert and delete triggers, B, D, C), corpus PR 1739 SaoOrderTests.al
//!   (inside an app). [`Session::ext_triggers_in_order`] and [`Session::ext_validate_order`] only filter that list, and
//!   serve it where [`Session::cross_app_order`] and [`Session::validate_cells_measured`] say their shape is measured;
//!   every other shape keeps main's order (id order; for Validate the visit order from every app), unflagged. Flagged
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
        // Across apps: main's order is the visit order from every app; the list of [`Self::ext_order`] where its cells say so.
        let (all_apps, graph) = (0..program.apps.len(), &self.engine.events.apps);
        let Some(main_order) = walk_order(&program.apps, graph, &all_apps.collect::<Vec<_>>(), &apps) else {
            return refuse();
        };
        let measured = self.validate_cells_measured(t, &before, &after);
        let order = if measured { self.ext_app_order(t) } else { None }.unwrap_or_else(|| main_order.clone());
        let (new_before, new_after) = (by(&before, &order), by(&after, &order));
        let (main_before, main_after) = (by(&before, &main_order), by(&after, &main_order));
        if measured
            && (self.order_of_code(&new_before) != self.order_of_code(&main_before)
                || self.order_of_code(&new_after) != self.order_of_code(&main_after))
        {
            assume(Assumption::CrossAppTableExtTriggerOrder);
        }
        Ok((new_before, new_after))
    }

    /// The one ordered list of the table extensions of table object `t`, worked out once ([`ExtOrder`]): the apps that hold
    /// an extension of the table are the roots of the walk of [`walk_order`], inside an app the ascending object id. `None`
    /// where an implied dependency changes the order of the apps (`app_graph.rs`). Every extension trigger filters it.
    fn ext_order(&self, table: usize) -> Option<&[usize]> {
        let program = &self.engine.program;
        self.engine.table_facts[table]
            .ext_order
            .get_or_init(|| {
                let exts = crate::table_facts::extensions_of(program, table);
                let mut roots: Vec<usize> = exts.iter().map(|&e| program.objects[e].app as usize).collect();
                roots.sort_unstable();
                roots.dedup();
                let apps = walk_order(&program.apps, &self.engine.events.apps, &roots, &roots)?;
                let mut list = exts.to_vec();
                let rank = |e: usize| {
                    (
                        apps.iter().position(|&a| a == program.objects[e].app as usize),
                        program.objects[e].id,
                    )
                };
                list.sort_by_key(|&e| rank(e));
                Some(list.into())
            })
            .as_deref()
    }

    /// The apps of [`Self::ext_order`] in the order their extensions run.
    fn ext_app_order(&self, t: &TableDef) -> Option<Vec<usize>> {
        let objects = &self.engine.program.objects;
        let mut apps: Vec<usize> = Vec::new();
        for &e in self.ext_order(t.object as usize)? {
            if apps.last() != Some(&(objects[e].app as usize)) {
                apps.push(objects[e].app as usize);
            }
        }
        Some(apps)
    }

    /// Whether the Validate lists `before` and `after` of a field of `t` are a shape the cells measure: every extension of
    /// the table in an app of its own, known and not Microsoft's, declaring both OnBeforeValidate and OnAfterValidate of the
    /// field (corpus PR 2284 cells `ExtensionTriggers_FiveApps_*` and the Validate cell of the layout of
    /// `ExtensionTriggers_FiveApps_DependenciesFirst`: six apps, before and after list alike). A before-only or after-only
    /// app, a root with no trigger on the field, two extensions in an app and an app of Microsoft are not measured here
    /// (assumption `cross-app-table-ext-trigger-order`, open probe: corpus PR 2284).
    fn validate_cells_measured(&self, t: &TableDef, before: &Triggers, after: &Triggers) -> bool {
        let Some(list) = self.ext_order(t.object as usize) else {
            return false;
        };
        let all = |l: &Triggers| l.len() == list.len() && list.iter().all(|&e| l.iter().any(|&(o, _)| o == e));
        all(before) && all(after) && self.known_apps(list).is_some_and(|apps| apps.len() == list.len())
    }

    /// The apps of the extensions `list`, ascending, when all are known and none is Microsoft's.
    fn known_apps(&self, list: &[usize]) -> Option<Vec<usize>> {
        let objects = &self.engine.program.objects;
        let mut apps: Vec<usize> = list.iter().map(|&e| objects[e].app as usize).collect();
        apps.sort_unstable();
        apps.dedup();
        let known = |&a: &usize| self.engine.program.apps.get(a).is_some() && !self.of_microsoft_app(a as u32);
        apps.iter().all(known).then_some(apps)
    }

    /// The table-level trigger `name` of the table extensions of `t` (`ext_triggers`, id order), in the order they run: the
    /// one place both runners (`run_ext_trigger`, `run_insert_delete_ext_trigger`) take them from.
    /// - One app: id order, flagged where `note_same_app_ext_order` says.
    /// - Several apps: [`Self::ext_order`] filtered to the extensions that declare `name`, where [`Self::cross_app_order`]
    ///   says the shape is measured. Flagged (assumption `cross-app-table-ext-trigger-order`) only where that order differs
    ///   from the id order for the triggers whose body holds code ([`Self::order_of_code`]) and the shape is not one the
    ///   pinned cells measure (corpus PR 1812 XRecPartialDepTests.al header "Extensions of different apps run in the order
    ///   XApp B, D, C", cells `DepSame3_*`; corpus PR 1802 XRecMsMultiAppsTests.al header and `Multi3_*`/`Multi4_*`: B, D, C,
    ///   then the test app, whose extension ids are lower than B's; :1877 and :1913, `Insert_True_XAOrder_SixApps` and
    ///   `Delete_True_XAOrder_SixApps`: six apps M, B, D, C, the test app, F). Else main's id order runs.
    pub(crate) fn ext_triggers_in_order(&self, t: &TableDef, name: &str) -> Triggers {
        let mut triggers = self.ext_triggers(t, name);
        self.note_same_app_ext_order(t, name, &triggers);
        if let Some((order, pinned)) = self.cross_app_order(t, name, &triggers)
            && self.order_of_code(&order) != self.order_of_code(&triggers)
        {
            if !pinned {
                assume(Assumption::CrossAppTableExtTriggerOrder);
            }
            triggers = order;
        }
        triggers
    }

    /// `triggers` (trigger `name` of the extensions of `t`, id order) filtered from [`Self::ext_order`], and whether the
    /// shape is pinned by corpus PRs 1812 and 1802, or `None` (main's id order) where [`Self::cross_app_order`] does not
    /// say it is measured.
    fn cross_app_order(&self, t: &TableDef, name: &str, triggers: &[(usize, usize)]) -> Option<(Triggers, bool)> {
        let program = &self.engine.program;
        let list = self.ext_order(t.object as usize)?;
        let table_app = program.objects[t.object as usize].app as usize;
        let app = |o: usize| program.objects[o].app as usize;
        let mut apps: Vec<usize> = triggers.iter().map(|&(o, _)| app(o)).collect();
        apps.sort_unstable();
        apps.dedup();
        let family = name
            .trim_start_matches("OnBefore")
            .trim_start_matches("OnAfter")
            .trim_start_matches("On");
        let insert_or_delete = matches!(family, "Insert" | "Delete");
        let one_per_app = apps.len() == triggers.len();
        let every_extension = |n: &str| self.ext_triggers(t, n).len() == list.len();
        // Corpus PR 2284 (open): every extension declares the trigger, a rename trigger all three; in one app each, the
        // partial declaration only of an insert or delete trigger (corpus PRs 1812 and 1802); several in an app only the
        // three triggers of corpus PRs 1829 and 1928.
        let declared = if one_per_app {
            every_extension(name)
                && (family != "Rename"
                    || ["BeforeRename", "Rename", "AfterRename"]
                        .iter()
                        .all(|n| every_extension(&format!("On{n}"))))
                || insert_or_delete
        } else {
            matches!(name, "OnBeforeInsert" | "OnAfterInsert" | "OnAfterDelete") && every_extension(name)
        };
        let ext_apps = self.known_apps(list)?;
        if apps.len() < 2 || !declared {
            return None;
        }
        let by = |order: &[usize]| {
            let mut sorted = triggers.to_vec();
            sorted.sort_by_key(|&(o, _)| order.iter().position(|&a| a == app(o)));
            sorted
        };
        let in_list = by(&self.ext_app_order(t)?);
        // The roots of the walk are the apps that hold an extension; where an app of an extension that does not declare
        // `name` would move another, the cells do not say which walk BC makes (open probe: corpus PR 2284): main's order.
        if apps != ext_apps && in_list != by(&walk_order(&program.apps, &self.engine.events.apps, &apps, &apps)?) {
            return None;
        }
        Some((in_list, one_per_app && insert_or_delete && !apps.contains(&table_app)))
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

/// The cache of [`Session::ext_order`] in `table_facts`: the table extensions of a table in the order they run, `None`
/// where an implied dependency changes the order of the apps.
pub(crate) type ExtOrder = std::sync::OnceLock<Option<Box<[usize]>>>;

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
    graph.answer(|graph| {
        let keys = app_id_keys(apps_of_program);
        let mut roots = roots.to_vec();
        roots.sort_by(|&a, &b| keys[a].cmp(&keys[b]));
        let order: Vec<usize> = dependency_walk(apps_of_program.len(), graph, &roots)
            .into_iter()
            .filter(|a| keep.contains(a))
            .collect();
        (order.len() == keep.len()).then_some(order)
    })
}
