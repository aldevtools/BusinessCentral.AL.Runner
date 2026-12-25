//! A table an app keeps as a stub after it moved the table to one of its dependencies (`ObsoleteState = Moved`).
//!
//! a workspace table kept as the `ObsoleteState = Moved` stub of a direct dependency's table (al-
//! runner issue 7914): `alcodes::duplicate_ids` lets it compile, `report_duplicates` drops the AR0001
//! clash of the pair, `pick_real` resolves to the dependency's table, `lower/assemble.rs` puts both
//! tables of a pair that is not the one the pinned corpus measures (`moved_table_stubs_beyond_pin`) on
//! `ir::Program::assumed_objects` (a test that uses one carries the assumption). Entry points: `moved_table_of_dependency`.

use super::{AppKind, Diagnostic, ObjKind, Workspace, fold_name};
use al_syntax::{SyntaxKind, SyntaxNode, ast};

/// An AR0001 clash of `object` with the earlier objects `with` (`Workspace::add_object`), reported as `diagnostic`.
pub(super) struct Duplicate {
    pub object: usize,
    pub with: Vec<usize>,
    pub diagnostic: Diagnostic,
}

/// What holds a name that finds a table (`Workspace::moved_table_named`).
#[derive(Clone)]
pub(crate) enum Holder {
    /// The object: a property, a variable section, a procedure, an attribute.
    Object,
    /// The field, control, action or `modify` block that contains the name (its trigger, its relation or formula), with its
    /// `ObsoleteState` as written.
    Member(Option<String>),
    /// A `modify` block of the member `member` of the extended object or of another extension of it, in the part `place` of
    /// the extension (a table field, a page control or action, a report data item or request page control). Its trigger is
    /// judged whatever the state of the base member (5623 to 5628, 5633 to 5681; [`Workspace::judged_by_holder`]), unless
    /// `judged` is false: the block sets a state of its own (AL0246 comes first, 5620 to 5622) or it modifies a request page
    /// action (the body of its triggers is not analyzed, 5647, 5648, 5668, 5669).
    Modify { member: String, place: Place, judged: bool },
}

/// The part of an object that holds a member: the first of its `dataset`, `layout`, `actions` and `fields` sections around
/// it, and whether that is inside a `requestpage`. A `modify` block changes a member of its own part only: a report's column
/// and its request page control, or a page's control and its action, may share a name (corpus PR 2394 and
/// [`Workspace::modified_member`]).
#[derive(Clone, PartialEq, Eq)]
pub(crate) struct Place {
    part: Option<String>,
    request: bool,
}

impl Place {
    /// The place of the section or member at `node`.
    fn of(node: &SyntaxNode) -> Self {
        let outer: Vec<String> = node
            .ancestors()
            .filter_map(ast::Section::cast)
            .map(|s| s.name().to_ascii_lowercase())
            .collect();
        Place {
            part: outer
                .iter()
                .find(|n| matches!(n.as_str(), "dataset" | "layout" | "actions" | "fields"))
                .cloned(),
            request: outer.iter().any(|n| n == "requestpage"),
        }
    }

    /// Whether this is the actions of a request page.
    fn is_request_actions(&self) -> bool {
        self.request && self.part.as_deref() == Some("actions")
    }
}

/// How a name that finds a table is written and what holds it (`Workspace::moved_table_named`).
pub(crate) struct Naming {
    /// The name carries its namespace (`Ns."Name"`).
    pub qualified: bool,
    /// The name is a table id (`Record 50100`, `SourceTable = 50100`).
    pub by_id: bool,
    /// The name follows `Database::` (or an `EventSubscriber`'s `Database::`): a qualified name finds AL0797 there too, and
    /// the member that holds it excuses it alone (the object's `Moved` state does not).
    pub database_const: bool,
    /// What holds the name.
    pub holder: Holder,
}

impl Naming {
    /// A name written as `parts` (the parts of `Ns."Name"` or one part), held by the object.
    pub(crate) fn of_parts(parts: &[String]) -> Self {
        Naming {
            qualified: parts.len() > 1,
            by_id: parts.len() == 1 && parts[0].parse::<u32>().is_ok(),
            database_const: false,
            holder: Holder::Object,
        }
    }

