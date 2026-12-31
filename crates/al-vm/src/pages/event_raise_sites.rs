//! Which events of a page (declared by the page or by an extension of it) are raised only in code that no filter runs. A
//! `TestPage.Filter.SetFilter` raises none of them, so their subscribers, static or `Manual`, bound or not, do not see it
//! (corpus PR 2870 `TestFilter_SetFilter_SubEvent*`, corpus PR 2919 "XA HXS Tests", corpus PR 2923 "XA HXE Tests").
//!
//! The answer walks back from the raise over every caller in the program: calls, interface calls, and for an event subscriber the
//! raises of the events it subscribes to. Each way has to end in a trigger of `Entries` or, for the events of the whole
//! program, in a routine that only code outside the page calls (`called_from_outside`); any other routine without a known
//! caller, and a subscriber to an event of the platform, answers no. Entry point: `events_outside_filters` (by
//! `filter_eq_text.rs`).

use super::*;
use std::collections::{BTreeMap, HashMap, HashSet};
use std::sync::{Arc, Mutex};

/// A routine: its object and its index there.
type RoutineAt = (usize, usize);

/// The events (lower case) with a subscriber of one page, declared as the measured ones: an `IntegrationEvent` without
/// GlobalVarAccess that is not isolated, raised only in code that no filter runs. IncludeSender is not a fact: an event of
/// the page with it (corpus PR 2919 `Sender*`, corpus PR 2923 `CallBack_*`) and one of an extension (corpus PR 2919 "XA HXS
/// Tests" `ExtSnd_*`).
#[derive(Default)]
pub(super) struct OutsideFilters {
    /// The page's own events, by the raises in the code of the page and of its extensions (corpus PR 2870
    /// `TestFilter_SetFilter_SubEvent*`).
    pub own: Vec<String>,
    /// `own`, and the page's local events that no code raises (corpus PR 3128 "XA R3 WFM Tests", the event OnRaised of every
    /// page).
    pub own_or_unraised: Vec<String>,
    /// The events of the page and of its extensions, by the raises in the whole program.
    pub all: Vec<String>,
}

/// The answers so far, per page. They depend on the program alone, so every session shares them.
#[derive(Default)]
struct Answers(Mutex<HashMap<usize, Arc<OutsideFilters>>>);

pub(super) fn events_outside_filters(engine: &Engine, object: usize) -> Arc<OutsideFilters> {
    let answers = engine.derived(Answers::default);
    let mut known = answers.0.lock().unwrap_or_else(std::sync::PoisonError::into_inner);
    known
        .entry(object)
        .or_insert_with(|| {
            Arc::new(OutsideFilters {
                own: find(engine, object, true, false),
                own_or_unraised: find(engine, object, true, true),
                all: find(engine, object, false, false),
            })
        })
        .clone()
}

/// `own`: only the events that the page itself declares, and only the callers on the page and its extensions. `unraised`: a
/// local event without a caller counts too.
fn find(engine: &Engine, object: usize, own: bool, unraised: bool) -> Vec<String> {
    let program = &engine.program;
    let Some(page) = program.objects[object].page.as_ref() else {
        return Vec::new();
    };
    let subscribed = |event: &str| {
        let subscribers = engine.events.subscribers.get(&(object, event.to_string()));
        subscribers.is_some_and(|s| !s.is_empty())
    };
    // An event name can stand in the page and in more than one extension: a subscriber names the page only.
    let mut raised_by: BTreeMap<&str, Vec<RoutineAt>> = BTreeMap::new();
    for (&at, e) in &engine.events.publishers {
        if e.object == object && (!own || at.0 == object) && subscribed(&e.event) {
            raised_by.entry(e.event.as_str()).or_default().push(at);
        }
    }
    raised_by.retain(|_, sites| {
        sites.iter().all(|at| {
            let e = &engine.events.publishers[at];
            e.kind == crate::events::EventKind::Integration && !e.global_var_access && !e.isolated
        })
    });
    let entries = entries(page, object);
    let on_page: Option<Vec<usize>> =
        own.then(|| std::iter::once(object).chain(page.extensions.iter().copied()).collect());
    let raises = raised_by.values().flatten().copied().collect();
    let callers = Callers::of(engine, raises, &entries, on_page.as_deref());
    let never_raised = |at: RoutineAt| {
        unraised && program.objects[at.0].routines[at.1].local && callers.by_routine.get(&at).is_none_or(Vec::is_empty)
    };
    let outside = |sites: &Vec<RoutineAt>| {
        sites
            .iter()
            .all(|&at| never_raised(at) || callers.all_end_in(&entries, at))
    };
    let names = raised_by.iter().filter(|(_, sites)| outside(sites));
    names.map(|(name, _)| name.to_ascii_lowercase()).collect()
}

