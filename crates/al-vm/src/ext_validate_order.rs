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
//! - Extensions of different apps run app by app (al-runner issue 6486), in the order [`extension_app_order`] gives: an app
//!   before the apps that depend on it, and two apps that do not depend on each other in ascending app id, whatever apps
//!   with no extension are loaded
//!   (corpus:"LT Y20 Cross App Validate"/Y20_CrossApp_ValidateOrder, `xa;xb;xd;xc;main`: B and D depend on A only, C on A, B
//!   and D, the test app on A, B and C; B (app id c87ced6d) runs before D (e92be076)). The walk starts only from the apps
//!   that hold extensions (the event subscribers' `dispatch::visit_orders` starts from every app); where it rests on an implied dependency that
//!   changes the order, the Validate is refused. Within each app of such a Validate only the pinned pair runs.
//! - The table-level insert and delete triggers of extensions of two or more apps, one extension per app, run in that visit
//!   order too, and so do OnBeforeInsert, OnAfterInsert and OnAfterDelete with any number of extensions per app in two to
//!   four apps where every extension of the table declares the trigger, in object id order within an app (assumption
//!   `cross-app-table-ext-trigger-order`, `Session::ext_triggers_in_order`), and so do the twelve insert, modify, delete and
//!   rename triggers (rename: all three) of extensions of two or more apps, one extension per app, every extension of the
//!   table declaring the trigger, in any number of apps, the table's own app among them or not (same assumption); where an
//!   implied dependency changes the order, where the order moves only extensions whose trigger body is empty, and for every
//!   other table-level shape across apps, main's id order runs, unflagged.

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
        let (mut before, mut after) = (field.ext_before_validate.clone(), field.ext_after_validate.clone());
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
        // Across apps: the order of `extension_app_order`.
        if apps.len() > 1 {
            let Some((order, moved)) = extension_app_order(&program.apps, &self.engine.events.apps, &apps) else {
                return refuse();
            };
            if moved {
                assume(Assumption::CrossAppTableExtTriggerOrder);
            }
            apps = order;
        }
        if assumed {
            assume(Assumption::SameAppTableExtOrderById);
        }
        let rank = |o: usize| (apps.iter().position(|&a| a == objects[o].app as usize), objects[o].id);
        before.sort_by_key(|&(o, _)| rank(o));
        after.sort_by_key(|&(o, _)| rank(o));
        Ok((before, after))
    }

    /// The table-level trigger `name` of the table extensions of `t` (`ext_triggers`, id order), in the order they run: the
    /// one place both runners (`run_ext_trigger`, `run_insert_delete_ext_trigger`) take them from.
    /// - One app: id order, flagged where `note_same_app_ext_order` says.
    /// - Several apps, two or more, on an insert or delete trigger with one extension per app, or on OnBeforeInsert,
    ///   OnAfterInsert or OnAfterDelete that every extension declares in two to four apps, any number per app: app by app in the visit
    ///   order of Validate ([`extension_app_order`]), where its readings agree, id order within an app (assumption
    ///   `cross-app-table-ext-trigger-order`, corpus PR 1812 XRecPartialDepTests.al header "Extensions of different apps
    ///   run in the order XApp B, D, C", cells `DepSame3_*`; corpus PR 1802 XRecMsMultiAppsTests.al header and
    ///   `Multi3_*`/`Multi4_*`: B, D, C, then the test app, whose extension ids are lower than B's;
    ///   XRecMsMultiAppsTests.al:1877 and :1913, `Insert_True_XAOrder_SixApps` and `Delete_True_XAOrder_SixApps`: six
    ///   apps M, B, D, C, the test app, F; several per app: [`Self::cross_app_order`]). Flagged only where that order
    ///   differs from the id order for the
    ///   triggers whose body holds code ([`Self::order_of_code`]); else main's id order runs.
    /// - Any of the twelve insert, modify, delete and rename triggers every extension declares, one extension per app, in two
    ///   or more known apps outside Microsoft's, the table's app among them or not: the same order, flagged likewise.
    /// - Every other shape: main's id order, unflagged.
    pub(crate) fn ext_triggers_in_order(&self, t: &TableDef, name: &str) -> Triggers {
        let mut triggers = self.ext_triggers(t, name);
        self.note_same_app_ext_order(t, name, &triggers);
        if let Some((order, assumption)) = self.cross_app_order(t, name, &triggers)
            && order != triggers
            && self.order_of_code(&order) != self.order_of_code(&triggers)
        {
            assume(assumption);
            triggers = order;
        }
        triggers
    }

    /// `triggers` in the measured cross-app order of [`Self::ext_triggers_in_order`] with the assumption it runs through, or
    /// `None` (main's id order). Two kinds of order cell:
    /// - every app known, outside Microsoft's apps and not the table's app (XApp B, C, D and the test app; XApp A, which
    ///   holds the tables, declares no extension; XApp M and F in the six-app cells), two or more apps
    ///   (`cross-app-table-ext-trigger-order`):
    ///   on an insert or delete trigger with one extension per app, or, in two to [`MOST_CROSS_APPS`] apps, on a trigger of
    ///   [`MANY_PER_APP_TRIGGERS`] that every extension of the table declares, more than one in some app: app by app, in object id order within an app, whatever
    ///   the names, the id ranges of the apps and the table's app (corpus PR 1829 XRecMsTablesTests.al cells `Many8_*` and
    ///   `Many10_*`; the probe of al-runner PR 10249, corpus PR 1928, XRecExtOrderTests.al:
    ///   two apps :40, three :83 and :126, one extension next to several :169 and :212, Territory :255, interleaved ids
    ///   :302, four per app :345, names against ids :388, one each in B, D and C :431 and :485);
    /// - one extension per app, in any number of apps (one to six measured), the table's own app among them or not, every extension of
    ///   the table declaring the trigger, on one of [`ALL_TABLE_TRIGGERS`] (corpus PR 2262 TableExtChainTests.al
    ///   "LT TCO M Tests" `Cell_M1` to `Cell_M6` and TableExtChainOnPremTests.al "LT TCO O Tests" `Cell_O1` to `Cell_O7`: up to
    ///   XApp A, B, D, C, M and O, a diamond, the test app with and without an extension; corpus PR 1812 XRecSameDepTests.al
    ///   header "Order", cells `SameA*`, `SameAB*`, `SameABM*`). The kind of the apps, their number, the subscribers of the
    ///   table, the running test and the caller are not read.
    fn cross_app_order(&self, t: &TableDef, name: &str, triggers: &[(usize, usize)]) -> Option<(Triggers, Assumption)> {
        let program = &self.engine.program;
        let app = |&(o, _): &(usize, usize)| program.objects[o].app as usize;
        let table = t.object as usize;
        let table_app = program.objects[table].app as usize;
        let mut apps: Vec<usize> = triggers.iter().map(app).collect();
        apps.sort_unstable();
        apps.dedup();
        let app_known = |&a: &usize| program.apps.get(a).is_some() && !self.of_microsoft_app(a as u32);
        let cross_apps = apps.len() >= 2;
        let one_per_app = cross_apps && apps.len() == triggers.len();
        let extensions = program.objects[table].table.as_ref().map_or(0, |s| s.extensions.len());
        let several_in_an_app = (2..=MOST_CROSS_APPS).contains(&apps.len())
            && apps.len() < triggers.len()
            && MANY_PER_APP_TRIGGERS.contains(&name)
            && triggers.len() == extensions;
        let assumption = if (one_per_app && MEASURED_CROSS_APP_TRIGGERS.contains(&name) || several_in_an_app)
            && apps.iter().all(|a| app_known(a) && *a != table_app)
            || one_per_app
                && ALL_TABLE_TRIGGERS.contains(&name)
                && self.declared_as_in_order_cells(t, name, triggers.len(), extensions)
                && apps.iter().all(app_known)
        {
            Assumption::CrossAppTableExtTriggerOrder
        } else {
            return None;
        };
        let (order, _) = extension_app_order(&program.apps, &self.engine.events.apps, &apps)?;
        let mut sorted = triggers.to_vec();
        sorted.sort_by_key(|t| order.iter().position(|&a| a == app(t)));
        Some((sorted, assumption))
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

    /// Whether every one of the `extensions` extensions of `t` declares trigger `name` (`declaring` of them do) as in the
    /// cells of corpus PRs 1812 and 2262: a rename trigger only where each declares all of [`ORDER_RENAME_TRIGGERS`]
    /// (cells `Same*_Rename` and `Sub*_Rename`, extensions of XsdXaObjects.al, XsdXbExts.al and XRecSameDepObjects.al;
    /// review of PR 9954 r2, H2); an insert, modify or delete trigger where each declares it.
    fn declared_as_in_order_cells(&self, t: &TableDef, name: &str, declaring: usize, extensions: usize) -> bool {
        declaring == extensions
            && (!ORDER_RENAME_TRIGGERS.contains(&name)
                || ORDER_RENAME_TRIGGERS
                    .iter()
                    .all(|n| self.ext_triggers(t, n).len() == extensions))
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

/// The table-level triggers whose cross-app order corpus PRs 1802 and 1812 measure.
pub(crate) const MEASURED_CROSS_APP_TRIGGERS: [&str; 6] = [
    "OnBeforeInsert",
    "OnInsert",
    "OnAfterInsert",
    "OnBeforeDelete",
    "OnDelete",
    "OnAfterDelete",
];

/// The table-level triggers whose order the cells of corpus PRs 1812 and 2262 measure: every extension of their tables
/// declares these twelve (corpus PR 1812 XsdXaObjects.al, XsdXbExts.al, XRecSameDepObjects.al; the three rename triggers
/// since 1c7d739e2, cells `Same*_Rename` and `Sub*_Rename`).
const ALL_TABLE_TRIGGERS: [&str; 12] = [
    "OnBeforeInsert",
    "OnInsert",
    "OnAfterInsert",
    "OnBeforeModify",
    "OnModify",
    "OnAfterModify",
    "OnBeforeDelete",
    "OnDelete",
    "OnAfterDelete",
    "OnBeforeRename",
    "OnRename",
    "OnAfterRename",
];

/// The rename triggers of [`ALL_TABLE_TRIGGERS`], which the cells measure only where every extension declares all three.
const ORDER_RENAME_TRIGGERS: [&str; 3] = ["OnBeforeRename", "OnRename", "OnAfterRename"];

/// The table-level triggers whose cross-app order the cells measure with several extensions in one app: every extension of
/// "XA XSM Many8" and "XA XSM Many10" declares these three (corpus PR 1829 XsmXbExts.al, XsmXcExts.al, XsmXdExts.al,
/// XRecMsTablesObjects.al 54217-54221), as every extension of the cells of XRecExtOrderTests.al :40-:517 does (probe of
/// al-runner PR 10249). OnInsert and OnDelete are measured there with one extension per app only (:586, :624).
const MANY_PER_APP_TRIGGERS: [&str; 3] = ["OnBeforeInsert", "OnAfterInsert", "OnAfterDelete"];

/// The most apps whose extensions of one table the cells run with several extensions in an app: four (corpus PR 1802 "XA XRM
/// Multi4": XApp B, C, D and the test app). One extension per app is measured up to six apps.
const MOST_CROSS_APPS: usize = 4;

/// `apps` (indexes into `apps_of_program`, the apps that hold the extensions) in the order their extensions run: a depth-first
/// walk (`dispatch::dependency_walk`) that starts only from `apps`, in ascending app id, and leaves each app's dependencies
/// (also apps with no extension) before it. An app with no extension is no start: a lower id of such an app that depends on
/// an app of `apps` does not move it ahead of the others (the layouts g1 to g10 of the matrix of corpus PR 2262
/// `TableExtChainTests.al` header "App layouts": Z lowest, depending on S2 alone, runs S1 before S2). Pinned for subscribers
/// against the other two readings (only the apps no other app depends on, and those sorted by publisher) by
/// corpus:"LT TT Subscriber Order Tests"/SubscriberOrder_CompanyOnAfterModifyEvent_TwoTopLevelApps and by
/// corpus:"LT XRM Apps Tests"/Insert_True_XAOrder_SixApps: `M;B;D;C;L;F` (the publisher reading gives `B;D;C;L;M;F`).
/// The dependencies are `graph`'s (`app_graph.rs`): `None` where the answer rests on an implied dependency that changes it.
/// The flag is whether a walk from every app, as the subscribers' (`dispatch::visit_orders`), would give another order: the
/// layouts where an app with no extension moves an app of `apps`, measured by the matrix only (assumption
/// `cross-app-table-ext-trigger-order`).
fn extension_app_order(
    apps_of_program: &[al_ir::AppInfo],
    graph: &crate::app_graph::AppGraph,
    apps: &[usize],
) -> Option<(Vec<usize>, bool)> {
    graph.answer(|graph| {
        let keys = app_id_keys(apps_of_program);
        let sorted = |mut roots: Vec<usize>| {
            roots.sort_by(|&a, &b| keys[a].cmp(&keys[b]));
            roots
        };
        let walk = |roots: Vec<usize>| -> Vec<usize> {
            dependency_walk(apps_of_program.len(), graph, &sorted(roots))
                .into_iter()
                .filter(|a| apps.contains(a))
                .collect()
        };
        let order = walk(apps.to_vec());
        let moved = order != walk((0..apps_of_program.len()).collect());
        (order.len() == apps.len()).then_some((order, moved))
    })
}