    /// The same, held by the member that contains `node`: the nearest enclosing section (a field, a page control or action, a
    /// `modify` block), whose own `ObsoleteState` counts; a `modify` block's is that of its base field
    /// ([`Self::judged_by_holder`]). The one place that reads the holder, so that a relation, a formula, a variable and
    /// `Database::` in a trigger all get it.
    pub(crate) fn held_at(self, node: &SyntaxNode) -> Self {
        let holder = node
            .ancestors()
            .find_map(ast::Section::cast)
            .map_or(Holder::Object, |section| {
                let own = section
                    .properties()
                    .find(|p| p.name().eq_ignore_ascii_case("ObsoleteState"))
                    .map(|p| p.value_text().trim().to_string());
                // A name in a trigger of a `modify` block follows its base field; a relation or a formula there is the
                // block's own (5572, 5578: AL0797 whatever state the block sets, which AL0246 does not hide).
                let in_trigger = node
                    .ancestors()
                    .take_while(|n| n.kind() != SyntaxKind::Section)
                    .any(|n| n.kind() == SyntaxKind::Trigger);
                if in_trigger && section.name().eq_ignore_ascii_case("modify") {
                    let place = Place::of(section.syntax());
                    Holder::Modify {
                        member: section.args().into_iter().next().unwrap_or_default(),
                        // 5647, 5648, 5668, 5669: `requestpage { actions { modify(..) } }`.
                        judged: own.is_none() && !place.is_request_actions(),
                        place,
                    }
                } else {
                    Holder::Member(own.filter(|_| !section.name().eq_ignore_ascii_case("modify")))
                }
            });
        Naming { holder, ..self }
    }

    /// The same, written after `Database::`.
    pub(crate) fn after_database(self) -> Self {
        Naming {
            database_const: true,
            ..self
        }
    }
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

    /// AL0797 for object `from` (a workspace object) that names table `found` in the way `naming` says:
    /// [`Self::moved_stub_named_alone`] first, then [`Self::moved_without_live_app`]. The one answer of every site that
    /// resolves a table name (a Record type, `Database::`, a `TableRelation`, a CalcFormula, a `SourceTable`, a data item,
    /// a `TableNo`, a `Permissions` entry); the caller only says how the name is written and who holds it.
    pub(crate) fn moved_table_named(&self, from: usize, found: usize, naming: &Naming) -> Option<String> {
        // 4133 and 4134 of corpus PR 1939 and the matrix of assumption `moved-table-without-live-app`: a name written with
        // its namespace compiles at every site but `Database::`.
        if naming.qualified && !naming.database_const {
            return None;
        }
        self.moved_stub_named_alone(self.objects[from].file, found)
            .or_else(|| self.moved_without_live_app(from, found, naming))
    }

    /// The AL0797 text for object `from` naming table `target`, when every fact of the measured shape holds
    /// (assumption `moved-table-without-live-app`; al-runner issue 10956; the matrix of the compiler on BC 27, 28 and 29,
    /// each fact the same on all three, in the PR's table):
    /// - `target` is a table with `ObsoleteState = Moved` and a `MovedTo`; its `ObsoleteReason` and `ObsoleteTag` only
    ///   shape the text ([`Self::moved_message`]: the compiler's text without a reason or a tag);
    /// - `from`'s app is the app of `target` or names it as a dependency, or an app that propagates it ([`Self::sees_on_bc`]
    ///   is `Some(true)`; a dependency one level down that does not propagate gives AL0185, not AL0797);
    /// - no other table of the same name (of the same id, when the name is an id) is in `from`'s view: every app that
    ///   declares one is known not to be seen ([`Self::sees_on_bc`] is `Some(false)`). The name then finds that table.
    ///   `MovedTo` does not decide: a table of the same name finds no AL0797 whichever app `MovedTo` names, and with none
    ///   the compiler reports AL0797 also when the app `MovedTo` names is seen;
    /// - the holder of the name is judged ([`Self::judged_by_holder`]): the compiler accepts the name in an object or a
    ///   field that is itself Moved.
    ///
    /// Every other shape (another obsolete state of the target, no `MovedTo`, an app on the way that is not loaded or
    /// whose manifest was not read) is `None`: main's result.
    pub(crate) fn moved_without_live_app(&self, from: usize, target: usize, naming: &Naming) -> Option<String> {
        let f = &self.objects[from];
        let pinned = self.is_moved_table(target)
            && self.judged_by_holder(from, naming)
            && self.alone_in_view(f.app, target, naming.by_id);
        pinned.then(|| self.moved_message(target))
    }