/// The triggers of `page` (object `object`) and of its extensions that a filter does not run on a page with
/// InsertAllowed = false: OnOpenPage, OnNewRecord, the OnAction of an action, the OnValidate of a control and the OnAfterValidate
/// that an extension adds to one (corpus PR 2919 "XA HXS Tests" `Open*`, `New_*`, `Act*`, `Val*`, `ProcVal*` and `ExtVal*`; of
/// an extension corpus PR 2923 `ExtOpen_*` and `ExtVal_*`: no entry of a subscriber at a filter). A page that raises an event in
/// a row trigger raises it again for every row a filter reads (`Row_*`, `Curr_*`).
fn entries(page: &ir::Page, object: usize) -> HashSet<RoutineAt> {
    const PAGE_TRIGGERS: [&str; 2] = ["onopenpage", "onnewrecord"];
    const CONTROL_TRIGGERS: [&str; 2] = ["onaction", "onvalidate"];
    let own = |triggers: &[(String, usize)], names: &[&str], owner: usize| -> Vec<RoutineAt> {
        let named = triggers.iter().filter(|(n, _)| names.contains(&n.as_str()));
        named.map(|(_, r)| (owner, *r)).collect()
    };
    let added = |triggers: &[(String, usize, usize)], name: &str| -> Vec<RoutineAt> {
        let named = triggers.iter().filter(|(n, ..)| n == name);
        named.map(|(_, o, r)| (*o, *r)).collect()
    };
    let mut entries: HashSet<RoutineAt> = own(&page.triggers, &PAGE_TRIGGERS, object).into_iter().collect();
    entries.extend(added(&page.ext_triggers, "onopenpage"));
    for c in &page.controls {
        entries.extend(own(&c.triggers, &CONTROL_TRIGGERS, c.owner.unwrap_or(object)));
        entries.extend(added(&c.ext_triggers, "onaftervalidate"));
    }
    entries
}

/// The callers of a routine and of every routine that reaches it.
#[derive(Default)]
struct Callers {
    by_routine: HashMap<RoutineAt, Vec<RoutineAt>>,
    /// Subscribers to an event that no routine of the program declares (`OnAfterGetRecordEvent`): the platform raises it.
    platform_raised: HashSet<RoutineAt>,
    /// Routines without a caller where a way may end too (`called_from_outside`).
    outer: HashSet<RoutineAt>,
}

/// Whether no filter of a page runs `at` when no code of the program calls it (corpus PR 3048 "XA WFC Tests"): a `[Test]`
/// method (`*Test*`), the OnAction of an action of another page (`*Page*`), and a public procedure without attributes of a
/// page or a page extension (`*None*`). A local or internal procedure, another trigger, a procedure of another object and a
/// routine the compiler made of a property expression (`__source_..`, which the page runs itself) are not measured.
fn called_from_outside(program: &ir::Program, (o, r): RoutineAt) -> bool {
    let routine = &program.objects[o].routines[r];
    if routine.attributes.iter().any(|a| a.name.eq_ignore_ascii_case("test")) {
        return true;
    }
    let kind = program.objects.heads()[o].kind;
    if !matches!(kind, ir::ObjKind::Page | ir::ObjKind::PageExtension) {
        return false;
    }
    if routine.is_trigger {
        return routine.name.eq_ignore_ascii_case("onaction");
    }
    !routine.local && !routine.internal && routine.attributes.is_empty() && !routine.name.starts_with("__")
}

