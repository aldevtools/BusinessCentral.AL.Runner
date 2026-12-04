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
    /// Every other shape (another obsolete state, no `MovedTo`, a transitive dependency, a `MovedTo` app compiled from
    /// source in the same run, a different name, a dependency table that is itself obsolete) is `None`.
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

    /// Whether any workspace table is the moved stub of a dependency's table ([`Self::moved_table_of_dependency`]).
    pub fn has_moved_table_stub(&self) -> bool {
        (0..self.objects.len()).any(|i| self.moved_table_of_dependency(i).is_some())
    }

    /// Pushes the AR0001 clashes `add_object` found, but not one whose every earlier object forms a moved stub pair
    /// with its object ([`Self::moved_table_of_dependency`], either way round: the load order of the two apps is free).
    pub(super) fn report_duplicates(&mut self, duplicates: Vec<Duplicate>) {
        for d in duplicates {
            let pair = |j: usize| {
                self.moved_table_of_dependency(d.object) == Some(j)
                    || self.moved_table_of_dependency(j) == Some(d.object)
            };
            if !d.with.iter().all(|&j| pair(j)) {
                self.diagnostics.push(d.diagnostic);
            }
        }
    }
}