    /// Whether app `from` sees table `target` by BC's rule ([`Self::sees_on_bc`]) and no other table of its name (of its id,
    /// when the name is an id) is in `from`'s view: every app that declares one is known not to be seen (and no app in view is missing: it may declare one). The name then
    /// finds `target`.
    pub(super) fn alone_in_view(&self, from: usize, target: usize, by_id: bool) -> bool {
        let t = &self.objects[target];
        let name = fold_name(&t.name);
        self.sees_on_bc(from, t.app) == Some(true)
            && !self.has_unloaded_dependency(from)
            && self.objects.iter().enumerate().all(|(j, o)| {
                let same = o.kind == ObjKind::Table
                    && (fold_name(&o.name) == name || (by_id && o.id.is_some() && o.id == t.id));
                j == target || !same || self.sees_on_bc(from, o.app) == Some(false)
            })
    }

    /// Whether the holder of `naming` is in a state the compiler judges the name in (the matrix of assumption
    /// `moved-table-without-live-app`, same on BC 27, 28 and 29): a Record variable, parameter, return value, relation and
    /// formula compile in a Moved table or a Moved field and nowhere else; `Database::` in a member's trigger compiles in a
    /// Moved member only, so a field of a Moved table that is not Moved gives AL0797.
    fn judged_by_holder(&self, from: usize, naming: &Naming) -> bool {
        let object = Self::reports_in_state(self.object_property(from, "ObsoleteState").as_deref());
        match &naming.holder {
            Holder::Object => object,
            Holder::Member(state) if naming.database_const => Self::reports_in_state(state.as_deref()),
            Holder::Member(state) => object && Self::reports_in_state(state.as_deref()),
            Holder::Modify { member, place, judged } => {
                *judged && self.judged_in_modify(from, member, place, naming, object)
            }
        }
    }

    /// Whether a name in a trigger of a `modify` block of `member` in extension `ext` is judged, by the matrix of corpus PRs
    /// 2394, 2406 and 2657 (5623 to 5628, 5633 to 5763, 6100 to 6107: a table field, a page control or action, a
    /// report data item or request page control; a Record variable and `Database::`, the same on BC 27, 28 and 29). The
    /// compiler gives AL0797 whatever the state of the base member and of the extension, and whatever the state of the
    /// extended object: a table in each state, a page or a report that is not marked, `Pending` or `Removed`. The member is
    /// the one of the block's own part ([`Self::modified_member`]). A Record variable is judged there (`object`: the
    /// extension's own state is judged). `Database::` is not judged where another error hides it: a base member that is
    /// `Removed` (AL0169, AL0433, 5626, 5635, 5656), a page or a report that is or holds a `Removed` (AL0169: the object, a
    /// member, whichever member the block changes), a report column (AL0162), an extended table that is `Moved` (AL0797 at its `extends` clause only, 5653 and 5674); another state of
    /// the base member was not measured. A member that neither the extended object nor an extension the naming app sees
    /// declares keeps main's result.
    fn judged_in_modify(&self, ext: usize, member: &str, place: &Place, naming: &Naming, object: bool) -> bool {
        let extension = &self.objects[ext];
        let table = extension.kind == ObjKind::TableExtension;
        let Some(extended) = self
            .extension_target(ext)
            .filter(|_| table || matches!(extension.kind, ObjKind::PageExtension | ObjKind::ReportExtension))
        else {
            return false;
        };
        let extended_state = self.object_property(extended, "ObsoleteState");
        let extended_state = extended_state.as_deref();
        // A table in each state the matrix has; a page or a report with none, `Pending` or `Removed`.
        if !(if table {
            Self::reports_in_state_or_moved(extended_state)
        } else {
            Self::reports_in_state(extended_state)
        }) {
            return false;
        }
        let Some((kind, state)) = self.modified_member(ext, extended, member, place) else {
            return false;
        };
        if !naming.database_const {
            return object;
        }
        !extended_state.is_some_and(|s| s.eq_ignore_ascii_case("Moved"))
            && (table || !self.declares_removed(extended))
            && !kind.eq_ignore_ascii_case("column")
            // A base member with no state or `Pending`; `Moved` only on a table field (5627, 5628).
            && state.as_deref().is_none_or(|s| {
                s.eq_ignore_ascii_case("Pending") || (table && s.eq_ignore_ascii_case("Moved"))
            })
    }

