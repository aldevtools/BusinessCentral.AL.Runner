//! The one owner of "app a depends on app b" at run time: built once per program from `Program::apps` (each app's
//! `dependencies` by app id), read by the subscriber order across apps (`dispatch.rs`), the visit order of BC
//! (`dispatch::visit_orders`, `ext_validate_order.rs`), `ModuleInfo.Dependencies` of an app without a `platform` floor
//! (`module_dependencies.rs`), name lookup from an app
//! (`platform/objects.rs`), the module lookup (`ctx.rs`), the xRec placement cells (`records/insert_delete_xrec.rs`) and
//! the partner login replay and the install order (`al-testrun`).
//!
//! An app's `dependencies` may hold ids a corpus run added for the app's floors (`AppInfo::implied_dependencies`,
//! assumption `application-floor-implies-dependencies`, al-runner issue 10087). Every question goes through
//! [`AppGraph::answer`]: it gives the answer with every edge and, when the program has implied edges, works out the
//! answer with the declared edges only and marks the assumption when the two differ. A test is flagged only when an
//! answer it uses rests on an implied edge. [`AppGraph::answer_once`] keeps that comparison per key (one event's order).
//! The compile's answers are al-sema's (`workspace/implied_use.rs`): `Program::implied_compile_apps` names the apps whose
//! compile used an implied edge, and [`AppGraph::mark_reached`] marks a test that reaches an object of one (a routine of
//! it runs, a record of it is used, a page or report of it opens or runs) or an object one extends.
//! Entry points: [`AppGraph::of_program`], [`AppGraph::answer`], [`AppGraph::answer_once`], [`AppGraph::mark_reached`].

use al_builtins::assumptions::{Assumption, assume};
use std::collections::{HashMap, HashSet};
use std::sync::Mutex;

/// The edges a [`View`] reads.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Edges {
    /// Every dependency of `AppInfo::dependencies`.
    All,
    /// Without the ids of `AppInfo::implied_dependencies`.
    Declared,
}

/// The dependency graph of one set of edges.
#[derive(Default, Debug)]
struct Graph {
    /// Per app: the dependency ids it names.
    ids: Vec<Vec<String>>,
    /// Per app: its direct dependencies that are apps of the program (every app of each id, as main's subscriber order
    /// and xRec placement matched; not the app itself), in ascending lower-case app id.
    direct: Vec<Vec<usize>>,
    /// Per app: its dependencies that are apps of the program, in app.json order, matched by the id without spaces and
    /// braces (the install order's match, al-testrun `install::InstallView`; ADR-082 decision 2).
    listed: Vec<Vec<usize>>,
    /// `closure[a][b]`: app `a` depends on app `b`, directly or through other apps.
    closure: Vec<Vec<bool>>,
}

impl Graph {
    fn new(apps: &[al_ir::AppInfo], edges: Edges) -> Graph {
        let ids: Vec<Vec<String>> = apps
            .iter()
            .map(|a| {
                a.dependencies
                    .iter()
                    .filter(|d| {
                        edges == Edges::All || !a.implied_dependencies.iter().any(|i| i.eq_ignore_ascii_case(d))
                    })
                    .cloned()
                    .collect()
            })
            .collect();
        let key = |a: usize| apps[a].id.to_ascii_lowercase();
        let direct: Vec<Vec<usize>> = ids
            .iter()
            .enumerate()
            .map(|(a, named)| {
                let mut out: Vec<usize> = Vec::new();
                for d in named {
                    for (j, _) in apps.iter().enumerate().filter(|(_, b)| b.id.eq_ignore_ascii_case(d)) {
                        if j != a && !out.contains(&j) {
                            out.push(j);
                        }
                    }
                }
                out.sort_by_cached_key(|&x| key(x));
                out
            })
            .collect();
        let bare = |s: &str| {
            s.trim()
                .trim_start_matches('{')
                .trim_end_matches('}')
                .to_ascii_lowercase()
        };
        let listed: Vec<Vec<usize>> = ids
            .iter()
            .map(|named| {
                (named.iter())
                    .filter_map(|d| apps.iter().position(|b| bare(&b.id) == bare(d)))
                    .collect()
            })
            .collect();
        let n = apps.len();
        let mut closure = vec![vec![false; n]; n];
        for (a, row) in closure.iter_mut().enumerate() {
            for &b in &direct[a] {
                row[b] = true;
            }
        }
        // Transitive closure (Floyd-Warshall); a program holds tens of apps.
        for k in 0..n {
            let via = closure[k].clone();
            for row in closure.iter_mut() {
                if row[k] {
                    for (cell, &v) in row.iter_mut().zip(&via) {
                        *cell |= v;
                    }
                }
            }
        }
        Graph {
            ids,
            direct,
            listed,
            closure,
        }
    }
}

