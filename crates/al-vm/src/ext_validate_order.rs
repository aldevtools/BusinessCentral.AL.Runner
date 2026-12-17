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
//!   table of another app, extensions whose names run in their id order, any number per app, run in the list (corpus PR
//!   2284 TxCountTests.al, below); names against ids there refuse, as four or more in the table's own app do (issue
//!   10689). Table-level triggers of two or
//!   three extensions of one app keep the id order and note the assumption, except the pinned pair on OnInsert and
//!   OnModify (`pinned_table_level_pair`).
//! - Extensions of different apps run app by app (al-runner issue 6486). BC keeps one ordered list of the extensions of a
//!   table and every extension trigger filters it ([`Session::ext_lists`], worked out once per table): the apps that hold
//!   an extension of the table, whatever it declares, are the roots of a depth-first walk in ascending app id, an app's
//!   dependencies (also apps with no extension of the table) before it, an app placed once; inside an app the extensions
//!   run in ascending object id. An app that declares no extension of the table is no root; an extension that does not
//!   declare the running trigger is skipped. The rule reads nothing else: not the trigger, the number of apps, the number
//!   of extensions in an app, the publisher, the table's app, the caller or the trigger body. Cells: corpus PR 2284
//!   `ExtensionTriggers_FiveApps_DependenciesFirst` (`V R Q S1 S2 W`: R, of a higher app id than S1, runs first because Q
//!   depends on it; Z, of lower id, depends on S2 and extends nothing, so it does not move S2) and TxMatrixTests.al K1 to
//!   K8 (an app that extends another table or that extends the table with a field only; partial declaration of the Insert,
//!   Modify, Rename and Validate triggers; publisher Microsoft; two extensions per app with interleaved ids);
//!   corpus:"LT Y20 Cross App Validate"/Y20_CrossApp_ValidateOrder (`xa;xb;xd;xc;main`); XRecSameDepTests.al (all twelve
//!   triggers, the table's app first), XRecPartialDepTests.al and XRecMsMultiAppsTests.al (insert and delete triggers, B,
//!   D, C; six apps); XRecMsTablesTests.al `Many8_*`, `Many10_*` and corpus PR 1928 XRecExtOrderTests.al (two to four
//!   extensions in an app, one next to several). [`Session::ext_triggers_in_order`] and [`Session::ext_validate_order`]
//!   run that list for every table: there is no second order to fall back to. Several extensions of one app on Validate (names in id order, table in another app) are
//!   served by [`ids_in_name_order_apart`]; the cells TxCountTests.al C0 to C6 measure one to three per app, the count is no shape.
//! - Marks, each from the order that runs ([`Session::ext_listed`]): assumption `cross-app-table-ext-trigger-order` where
//!   the bodies with code ([`Session::order_of_code`]) run in another order than the one main ran clean (the id order
//!   for a table-level trigger; for Validate the visit order from every app, the Y20 pin);
//!   `application-floor-implies-dependencies` where the list of the declared dependencies alone runs them in another order.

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