    /// Whether the object `i` or one of its members sets `ObsoleteState = Removed`. `Removed` is no value of a page or a
    /// report, or of their members (AL0169); the compiler then reports no AL0797 for a `Database::` of a trigger of an
    /// extension, also of a member that is not the `Removed` one (round 8 of corpus PR 2394).
    fn declares_removed(&self, i: usize) -> bool {
        let removed = |state: Option<&str>| state.is_some_and(|s| s.eq_ignore_ascii_case("Removed"));
        removed(self.object_property(i, "ObsoleteState").as_deref())
            || ast::sections_in(self.object_ast(i).syntax()).iter().any(|m| {
                m.properties()
                    .find(|p| p.name().eq_ignore_ascii_case("ObsoleteState"))
                    .is_some_and(|p| removed(Some(p.value_text().trim())))
            })
    }

    /// Whether `ObsoleteState` is one the matrix measured on a member: none, `Pending`, `Removed` or `Moved`.
    fn reports_in_state_or_moved(state: Option<&str>) -> bool {
        state.is_none_or(|s| Self::reports_in_state(Some(s)) || s.eq_ignore_ascii_case("Moved"))
    }

    /// The keyword and the `ObsoleteState` as written (`None`: none) of the member `name` that a `modify` block of
    /// extension `ext` changes: a table `field`, a page `field` or `action`, a report `dataitem`, `column` or request page
    /// `field` or `action`. The member is in the same part of the object as the block (`place`: a report's column and its
    /// request page control may share a name) and is declared by `extended` or by another extension of it (the compiler
    /// accepts the `modify` of a member another extension adds, corpus PR 2394 round 8). Another extension counts when
    /// BC lets `ext`'s app see its app, which includes the same app ([`Self::sees_on_bc`]; 5730 to 5761 the same app,
    /// 5762, 5763 and 6100 to 6107 a dependency). `None` when no such member is found.
    fn modified_member(
        &self,
        ext: usize,
        extended: usize,
        name: &str,
        place: &Place,
    ) -> Option<(String, Option<String>)> {
        let others = self.extensions_of(extended).iter().copied().filter(|&o| {
            o != ext
                && self.objects[o].kind == self.objects[ext].kind
                && self.sees_on_bc(self.objects[ext].app, self.objects[o].app) == Some(true)
        });
        std::iter::once(extended).chain(others).find_map(|target| {
            let with_id = matches!(self.objects[target].kind, ObjKind::Table | ObjKind::TableExtension);
            ast::sections_in(self.object_ast(target).syntax())
                .into_iter()
                .find(|m| {
                    let keyword = m.name().to_ascii_lowercase();
                    // A table field is `field(Id; Name; Type)`, every other member `keyword(Name; ...)`.
                    let at = usize::from(with_id && keyword == "field");
                    matches!(keyword.as_str(), "field" | "action" | "dataitem" | "column")
                        && m.args().get(at).is_some_and(|n| n.eq_ignore_ascii_case(name))
                        && Place::of(m.syntax()) == *place
                })
                .map(|m| {
                    let state = m
                        .properties()
                        .find(|p| p.name().eq_ignore_ascii_case("ObsoleteState"))
                        .map(|p| p.value_text().trim().to_string());
                    (m.name().to_string(), state)
                })
        })
    }

