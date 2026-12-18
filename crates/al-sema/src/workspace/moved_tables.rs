//! A table an app keeps as a stub after it moved the table to one of its dependencies (`ObsoleteState = Moved`).
//!
//! a workspace table kept as the `ObsoleteState = Moved` stub of a direct dependency's table (al-
//! runner issue 7914): `alcodes::duplicate_ids` lets it compile, `report_duplicates` drops the AR0001
//! clash of the pair, `pick_real` resolves to the dependency's table, `lower/assemble.rs` puts the
//! assumption on `ir::Program::assumes` (marked for every test). Entry points: `moved_table_of_dependency`.

use super::{AppKind, Diagnostic, ObjKind, Workspace};

/// An AR0001 clash of `object` with the earlier objects `with` (`Workspace::add_object`), reported as `diagnostic`.
pub(super) struct Duplicate {
    pub object: usize,
    pub with: Vec<usize>,
    pub diagnostic: Diagnostic,
}

impl Workspace {
    /// The value of the object-level property `name` of object `i`, as written (a text keeps its quotes). An object of a
    /// scanned file has its properties from the scan, the others from their syntax tree.
    fn object_property(&self, i: usize, name: &str) -> Option<String> {
        let o = &self.objects[i];
        if self.files[o.file].lazy {
            return o
                .scanned_properties
                .iter()
                .find(|(n, _)| n.eq_ignore_ascii_case(name))
                .map(|(_, v)| v.trim().to_string());
        }
        self.object_ast(i)
            .properties()
            .find(|p| p.name().eq_ignore_ascii_case(name))
            .map(|p| p.value_text().trim().to_string())
    }

    /// The table of a direct dependency that the workspace table `i` is the moved stub of, when every fact of the
    /// measured pair holds (al-runner issue 7914, the reporter's alc 18.1 repro: alc compiles the pair; assumption
    /// `moved-table-stub-of-dependency`, probe corpus PR 1363):
    /// - `i` is a table of a workspace app with `ObsoleteState = Moved`;
    /// - its `MovedTo` is the id of an app that `i`'s app names as a dependency, and that app is loaded as a dependency
    ///   package or compiled from source in the same run (the stub's app compiles against it either way: corpus commit
    ///   00450b0a, tests/al-language-xapp-b/app.json and MvXbMovedStub.al:6-12, both fixture apps compiled from source);
    /// - that app declares a table with the same id and the same name, without an `ObsoleteState` property.
    ///
    /// Microsoft's Base Application 28.4 and Business Foundation are such pairs (tables 231, 308, 309, 310, 1263).
    /// Every other shape (another obsolete state, no `MovedTo`, a transitive dependency, a different name, a dependency
    /// table that is itself obsolete) is `None`.
    pub fn moved_table_of_dependency(&self, i: usize) -> Option<usize> {
        let o = &self.objects[i];
        if !(o.kind == ObjKind::Table && self.kinds[o.app] == AppKind::Workspace) {
            return None;
        }
        let id = o.id?;
        let same_id = self.by_id.get(&(ObjKind::Table, id))?;
        if same_id.len() < 2 {
            return None;
        }
        let state = self.object_property(i, "ObsoleteState")?;
        if !state.eq_ignore_ascii_case("Moved") {
            return None;
        }
        let moved_to = self.object_property(i, "MovedTo")?;
        let moved_to = moved_to.trim_matches('\'');
        let app = self.apps.iter().position(|a| a.id.eq_ignore_ascii_case(moved_to))?;
        if !self.declares_dependency(o.app, moved_to) {
            return None;
        }
        same_id.iter().copied().find(|&j| {
            let t = &self.objects[j];
            t.app == app && t.name.eq_ignore_ascii_case(&o.name) && self.object_property(j, "ObsoleteState").is_none()
        })
    }