impl Callers {
    /// The callers of `routines`, of their callers and so on, up to the `entries`; only those in the objects `within` when given.
    fn of(
        engine: &Engine,
        routines: Vec<RoutineAt>,
        entries: &HashSet<RoutineAt>,
        within: Option<&[usize]>,
    ) -> Callers {
        let program = &engine.program;
        let apps = crate::app_graph::AppGraph::new(&program.apps);
        let mut found = Callers::default();
        let mut open: HashSet<RoutineAt> = routines.into_iter().collect();
        while !open.is_empty() {
            let mut calls: Vec<(RoutineAt, RoutineAt)> = Vec::new();
            let scanned = within.map_or_else(|| objects_that_can_call(program, &apps, &open), <[usize]>::to_vec);
            for o in scanned {
                for (r, routine) in program.objects[o].routines.iter().enumerate() {
                    ir::types::for_each_expr_post(routine.body.stmts(), &mut |e| match e {
                        ir::Expr::Call { object, routine, .. } => calls.push(((*object, *routine), (o, r))),
                        ir::Expr::InterfaceCall { targets, .. } => calls.extend(targets.iter().map(|t| (*t, (o, r)))),
                        _ => {}
                    });
                }
            }
            for &(object, routine) in &open {
                for (publisher, event) in engine.events.subscriptions_of(object, routine) {
                    let publishers = engine.events.publishers.iter();
                    let raised = publishers.filter(|(_, e)| e.object == publisher && e.event == event);
                    let before = calls.len();
                    calls.extend(raised.map(|(at, _)| ((object, routine), *at)));
                    if calls.len() == before {
                        found.platform_raised.insert((object, routine));
                    }
                }
            }
            let mut next = HashSet::new();
            for at in &open {
                found.by_routine.entry(*at).or_default();
            }
            for (called, caller) in calls.into_iter().filter(|(called, _)| open.contains(called)) {
                found.by_routine.entry(called).or_default().push(caller);
                if !entries.contains(&caller) && !found.by_routine.contains_key(&caller) {
                    next.insert(caller);
                }
            }
            open = next;
        }
        if within.is_none() {
            let ends = found
                .by_routine
                .iter()
                .filter(|(at, by)| by.is_empty() && called_from_outside(program, **at));
            found.outer = ends.map(|(at, _)| *at).collect();
        }
        found
    }

    /// Whether every way to `routine` starts in one of the `entries` or in an `outer` routine.
    fn all_end_in(&self, entries: &HashSet<RoutineAt>, routine: RoutineAt) -> bool {
        let mut reached = vec![routine];
        let mut next = 0;
        while let Some(at) = reached.get(next) {
            next += 1;
            let callers = self.by_routine.get(at).map_or(&[][..], Vec::as_slice);
            if self.platform_raised.contains(at) || (callers.is_empty() && !self.outer.contains(at)) {
                return false;
            }
            for caller in callers {
                if !entries.contains(caller) && !reached.contains(caller) {
                    reached.push(*caller);
                }
            }
        }
        true
    }
}

/// The objects whose code can call one of `routines`: the object of a `local` one, else those of its app and of the apps
/// that depend on it. A procedure of a codeunit that implements an interface can be called through the interface from
/// any app, also one that does not depend on the codeunit's app: then every compiled object.
fn objects_that_can_call(
    program: &ir::Program,
    apps: &crate::app_graph::AppGraph,
    routines: &HashSet<RoutineAt>,
) -> Vec<usize> {
    let heads = program.objects.heads();
    let mut own = HashSet::new();
    let mut declaring = HashSet::new();
    let mut through_interface = false;
    for &(o, r) in routines {
        let routine = &program.objects[o].routines[r];
        own.insert(o);
        if !routine.local && !routine.is_trigger {
            declaring.insert(heads[o].app as usize);
            through_interface |= crate::clear_shared_codeunit::lists_interface(program, o);
        }
    }
    let can = |app: usize| declaring.iter().any(|&d| d == app || apps.view_all().depends(app, d));
    let apps_that_can: Vec<bool> = (0..program.apps.len()).map(can).collect();
    let in_app = |app: u32| {
        apps_that_can
            .get(app as usize)
            .copied()
            .unwrap_or(!declaring.is_empty())
    };
    let all = heads.iter().enumerate();
    let scanned = |h: &ir::ObjectHead| !h.uncompiled && h.routine_count > 0 && (through_interface || in_app(h.app));
    all.filter(|(o, h)| own.contains(o) || scanned(h))
        .map(|(o, _)| o)
        .collect()
}