/// The dependencies of a program's apps (by index into `Program::apps`), with and without the implied ones.
#[derive(Default, Debug)]
pub struct AppGraph {
    all: Graph,
    /// `None`: no app of the program has an implied dependency, and every answer is the declared one.
    declared: Option<Graph>,
    /// Per key of [`AppGraph::answer_once`]: whether the answer differs without the implied edges.
    differs: Mutex<HashMap<String, bool>>,
    /// Per object: an object of an app of `Program::implied_compile_apps`, or one such an app extends, or one whose
    /// globals or declaration name an enum such an app extends. Empty when the program names none.
    compiled_through_implied: Vec<bool>,
    /// The enums an app of `Program::implied_compile_apps` extends: their value lists hold that app's values. Empty
    /// when it extends none.
    extended_enums: HashSet<usize>,
    /// Per (object, routine) called so far, while `extended_enums` is not empty: whether the routine names one.
    names_extended_enum: Mutex<HashMap<(usize, usize), bool>>,
}

/// One set of edges of an [`AppGraph`]; the questions a reader asks inside [`AppGraph::answer`].
#[derive(Clone, Copy)]
pub struct View<'g> {
    graph: &'g Graph,
}

impl<'g> View<'g> {
    /// Whether app `a` depends on app `b`, directly or through other apps of the program.
    pub fn depends(&self, a: usize, b: usize) -> bool {
        self.graph
            .closure
            .get(a)
            .and_then(|r| r.get(b))
            .copied()
            .unwrap_or(false)
    }

    /// `items` in the order that puts every item after the items of the apps its own app (`app`, `None` for none) depends
    /// on: the first of the items left that depends on none of the others left comes next, so the items keep their order where
    /// no dependency decides.
    pub fn dependencies_first<T: Copy>(&self, items: &[T], app: impl Fn(T) -> Option<usize>) -> Vec<T> {
        let mut ordered = Vec::with_capacity(items.len());
        let mut left = items.to_vec();
        while !left.is_empty() {
            let waits =
                |&a: &T| app(a).is_some_and(|a| left.iter().any(|&b| app(b).is_some_and(|b| self.depends(a, b))));
            let next = left.iter().position(|a| !waits(a)).unwrap_or(0);
            ordered.push(left.remove(next));
        }
        ordered
    }

    /// Whether app `a` names app `b` as a dependency of its own.
    pub fn depends_directly(&self, a: usize, b: usize) -> bool {
        self.graph.direct.get(a).is_some_and(|d| d.contains(&b))
    }