    /// AL0797 for a reference to table `found` written in `file`, when the reference finds the Moved stub of a pair
    /// ([`Self::moved_table_of_dependency`]) from an app that BC lets see the stub's app and not the live table's app
    /// ([`Self::sees_on_bc`]; assumption `moved-table-stub-of-dependency`, probe corpus PR 1939, measured on BC 27, 28
    /// and 29). Must-not-compile 4120 to 4122 and 4124 to 4132: an app on the stub's app only; 4144 and 4145: an app on
    /// an app that propagates the stub's app; 4140 to 4143: no AL0797 for an app that sees the live app through an app
    /// with `propagateDependencies`. `None` when the answer depends on an app whose manifest was not read: main's result.
    ///
    /// The text is `Table 'X' is moved. ` and then `Reason: R.` and `Tag: T.` for the stub's `ObsoleteReason` and
    /// `ObsoleteTag`, each when the stub sets it, joined by a space (4120 both, 4136 no reason, 4137 no tag, 4138
    /// neither: the text ends in the space).
    pub(crate) fn moved_stub_named_alone(&self, file: usize, found: usize) -> Option<String> {
        let id = self.objects[found].id?;
        let stub = self.by_id.get(&(ObjKind::Table, id))?.iter().copied().find(|&i| {
            self.moved_table_of_dependency(i)
                .is_some_and(|live| found == i || found == live)
        })?;
        if !self.binds_moved_stub(self.files[file].app, stub) {
            return None;
        }
        Some(self.moved_message(stub))
    }

    /// The AL0797 text of the Moved table `stub`: `Table 'X' is moved. ` and then `Reason: R.` and `Tag: T.` for its
    /// `ObsoleteReason` and `ObsoleteTag`, each when it sets it, joined by a space (corpus PR 1939, must-not-compile 4120
    /// both, 4136 no reason, 4137 no tag, 4138 neither: the text ends in the space).
    fn moved_message(&self, stub: usize) -> String {
        let text = |name: &str| Some(self.object_property(stub, name)?.trim_matches('\'').replace("''", "'"));
        let parts: Vec<String> = [("Reason", "ObsoleteReason"), ("Tag", "ObsoleteTag")]
            .into_iter()
            .filter_map(|(label, property)| Some(format!("{label}: {}.", text(property)?)))
            .collect();
        format!("Table '{}' is moved. {}", self.objects[stub].name, parts.join(" "))
    }

    /// AL0797 for object `from` (a workspace object, without `ObsoleteState` of its own) that names table `found`:
    /// [`Self::moved_stub_named_alone`] first, then [`Self::moved_without_live_app`]. The one answer of every site that
    /// resolves a table name: a Record type, `Database::`, a `TableRelation`, a CalcFormula and a `SourceTable`.
    pub(crate) fn moved_table_named(&self, from: usize, found: usize) -> Option<String> {
        self.moved_stub_named_alone(self.objects[from].file, found)
            .or_else(|| self.moved_without_live_app(from, found))
    }

    /// The AL0797 text for object `from` naming table `target`, when every fact of the measured shape holds
    /// (assumption `moved-table-without-live-app`; al-runner issue 10956):
    /// - `target` is a table of the app of `from` or of an app it sees (corpus PR 2377, must-not-compile 5523 to 5526:
    ///   its own app, BC 27.4, 28.4 and 29.0; a dependency package on 28.4 and a Record variable, CalcFormula, page field,
    ///   `modify`, `Database::` and `SourceTable` on 27.5 and 28.4, measured with a local AL compiler for this entry, no
    ///   probe pull request yet);
    /// - it has `ObsoleteState = Moved`, a `MovedTo`, an `ObsoleteReason` and an `ObsoleteTag`;
    /// - `from` has no `ObsoleteState` of its own (the compiler accepts the name there, measured with a local AL compiler);
    /// - no loaded app has the id `MovedTo` names, and no app `from`'s app sees declares it as a dependency (the live
    ///   table's app may be one the run does not load; then BC lets the name find the live table). The stub of a loaded
    ///   dependency's table is [`Self::moved_stub_named_alone`]'s, with its own pins.
    ///
    /// Every other shape (another obsolete state, a missing property, a `MovedTo` that names a loaded app) is `None`:
    /// main's result.
    pub(crate) fn moved_without_live_app(&self, from: usize, target: usize) -> Option<String> {
        let (f, t) = (&self.objects[from], &self.objects[target]);
        let moved_to = self.object_property(target, "MovedTo")?;
        let moved_to = moved_to.trim_matches('\'');
        let names_moved_to = |a: &super::AppSource| a.id.eq_ignore_ascii_case(moved_to);
        let live_app_unseen = !self.apps.iter().any(names_moved_to)
            && !self.visible[f.app].iter().chain([&f.app]).any(|&a| {
                self.apps[a]
                    .dependencies
                    .iter()
                    .any(|d| d.eq_ignore_ascii_case(moved_to))
            });
        let pinned = t.kind == ObjKind::Table
            && (t.app == f.app || self.sees(f.app, t.app))
            && self
                .object_property(target, "ObsoleteState")
                .is_some_and(|s| s.eq_ignore_ascii_case("Moved"))
            && self.object_property(from, "ObsoleteState").is_none()
            && self.object_property(target, "ObsoleteReason").is_some()
            && self.object_property(target, "ObsoleteTag").is_some()
            && live_app_unseen;
        pinned.then(|| self.moved_message(target))
    }

