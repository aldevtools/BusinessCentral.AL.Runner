//! A table an app keeps as a stub after it moved the table to one of its dependencies (`ObsoleteState = Moved`).
//!
//! a workspace table kept as the `ObsoleteState = Moved` stub of a direct dependency's table (al-
//! runner issue 7914): `alcodes::duplicate_ids` lets it compile, `report_duplicates` drops the AR0001
//! clash of the pair, `pick_real` resolves to the dependency's table, `lower/assemble.rs` puts the
//! assumption on `ir::Program::assumes` (marked for every test) when a pair is not the one the pinned corpus measures
//! (`has_moved_table_stub_beyond_pin`). Entry points: `moved_table_of_dependency`.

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
        let text = |name: &str| Some(self.object_property(stub, name)?.trim_matches('\'').replace("''", "'"));
        let parts: Vec<String> = [("Reason", "ObsoleteReason"), ("Tag", "ObsoleteTag")]
            .into_iter()
            .filter_map(|(label, property)| Some(format!("{label}: {}.", text(property)?)))
            .collect();
        Some(format!(
            "Table '{}' is moved. {}",
            self.objects[stub].name,
            parts.join(" ")
        ))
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

    /// Whether a workspace table is the moved stub of a dependency's table ([`Self::moved_table_of_dependency`]) in a shape
    /// the pinned corpus does not measure ([`Self::is_pinned_pair`]), or an app binds the stub ([`Self::binds_moved_stub`]):
    /// the programs whose every test carries assumption `moved-table-stub-of-dependency` (`lower/assemble.rs`).
    pub fn has_moved_table_stub_beyond_pin(&self) -> bool {
        (0..self.objects.len()).any(|stub| {
            self.moved_table_of_dependency(stub).is_some_and(|live| {
                !self.is_pinned_pair(stub, live) || (0..self.apps.len()).any(|from| self.binds_moved_stub(from, stub))
            })
        })
    }

    /// Whether `stub` and `live` are the pair the pinned corpus measures (tests/al-language/table-objects/moved-tables/
    /// MvMovedTableTests.al, fixtures tests/al-language-xapp-a/MvXaLiveTable.al and tests/al-language-xapp-b/MvXbMovedStub.al,
    /// corpus PR 1363), each fact by equality: both apps compiled from source; the stub's properties are `DataClassification`,
    /// `ObsoleteState`, `ObsoleteReason`, `ObsoleteTag` and `MovedTo`, the live table's `DataClassification` only; both hold a
    /// `fields` and a `keys` section of the same text and nothing else (no trigger, no procedure, no variable), and no
    /// extension of either table exists. The pin varies none of these; each other shape is unmeasured and marks.
    fn is_pinned_pair(&self, stub: usize, live: usize) -> bool {
        let both_from_source = [stub, live]
            .iter()
            .all(|&t| self.kinds[self.objects[t].app] == AppKind::Workspace);
        let names = |t: usize| -> Vec<String> {
            let mut n: Vec<String> = self
                .object_ast(t)
                .properties()
                .map(|p| p.name().to_ascii_lowercase())
                .collect();
            n.sort();
            n
        };
        // The text of each section with its whitespace folded; `None` when the object holds a member other than a property
        // and the sections `fields` and `keys`.
        let body = |t: usize| -> Option<Vec<(String, String)>> {
            let o = self.object_ast(t);
            let others = o.triggers().count() + o.routines().count() + o.var_decls().count();
            let sections: Vec<(String, String)> = o
                .sections()
                .map(|s| {
                    let text = s.syntax().text().to_string();
                    (
                        s.name().to_ascii_lowercase(),
                        text.split_whitespace().collect::<Vec<_>>().join(" "),
                    )
                })
                .collect();
            let names: Vec<&str> = sections.iter().map(|(n, _)| n.as_str()).collect();
            (others == 0 && names == ["fields", "keys"]).then_some(sections)
        };
        both_from_source
            && self.extensions_of(stub).is_empty()
            && self.extensions_of(live).is_empty()
            && names(stub)
                == [
                    "dataclassification",
                    "movedto",
                    "obsoletereason",
                    "obsoletestate",
                    "obsoletetag",
                ]
            && names(live) == ["dataclassification"]
            && body(stub).is_some_and(|b| body(live) == Some(b))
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