    /// The apps app `a` names as dependencies, in ascending lower-case app id.
    pub fn direct(&self, a: usize) -> &'g [usize] {
        self.graph.direct.get(a).map_or(&[], Vec::as_slice)
    }

    /// The apps app `a` names as dependencies, in app.json order (the install order's reading, [`Graph::listed`]).
    pub fn listed(&self, a: usize) -> &'g [usize] {
        self.graph.listed.get(a).map_or(&[], Vec::as_slice)
    }

    /// The apps app `a` depends on by the [`listed`](Self::listed) edges, directly or through other apps (the install
    /// order's reading).
    pub fn depends_listed(&self, a: usize) -> std::collections::BTreeSet<usize> {
        let mut seen = std::collections::BTreeSet::new();
        let mut stack = self.listed(a).to_vec();
        while let Some(d) = stack.pop() {
            if seen.insert(d) {
                stack.extend_from_slice(self.listed(d));
            }
        }
        seen
    }

    /// The dependency ids app `a` names, apps of the program or not.
    pub fn ids(&self, a: usize) -> &'g [String] {
        self.graph.ids.get(a).map_or(&[], Vec::as_slice)
    }

    /// The dependency ids `ModuleInfo` lists for app `a`, sorted by id; the app under test also lists the
    /// "Application" app, which its manifest states as `application`.
    pub fn module_dependencies(&self, a: usize, under_test: bool) -> Vec<[u8; 16]> {
        let mut deps: Vec<[u8; 16]> = self.ids(a).iter().filter_map(|d| crate::ops::parse_guid(d)).collect();
        deps.sort();
        if under_test {
            // corpus:"PA Misc Contracts"/ModuleInfo_CurrentModule: 6 dependencies, the Application one last.
            if let Some(application) = crate::ops::parse_guid(al_builtins::moduleinfo::APPLICATION_APP_ID) {
                if !deps.contains(&application) {
                    deps.push(application);
                }
            }
        }
        // BC lists them by id.
        deps.sort();
        deps
    }

    /// The number of apps of the program.
    pub fn apps(&self) -> usize {
        self.graph.direct.len()
    }
}

impl AppGraph {
    /// The graph of `apps` (`Program::apps`).
    pub fn new(apps: &[al_ir::AppInfo]) -> AppGraph {
        let implied = apps.iter().any(|a| !a.implied_dependencies.is_empty());
        AppGraph {
            all: Graph::new(apps, Edges::All),
            declared: implied.then(|| Graph::new(apps, Edges::Declared)),
            differs: Mutex::default(),
            compiled_through_implied: Vec::new(),
            extended_enums: HashSet::new(),
            names_extended_enum: Mutex::default(),
        }
    }

    /// The graph of `program`'s apps, and the objects its compile's implied answers reach.
    pub fn of_program(program: &al_ir::Program) -> AppGraph {
        let (compiled_through_implied, extended_enums) = compiled_through_implied(program);
        AppGraph {
            compiled_through_implied,
            extended_enums,
            ..AppGraph::new(&program.apps)
        }
    }

    /// Marks `application-floor-implies-dependencies` when object `object` is an object of an app whose compile used an
    /// implied edge, or one such an app extends ([`AppGraph::of_program`]).
    pub fn mark_reached(&self, object: usize) {
        if self.compiled_through_implied.get(object) == Some(&true) {
            assume(Assumption::ApplicationFloorImpliesDependencies);
        }
    }

    /// [`mark_reached`](Self::mark_reached) for a call of routine `routine` (`body`) of object `object`, which also
    /// marks when the routine names an enum an app whose compile used an implied edge extends. Each routine is looked
    /// at once, on its first call (its body is decoded by then).
    pub fn mark_called(&self, object: usize, routine: usize, body: &al_ir::Routine) {
        self.mark_reached(object);
        if self.extended_enums.is_empty() {
            return;
        }
        let mut seen = self.names_extended_enum.lock().unwrap_or_else(|e| e.into_inner());
        let names = *(seen.entry((object, routine))).or_insert_with(|| {
            let mut one = al_ir::Object {
                routines: vec![body.clone()],
                ..Default::default()
            };
            names_any(&mut one, &self.extended_enums)
        });
        if names {
            assume(Assumption::ApplicationFloorImpliesDependencies);
        }
    }