    /// Whether a name written in app `from` that finds table `stub` binds it: `stub` is the Moved stub of a pair
    /// ([`Self::moved_table_of_dependency`]) and BC lets `from` see the stub's app and not the live table's app
    /// ([`Self::sees_on_bc`]; corpus PR 1939: AL0797 for a plain name, must-not-compile 4120 and 4144; the stub's own
    /// field compiles for a namespace-qualified name, 4133). `false` when the answer is not known: main's result, the
    /// live table.
    pub(crate) fn binds_moved_stub(&self, from: usize, stub: usize) -> bool {
        let Some(live) = self.moved_table_of_dependency(stub) else {
            return false;
        };
        self.sees_on_bc(from, self.objects[stub].app) == Some(true)
            && self.sees_on_bc(from, self.objects[live].app) == Some(false)
    }

    /// Sets `propagateDependencies` of the apps whose manifest the caller read: (app id, value).
    pub fn set_propagate_dependencies(&mut self, apps: Vec<(String, bool)>) {
        self.propagate_dependencies = apps;
    }

    /// Whether BC lets app `from` see app `target`: `from` itself, an app it names as a dependency, or an app named by
    /// an app it sees through a dependency with `propagateDependencies: true` (corpus PR 1939: must-not-compile 4140
    /// and 4141 an app on fixture U, which propagates fixture A; 4142 and 4143 an app on fixtures B and U; 4120 an app
    /// on fixture B, which does not propagate, does not see A). The runner's own visibility (`sees`) follows every
    /// dependency. `None` when an app on the way whose manifest was not read sees `target`.
    fn sees_on_bc(&self, from: usize, target: usize) -> Option<bool> {
        let target_id = &self.apps[target].id;
        if from == target || self.declares_dependency(from, target_id) {
            return Some(true);
        }
        let index = |id: &String| self.apps.iter().position(|a| a.id.eq_ignore_ascii_case(id));
        let mut stack: Vec<usize> = self.apps[from].dependencies.iter().filter_map(index).collect();
        let (mut seen, mut unknown) = (Vec::new(), false);
        while let Some(d) = stack.pop() {
            if seen.contains(&d) {
                continue;
            }
            seen.push(d);
            let propagates = self
                .propagate_dependencies
                .iter()
                .find(|(id, _)| id.eq_ignore_ascii_case(&self.apps[d].id))
                .map(|&(_, p)| p);
            match propagates {
                Some(true) if self.declares_dependency(d, target_id) => return Some(true),
                Some(true) => stack.extend(self.apps[d].dependencies.iter().filter_map(index)),
                Some(false) => {}
                None => unknown |= self.visible[d].contains(&target),
            }
        }
        (!unknown).then_some(false)
    }

    /// Whether any workspace table is the moved stub of a dependency's table ([`Self::moved_table_of_dependency`]).
    pub fn has_moved_table_stub(&self) -> bool {
        (0..self.objects.len()).any(|i| self.moved_table_of_dependency(i).is_some())
    }

    /// Pushes the AR0001 clashes `add_object` found, but not one whose every earlier object forms a moved stub pair
    /// with its object ([`Self::moved_table_of_dependency`], either way round: the load order of the two apps is free).
    pub(super) fn report_duplicates(&mut self, duplicates: Vec<Duplicate>) {
        for d in duplicates {
            let stub_of = self.moved_table_of_dependency(d.object);
            let pair = |j: usize| stub_of == Some(j) || self.moved_table_of_dependency(j) == Some(d.object);
            if !d.with.iter().all(|&j| pair(j)) {
                self.diagnostics.push(d.diagnostic);
            }
        }
    }
}