/// Extensions of one app whose name order is their id order, on a field of a table of another app: ascending object id,
/// whatever their number and the other apps hold (corpus PR 2284 (open) TxCountTests.al, codeunit "LT TX Count Tests":
/// `ThreeInOneApp_NoOtherApp_C0`, `ThreeInOneApp_OneInOtherApp_C3`, `ThreeInOneApp_InSecondApp_C4`, `Mixed_TwoAndThree_C5`,
/// `Mixed_ThreeAndThree_C6`; the field Name of the table T, extensions S1a, S1b, S1c in id and name order; the count is no
/// shape: one, two and three per app run by the one rule; assumption `cross-app-table-ext-trigger-order`). Unmeasured and
/// refused: names against ids, the table in the app of the extensions. `exts` are of one app, `table_app` the table's.
fn ids_in_name_order_apart(objects: &Objects, exts: &[usize], table_app: usize, field_of_table: bool) -> bool {
    if !field_of_table || objects[exts[0]].app as usize == table_app {
        return false;
    }
    let mut by_id = exts.to_vec();
    by_id.sort_by_key(|&o| objects[o].id);
    by_id.windows(2).all(|w| {
        objects[w[0]].id != objects[w[1]].id
            && objects[w[0]].name.to_ascii_lowercase() < objects[w[1]].name.to_ascii_lowercase()
    })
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
        let mut measured_apart = false;
        for &app in &apps {
            let of_app: Vec<usize> = involved
                .iter()
                .copied()
                .filter(|&o| objects[o].app as usize == app)
                .collect();
            match same_app_order(objects, &of_app) {
                SameAppOrder::Pinned => {}
                SameAppOrder::Assumed if assumed_shape => assumed = true,
                SameAppOrder::Assumed | SameAppOrder::Unknown
                    if ids_in_name_order_apart(objects, &of_app, table_app, field.declared_in == Some(t.object)) =>
                {
                    measured_apart = true
                }
                SameAppOrder::Assumed | SameAppOrder::Unknown => return refuse(),
            }
        }
        if assumed {
            assume(Assumption::SameAppTableExtOrderById);
        }
        if measured_apart {
            assume(Assumption::CrossAppTableExtTriggerOrder);
        }
        let by = |l: &Triggers, order: &[usize]| {
            let mut l = l.clone();
            l.sort_by_key(|&(o, _)| (order.iter().position(|&a| a == objects[o].app as usize), objects[o].id));
            l
        };
        if apps.len() == 1 {
            return Ok((by(&before, &apps), by(&after, &apps)));
        }
        // Across apps: the table's list. Main ran the visit order from every app (the Y20 pin of the module header): the
        // list is flagged where it runs the bodies with code in another order (an app without an extension of the table
        // moves no app: corpus PR 2284 `ExtensionTriggers_FiveApps_DependenciesFirst`).
        let table = t.object as usize;
        let (listed_before, listed_after) = (self.ext_listed(table, &before), self.ext_listed(table, &after));
        let every_app: Vec<usize> = (0..program.apps.len()).collect();
        let visit = walk_in(&program.apps, self.engine.events.apps.view_all(), &every_app);
        if self.order_of_code(&listed_before) != self.order_of_code(&by(&before, &visit))
            || self.order_of_code(&listed_after) != self.order_of_code(&by(&after, &visit))
        {
            assume(Assumption::CrossAppTableExtTriggerOrder);
        }
        Ok((listed_before, listed_after))
    }

    /// The one ordered list of the table extensions of table `table`, worked out once ([`ExtLists`]): the apps that hold an
    /// extension of the table are the roots of the walk of [`walk_in`], inside an app the ascending object id. Worked out
    /// with every edge and, when the program has implied edges, with the declared edges only.
    fn ext_lists(&self, table: usize) -> &ExtLists {
        let program = &self.engine.program;
        self.engine.table_facts[table].ext_order.get_or_init(|| {
            let exts = crate::table_facts::extensions_of(program, table);
            let mut roots: Vec<usize> = exts.iter().map(|&e| program.objects[e].app as usize).collect();
            roots.sort_unstable();
            roots.dedup();
            let list = |view: crate::app_graph::View<'_>| -> Box<[usize]> {
                let apps = walk_in(&program.apps, view, &roots);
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
            ExtLists {
                served: list(graph.view_all()),
                declared: graph.both(list).map(|(_, declared)| declared),
            }
        })
    }

    /// `triggers` (triggers of table extensions of table `table`) in the order of [`Self::ext_lists`]: the order they run
    /// in. Marks `application-floor-implies-dependencies` on every call where the list of the declared edges alone runs
    /// the bodies with code in another order: the mark is of the order that runs, never of a comparison.
    fn ext_listed(&self, table: usize, triggers: &[(usize, usize)]) -> Triggers {
        let lists = self.ext_lists(table);
        let by = |list: &[usize]| {
            let mut sorted = triggers.to_vec();
            sorted.sort_by_key(|&(o, _)| list.iter().position(|&e| e == o));
            sorted
        };
        let order = by(&lists.served);
        if let Some(declared) = &lists.declared
            && self.order_of_code(&by(declared)) != self.order_of_code(&order)
        {
            assume(Assumption::ApplicationFloorImpliesDependencies);
        }
        order
    }

    /// The table-level trigger `name` of the table extensions of `t` (`ext_triggers`, id order), in the order they run
    /// ([`Self::ext_listed`]): the one place both runners (`run_ext_trigger`, `run_insert_delete_ext_trigger`) take them
    /// from. Flagged (assumption `cross-app-table-ext-trigger-order`) where the bodies with code run in another order than
    /// the id order, which main ran clean; in one app the list is the id order, flagged where `note_same_app_ext_order` says.
    pub(crate) fn ext_triggers_in_order(&self, t: &TableDef, name: &str) -> Triggers {
        let triggers = self.ext_triggers(t, name);
        self.note_same_app_ext_order(t, name, &triggers);
        let listed = self.ext_listed(t.object as usize, &triggers);
        if self.order_of_code(&listed) != self.order_of_code(&triggers) {
            assume(Assumption::CrossAppTableExtTriggerOrder);
        }
        listed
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

/// The cache of [`Session::ext_lists`] in `table_facts`.
pub(crate) type ExtOrder = std::sync::OnceLock<ExtLists>;

/// The table extensions of a table in the order they run (`served`, every edge of the app graph) and, when the program
/// has implied edges, in the order of the declared edges only.
#[derive(Debug, Clone)]
pub(crate) struct ExtLists {
    served: Box<[usize]>,
    declared: Option<Box<[usize]>>,
}

/// The apps (indexes into `apps_of_program`) a depth-first walk (`dispatch::dependency_walk`) reaches from `roots`, taken
/// in ascending app id, each app's dependencies (also apps that are no root) before it. Where the roots are the apps that
/// hold an extension of a table, an app with no extension is no start: a lower id of such an app that depends on one of
/// them does not move it (corpus PR 2284 `ExtensionTriggers_FiveApps_DependenciesFirst`). Where the roots are every app,
/// the order is the subscribers' (`dispatch::visit_orders`; pinned against the other two readings, only the apps no other
/// app depends on and those sorted by publisher, by
/// corpus:"LT TT Subscriber Order Tests"/SubscriberOrder_CompanyOnAfterModifyEvent_TwoTopLevelApps and
/// corpus:"LT XRM Apps Tests"/Insert_True_XAOrder_SixApps: `M;B;D;C;L;F`, the publisher reading gives `B;D;C;L;M;F`).
/// One view of the app graph, no mark.
fn walk_in(apps_of_program: &[al_ir::AppInfo], view: crate::app_graph::View<'_>, roots: &[usize]) -> Vec<usize> {
    let keys = app_id_keys(apps_of_program);
    let mut roots = roots.to_vec();
    roots.sort_by(|&a, &b| keys[a].cmp(&keys[b]));
    dependency_walk(apps_of_program.len(), view, &roots)
}