    /// Every edge: for an answer whose use comes later, with [`differs`](Self::differs) (`ModuleInfo.Dependencies`).
    pub fn view_all(&self) -> View<'_> {
        View { graph: &self.all }
    }

    /// The answers of `ask` with every edge and with the declared edges only, when the program has implied edges: for a
    /// reader that works out once per run which of its answers differ (al-testrun `install::implied_install_apps`).
    pub fn both<T>(&self, ask: impl Fn(View<'_>) -> T) -> Option<(T, T)> {
        let declared = self.declared.as_ref()?;
        Some((ask(self.view_all()), ask(View { graph: declared })))
    }

    /// The assumption an answer of `ask` rests on: `Some` when the program has implied edges and the answer differs
    /// without them. Marks nothing; the caller marks where the answer is used.
    pub fn differs<T: PartialEq>(&self, ask: impl Fn(View<'_>) -> T) -> Option<Assumption> {
        let (all, declared) = self.both(ask)?;
        (all != declared).then_some(Assumption::ApplicationFloorImpliesDependencies)
    }

    /// `ask` with every edge. When the program has implied edges, `ask` runs again with the declared edges only, and
    /// assumption `application-floor-implies-dependencies` is marked when the answers differ.
    pub fn answer<T: PartialEq>(&self, ask: impl Fn(View<'_>) -> T) -> T {
        let answer = ask(View { graph: &self.all });
        if let Some(declared) = &self.declared {
            if ask(View { graph: declared }) != answer {
                assume(Assumption::ApplicationFloorImpliesDependencies);
            }
        }
        answer
    }

    /// [`answer`](Self::answer) for a question asked again and again with the same answers (the order of one event's
    /// subscribers): the declared answer is worked out once per `key`, the mark repeats on every ask that differed.
    pub fn answer_once<T: PartialEq>(&self, key: impl FnOnce() -> String, ask: impl Fn(View<'_>) -> T) -> T {
        let answer = ask(View { graph: &self.all });
        if let Some(declared) = &self.declared {
            let key = key();
            let known = self.differs.lock().ok().and_then(|m| m.get(&key).copied());
            let differs = known.unwrap_or_else(|| {
                let differs = ask(View { graph: declared }) != answer;
                if let Ok(mut m) = self.differs.lock() {
                    m.insert(key, differs);
                }
                differs
            });
            if differs {
                assume(Assumption::ApplicationFloorImpliesDependencies);
            }
        }
        answer
    }
}

/// Whether the compile of an object of kind `kind` of an app that used an implied edge is measured: an app of that form
/// with table extensions of Sales Line and Customer and codeunits (a TableNo Customer one, an event subscriber on
/// Customer) compiles and runs as BC gives it (corpus PR 1843, tests/al-language-xapp-p/WxlXpObjects.al,
/// tests/al-language/table-objects/extensions/xrec-insert-delete/XRecLayoutTests.al:420 `A_P_Modify`, :460
/// `A_P_ModifyProcAssigns`: the extension's fields and the subscriber are read and run in the tests). The tables it
/// extends are measured with it. Every other kind (a page, a report, an enum extension, a table of its own, ...) keeps
/// the mark: assumption `application-floor-implies-dependencies`.
fn compiled_as_measured(kind: al_ir::ObjKind) -> bool {
    matches!(kind, al_ir::ObjKind::TableExtension | al_ir::ObjKind::Codeunit)
}

/// Per object of `program`: whether it is an object of an app of `Program::implied_compile_apps` (of a kind the compile
/// does not measure, [`compiled_as_measured`]), or the object an
/// extension object of such an app extends (by kind and id, `ObjKind::extended`). When such an app extends an enum,
/// also the objects whose globals or declaration name that enum; and the enums such an app extends, for
/// [`AppGraph::mark_called`] (an enum's value list holds the values of its extensions). Empty when the program names
/// no app.
fn compiled_through_implied(program: &al_ir::Program) -> (Vec<bool>, HashSet<usize>) {
    let apps = &program.implied_compile_apps;
    if apps.is_empty() {
        return (Vec::new(), HashSet::new());
    }
    let of_app = |o: &al_ir::Object| apps.contains(&o.app) && !compiled_as_measured(o.kind);
    let extended: HashSet<(al_ir::ObjKind, u32)> = (program.objects.iter())
        .filter(|o| of_app(o))
        .filter_map(|o| Some((o.kind.extended()?, o.extends_id?)))
        .collect();
    let mut out: Vec<bool> = (program.objects.iter())
        .map(|o| of_app(o) || o.id.is_some_and(|id| extended.contains(&(o.kind, id))))
        .collect();
    let enums: HashSet<usize> = (program.objects.iter().enumerate())
        .filter(|(_, o)| o.kind == al_ir::ObjKind::Enum && o.id.is_some_and(|id| extended.contains(&(o.kind, id))))
        .map(|(i, _)| i)
        .collect();
    if enums.is_empty() {
        return (out, enums);
    }
    for (i, o) in program.objects.iter().enumerate() {
        let mut declaration = al_ir::Object {
            globals: o.globals.clone(),
            table: o.table.clone(),
            page: o.page.clone(),
            query: o.query.clone(),
            xmlport: o.xmlport.clone(),
            report: o.report.clone(),
            report_ext: o.report_ext.clone(),
            ..Default::default()
        };
        out[i] |= names_any(&mut declaration, &enums);
    }
    (out, enums)
}

/// Whether `o` holds a reference to one of the objects `targets` (al-ir `walk_object`).
fn names_any(o: &mut al_ir::Object, targets: &HashSet<usize>) -> bool {
    struct Seen<'t>(&'t HashSet<usize>, bool);
    impl al_ir::walk::RefVisitor for Seen<'_> {
        fn object(&mut self, r: &mut usize) {
            self.1 |= self.0.contains(r);
        }
        fn routine(&mut self, _: &mut usize, _: usize) {}
        fn field(&mut self, _: &mut usize, _: al_ir::walk::TableOf) {}
        fn expansion(&mut self, _: usize, _: al_ir::walk::ExpansionSite<'_>) {}
        fn control(&mut self, _: &mut usize) {}
    }
    let mut seen = Seen(targets, false);
    al_ir::walk::walk_object(o, &mut seen);
    seen.1
}

#[cfg(test)]
mod tests {
    use super::*;

    fn app(id: &str, deps: &[&str], implied: &[&str]) -> al_ir::AppInfo {
        al_ir::AppInfo {
            id: id.into(),
            dependencies: deps.iter().map(|d| d.to_string()).collect(),
            implied_dependencies: implied.iter().map(|d| d.to_string()).collect(),
            ..Default::default()
        }
    }

    fn marked(f: impl FnOnce()) -> bool {
        al_builtins::assumptions::clear_hits();
        f();
        al_builtins::assumptions::take_hit_bits().has(Assumption::ApplicationFloorImpliesDependencies)
    }

    #[test]
    fn an_answer_that_rests_on_an_implied_edge_is_marked_and_one_that_does_not_is_not() {
        // `b` sees `base` only through its implied edge; `c` declares it.
        let apps = [
            app("base", &[], &[]),
            app("b", &["base"], &["base"]),
            app("c", &["base"], &[]),
        ];
        let g = AppGraph::new(&apps);
        assert!(marked(|| assert!(g.answer(|v| v.depends(1, 0)))));
        assert!(!marked(|| assert!(g.answer(|v| v.depends(2, 0)))));
        // The same answer with and without the edge: not marked.
        assert!(!marked(|| assert!(!g.answer(|v| v.depends(0, 1)))));
        assert_eq!(g.answer(|v| v.ids(1).to_vec()), ["base"]);
    }

    #[test]
    fn a_dependency_id_two_apps_carry_names_both() {
        // Main's rule (events::app_dependencies, xRec's `depends`): every app with the id.
        let apps = [app("base", &[], &[]), app("BASE", &[], &[]), app("b", &["base"], &[])];
        let g = AppGraph::new(&apps);
        assert_eq!(g.view_all().direct(2), [0, 1]);
        assert!(g.answer(|v| v.depends(2, 1)));
    }

    #[test]
    fn a_program_without_implied_edges_never_marks() {
        let apps = [app("base", &[], &[]), app("b", &["base"], &[])];
        let g = AppGraph::new(&apps);
        assert!(g.declared.is_none());
        assert!(!marked(|| assert!(g.answer(|v| v.depends(1, 0)))));
    }

    #[test]
    fn answer_once_compares_once_per_key_and_marks_every_ask_that_differed() {
        let apps = [app("base", &[], &[]), app("b", &["base"], &["base"])];
        let g = AppGraph::new(&apps);
        let asks = std::cell::Cell::new(0);
        let ask = |v: View<'_>| {
            asks.set(asks.get() + 1);
            v.depends(1, 0)
        };
        assert!(marked(|| assert!(g.answer_once(|| "e".into(), ask))));
        assert!(marked(|| assert!(g.answer_once(|| "e".into(), ask))));
        // Two asks the first time (with and without), one after.
        assert_eq!(asks.get(), 3);
    }
}
