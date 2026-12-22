//! Which apps' compile used the dependencies a corpus app's floors imply (al-runner issue 10028, assumption
//! `application-floor-implies-dependencies`).
//!
//! The caller adds the implied dependencies to an app's `dependencies` and names them here
//! ([`Workspace::set_implied_dependencies`]). They change the compile through the apps each app sees (`visible_from`)
//! and through the dependency lists themselves. Every visibility test of the workspace goes through [`Workspace::sees`]
//! or compares its whole-set answer with the one the declared dependencies give ([`Workspace::record_if_differs`], which
//! hands over the declared visible apps and the declared lists); every other reader of a dependency list asks
//! [`Workspace::declares_dependency`]. Each records a use for the app whose answer rests on an implied dependency. An
//! app with no recorded use compiled as its declared dependencies give, so no test can observe the assumption through
//! its objects; al-testrun marks a test only when it reaches an object of a recorded app or an object such an app
//! extends (al-vm `app_graph.rs`). Entry points: `set_implied_dependencies`, `apps_using_implied_dependencies`, `sees`,
//! `declares_dependency`.

use super::{Workspace, visible_from};
use std::collections::BTreeSet;
use std::sync::{Mutex, OnceLock};

/// The implied dependencies of the workspace's apps and the apps whose compile used one.
#[derive(Default)]
pub(super) struct ImpliedUse {
    /// Per app id, the dependency ids the caller added for its floors.
    implied: Vec<(String, Vec<String>)>,
    /// The workspace without the implied dependencies; reset when apps change.
    declared: OnceLock<Declared>,
    /// The apps (index into `Workspace::apps`) an answer of whose compile rested on an implied dependency.
    used: Mutex<BTreeSet<usize>>,
}

/// What the workspace's apps see and name with their declared dependencies only (`ImpliedUse::implied` removed).
pub(super) struct Declared {
    /// Per app, the apps it sees.
    pub(super) visible: Vec<BTreeSet<usize>>,
    /// Per app, its dependency ids.
    pub(super) dependencies: Vec<Vec<String>>,
}

impl ImpliedUse {
    /// The apps change (append, truncate): the declared sets are computed again on the next use.
    pub(super) fn reset(&mut self) {
        self.declared = OnceLock::new();
    }

    /// The implied dependencies the caller named (the canonical dump; whether the compile used one is the compile's).
    pub(super) fn dependencies(&self) -> &[(String, Vec<String>)] {
        &self.implied
    }
}

impl Workspace {
    /// Names, per app id, the dependency ids the caller added to the app's `dependencies` for its floors (al-testrun
    /// `Dependencies::add_implied_to_folders`). Only the visibility tests after this call record: the ones of a load are
    /// recorded when the list is named before it ([`Workspace::load_apps_implied`]). A stored compile's workspace
    /// resolves nothing at its load: its program carries the id already (al-testrun's workspace layer stores the program
    /// after `apply_manifests`). A use recorded before stays: a kept compile grown by a later pass (ADR-063) does not
    /// resolve its kept apps' references again.
    pub fn set_implied_dependencies(&mut self, implied: Vec<(String, Vec<String>)>) {
        let used = std::mem::take(&mut *self.implied.used.lock().unwrap_or_else(|e| e.into_inner()));
        self.implied = ImpliedUse {
            implied,
            used: Mutex::new(used),
            ..ImpliedUse::default()
        };
    }

    /// The apps (index into `apps`, ascending) an answer of whose compile so far rested on an implied dependency.
    pub fn apps_using_implied_dependencies(&self) -> Vec<u32> {
        let used = self.implied.used.lock().unwrap_or_else(|e| e.into_inner());
        used.iter().map(|&a| a as u32).collect()
    }

    fn record_use(&self, app: usize) {
        self.implied.used.lock().unwrap_or_else(|e| e.into_inner()).insert(app);
    }

    /// Whether `app` names `id` (an app id) in its `dependencies`; records a use for `app` when it does only through an
    /// implied dependency. The one reader of a dependency list outside the visibility tests.
    pub fn declares_dependency(&self, app: usize, id: &str) -> bool {
        let names = |list: &[String]| list.iter().any(|d| d.eq_ignore_ascii_case(id));
        let named = names(&self.apps[app].dependencies);
        if named && !self.implied.implied.is_empty() && !names(&self.declared().dependencies[app]) {
            self.record_use(app);
        }
        named
    }

    /// Whether `app` sees `other` (itself or one of its dependencies, directly or through others); records a use when
    /// it does only through an implied dependency.
    pub(crate) fn sees(&self, app: usize, other: usize) -> bool {
        let seen = self.visible[app].contains(&other);
        if seen && !self.implied.implied.is_empty() && !self.declared().visible[app].contains(&other) {
            self.record_use(app);
        }
        seen
    }

    /// Records a use for `app` when `answer`, a whole-set answer about app `app`'s visible apps, differs from what `of`
    /// gives for its declared visible apps and the declared dependency lists. Gives `answer` back.
    pub(super) fn record_if_differs<T: PartialEq>(
        &self,
        app: usize,
        answer: T,
        of: impl FnOnce(&BTreeSet<usize>, &[Vec<String>]) -> T,
    ) -> T {
        if !self.implied.implied.is_empty() {
            let declared = self.declared();
            if of(&declared.visible[app], &declared.dependencies) != answer {
                self.record_use(app);
            }
        }
        answer
    }

    fn declared(&self) -> &Declared {
        self.implied.declared.get_or_init(|| {
            let declared: Vec<super::AppSource> = self
                .apps
                .iter()
                .map(|a| {
                    let added = self
                        .implied
                        .implied
                        .iter()
                        .find(|(id, _)| id.eq_ignore_ascii_case(&a.id))
                        .map(|(_, deps)| deps.as_slice())
                        .unwrap_or_default();
                    super::AppSource {
                        id: a.id.clone(),
                        name: a.name.clone(),
                        dependencies: a
                            .dependencies
                            .iter()
                            .filter(|d| !added.iter().any(|x| x.eq_ignore_ascii_case(d)))
                            .cloned()
                            .collect(),
                        files: Vec::new(),
                    }
                })
                .collect();
            let all: Vec<&super::AppSource> = declared.iter().collect();
            let visible = (0..all.len()).map(|i| visible_from(&all, i)).collect();
            Declared {
                visible,
                dependencies: declared.into_iter().map(|a| a.dependencies).collect(),
            }
        })
    }
}