    /// Whether a name inside an object or a member with this `ObsoleteState` is judged: none, `Pending` and `Removed` give
    /// AL0797 and `Moved` compiles (the matrix: a table, a table field and a table extension's field with each state; no
    /// other object kind takes `Moved`, AL0169, AL0124). Any other value is not judged.
    fn reports_in_state(state: Option<&str>) -> bool {
        state.is_none_or(|s| s.eq_ignore_ascii_case("Pending") || s.eq_ignore_ascii_case("Removed"))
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

    /// Whether table `i` is one the matrix of assumption `moved-table-without-live-app` measured: a table with
    /// `ObsoleteState = Moved` and a `MovedTo`.
    fn is_moved_table(&self, i: usize) -> bool {
        self.objects[i].kind == ObjKind::Table
            && self
                .object_property(i, "ObsoleteState")
                .is_some_and(|s| s.eq_ignore_ascii_case("Moved"))
            && self.object_property(i, "MovedTo").is_some()
    }

    /// Whether a name written in app `from` that finds table `moved` binds it: it is a Moved table with a `MovedTo` that
    /// is alone in `from`'s view ([`Self::alone_in_view`]; assumption `moved-table-without-live-app`, must-not-compile
    /// 5583 and 5585). A table of its name that the runner's wider view finds is not in BC's. `by_id`: the name is an id.
    pub(crate) fn binds_moved_table(&self, from: usize, moved: usize, by_id: bool) -> bool {
        self.is_moved_table(moved) && self.alone_in_view(from, moved, by_id)
    }

    /// Whether the text of a file of app `from` can hold a name of table `table`: its name as written in source (a `"` is
    /// doubled; its id when `by_id`) is written anywhere, folded like [`fold_name`], the fold of `by_name`; in the file that
    /// declares the table, one more time than the declaration. A superset of the name sites on purpose: the marks of
    /// [`Self::moved_tables_bound_over_unseen`] and [`Self::moved_table_stubs_beyond_pin`] are set before any name is
    /// resolved (a cached run resolves none of them), so it reads the text and never misses a name. An app with no such
    /// text binds nothing.
    fn names_table(&self, from: usize, table: usize, by_id: bool) -> bool {
        let declared_in = self.objects[table].file;
        self.files
            .iter()
            .enumerate()
            .filter(|(_, f)| f.app == from)
            .any(|(fi, _)| {
                self.written_in(self.text(fi), table, by_id)
                    .nth(usize::from(fi == declared_in))
                    .is_some()
            })
    }

    /// The places of `text` that hold the name of table `table` (its id when `by_id`), folded, overlapping matches
    /// included; see [`Self::names_table`].
    fn written_in(&self, text: &str, table: usize, by_id: bool) -> impl Iterator<Item = usize> {
        let t = &self.objects[table];
        let needle = match (by_id, t.id) {
            (true, Some(id)) => id.to_string(),
            _ => fold_name(&t.name.replace('"', "\"\"")),
        };
        let text = fold_name(text);
        (0..text.len()).filter(move |&i| text.is_char_boundary(i) && text[i..].starts_with(&needle))
    }

    /// The tables whose own text, or the text of an extension of them, in app `from` holds the name of table `table` (its id
    /// when `by_id`): a relation or a formula of theirs can name it, whatever its shape. And the pages, reports, queries and
    /// XmlPorts that hold it in a property with `Database::` (a link, a view, a filter), themselves or in an extension: the
    /// property keeps the number alone.
    fn holders(&self, from: usize, table: usize, by_id: bool) -> impl Iterator<Item = usize> {
        let holds = move |o: &usize| {
            let o = &self.objects[*o];
            o.app == from
                && self.written_in(self.text(o.file), table, by_id).next().is_some()
                && self.object_node(o).is_some_and(|n| {
                    let named = |text: &str| self.written_in(text, table, by_id).next().is_some();
                    match o.kind {
                        ObjKind::Table | ObjKind::TableExtension => named(&n.syntax().text().to_string()),
                        _ => (n.syntax().descendants().filter_map(al_syntax::ast::Property::cast)).any(|p| {
                            let mut tokens = p.syntax().descendants_with_tokens().filter_map(|e| e.into_token());
                            tokens.any(|t| fold_name(t.text()) == "database") && named(&p.syntax().text().to_string())
                        }),
                    }
                })
        };
        let kinds = [
            ObjKind::Table,
            ObjKind::Page,
            ObjKind::Report,
            ObjKind::Query,
            ObjKind::XmlPort,
        ];
        (0..self.objects.len()).filter(move |&i| {
            kinds.contains(&self.objects[i].kind) && (holds(&i) || self.extensions_of(i).iter().any(holds))
        })
    }

    /// Whether a name in app `from` binds the Moved table `moved` ([`Self::binds_moved_table`]) where the runner's wider view
    /// finds another table of `group`, the tables of that name (of that id, when `by_id`).
    fn bound_over_unseen(&self, from: usize, moved: usize, by_id: bool, group: &[usize]) -> bool {
        self.binds_moved_table(from, moved, by_id)
            && group
                .iter()
                .any(|&o| o != moved && self.sees(from, self.objects[o].app))
    }

    /// Whether `Database::` and the name of table number `id` in app `from` names a table of
    /// [`Self::moved_tables_bound_over_unseen`]. The number looks no table up at run time, so the lowering marks the place
    /// that holds it (`Lowerer::object_number`); a condition of a table is under [`Self::holders`].
    pub(crate) fn moved_number_over_unseen(&self, from: usize, id: u32) -> bool {
        self.by_id.get(&(ObjKind::Table, id)).into_iter().flatten().any(|&t| {
            self.by_name
                .get(&(ObjKind::Table, fold_name(&self.objects[t].name)))
                .is_some_and(|group| group.len() > 1 && self.bound_over_unseen(from, t, false, group))
        })
    }

    /// The Moved tables that a name of the workspace binds where main bound another table: the Moved table is alone in an
    /// app's view ([`Self::binds_moved_table`]) and the runner's wider view finds a table of the same name or id in an app
    /// that BC does not let that app see, and a file of that app names the table ([`Self::names_table`]). Where such a name
    /// compiles (a namespace-qualified name, a name held by a Moved table or field) the binding is the compiler's and its
    /// run-time behavior is not measured: a test that uses the table is flagged (assumption `moved-table-without-live-app`,
    /// `lower/assemble.rs`). Where it does not compile the program is refused first. The Moved stub of a pair comes with its
    /// live table: the run time reads that one ([`Self::moved_table_of_dependency`]). The tables of that app that can name it in
    /// a relation, a formula or a condition come with it ([`Self::holders`]): a use of their fields reads the binding too.
    pub fn moved_tables_bound_over_unseen(&self) -> Vec<usize> {
        let by_id = self
            .by_id
            .iter()
            .filter(|(k, v)| k.0 == ObjKind::Table && v.len() > 1)
            .map(|(_, v)| (true, v));
        let by_name = self
            .by_name
            .iter()
            .filter(|(k, v)| k.0 == ObjKind::Table && v.len() > 1)
            .map(|(_, v)| (false, v));
        let bound = |moved: usize, by_id: bool, group: &[usize]| -> Vec<usize> {
            if !self.is_moved_table(moved) {
                return Vec::new();
            }
            let binding: Vec<usize> = (0..self.apps.len())
                .filter(|&from| {
                    self.bound_over_unseen(from, moved, by_id, group) && self.names_table(from, moved, by_id)
                })
                .collect();
            let own = binding.first().map(|_| moved);
            own.into_iter()
                .chain(own.and_then(|m| self.moved_table_of_dependency(m)))
                .chain(binding.iter().flat_map(|&from| self.holders(from, moved, by_id)))
                .collect()
        };
        by_id
            .chain(by_name)
            .flat_map(|(by_id, group)| group.iter().flat_map(move |&moved| bound(moved, by_id, group)))
            .collect()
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
    pub(crate) fn sees_on_bc(&self, from: usize, target: usize) -> Option<bool> {
        let target_id = &self.apps[target].id;
        if from == target || self.declares_dependency(from, target_id) {
            return Some(true);
        }
        // The loaded apps `app` names, and whether it names one that is not loaded (that one may propagate anything: the
        // rule of `has_unloaded_dependency`, with the apps `from` sees deciding about the aggregate).
        let sees_base = self.visible_has_base_application(&self.visible[from]);
        let dependencies = |app: usize| {
            let ids = &self.apps[app].dependencies;
            let loaded: Vec<usize> = ids
                .iter()
                .filter_map(|id| self.apps.iter().position(|a| a.id.eq_ignore_ascii_case(id)))
                .collect();
            (loaded, self.names_unloaded(ids, sees_base))
        };
        let (mut stack, mut unknown) = dependencies(from);
        let mut seen = Vec::new();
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
                Some(true) => {
                    let (loaded, unloaded) = dependencies(d);
                    stack.extend(loaded);
                    unknown |= unloaded;
                }
                Some(false) => {}
                None => unknown |= self.visible[d].contains(&target) || dependencies(d).1,
            }
        }
        (!unknown).then_some(false)
    }

    /// Both tables of each pair whose stub is the moved stub of a dependency's table ([`Self::moved_table_of_dependency`]) in
    /// a shape the pinned corpus does not measure ([`Self::is_pinned_pair`]), or whose stub a name binds: an app that
    /// would bind it ([`Self::binds_moved_stub`]) writes its name or id ([`Self::names_table`]). A test that uses one
    /// carries assumption `moved-table-stub-of-dependency` (`lower/assemble.rs`). An app that only sees the stub leaves the
    /// pair pinned: corpus PR 1939 adds one beside it (fixture XApp V, on XApp B, not on XApp A).
    pub fn moved_table_stubs_beyond_pin(&self) -> Vec<usize> {
        (0..self.objects.len())
            .filter_map(|stub| Some((stub, self.moved_table_of_dependency(stub)?)))
            .filter(|&(stub, live)| {
                !self.is_pinned_pair(stub, live)
                    || (0..self.apps.len()).any(|from| {
                        self.binds_moved_stub(from, stub)
                            && (self.names_table(from, stub, false) || self.names_table(from, stub, true))
                    })
            })
            .flat_map(|(stub, live)| [stub, live])
            .collect()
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
