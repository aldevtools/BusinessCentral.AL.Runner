//! Whether the dependencies a corpus app's floors imply reached the compile (al-runner issue 10028, assumption
//! `application-floor-implies-dependencies`).
//!
//! The caller adds the implied dependencies to an app's `dependencies` and names them here
//! ([`Workspace::set_implied_dependencies`]). They change the compile only through the apps each app sees
//! (`visible_from`). Every visibility test of the workspace goes through [`Workspace::sees`] or compares its whole-set
//! answer with the one the declared dependencies give ([`Workspace::record_if_differs`]); either records a use when the
//! answer rests on an app seen only through an implied dependency. A compile that records none is the compile the
//! declared dependencies give, so no test can observe the assumption. Entry points: `set_implied_dependencies`,
//! `implied_dependencies_used`, `sees`.

use super::{Workspace, visible_from};
use std::collections::BTreeSet;
use std::sync::OnceLock;
use std::sync::atomic::{AtomicBool, Ordering};

/// The implied dependencies of the workspace's apps and whether the compile used one.
#[derive(Default)]
pub(super) struct ImpliedUse {
    /// Per app id, the dependency ids the caller added for its floors.
    implied: Vec<(String, Vec<String>)>,
    /// Per app, the apps it sees through its declared dependencies only (`implied` removed); reset when apps change.
    declared: OnceLock<Vec<BTreeSet<usize>>>,
    used: AtomicBool,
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
        let used = self.implied_dependencies_used();
        self.implied = ImpliedUse {
            implied,
            used: AtomicBool::new(used),
            ..ImpliedUse::default()
        };
    }

    /// Whether a visibility test of the compile so far rested on an app seen only through an implied dependency.
    pub fn implied_dependencies_used(&self) -> bool {
        self.implied.used.load(Ordering::Relaxed)
    }

    /// Whether `app` sees `other` (itself or one of its dependencies, directly or through others); records a use when
    /// it does only through an implied dependency.
    pub(crate) fn sees(&self, app: usize, other: usize) -> bool {
        let seen = self.visible[app].contains(&other);
        if seen && !self.implied.implied.is_empty() && !self.declared_visible()[app].contains(&other) {
            self.implied.used.store(true, Ordering::Relaxed);
        }
        seen
    }

    /// Records a use when `answer`, a whole-set answer about app `app`'s visible apps, differs from what `of` gives
    /// for its declared visible apps. Gives `answer` back.
    pub(super) fn record_if_differs<T: PartialEq>(
        &self,
        app: usize,
        answer: T,
        of: impl FnOnce(&BTreeSet<usize>) -> T,
    ) -> T {
        if !self.implied.implied.is_empty() && of(&self.declared_visible()[app]) != answer {
            self.implied.used.store(true, Ordering::Relaxed);
        }
        answer
    }

    fn declared_visible(&self) -> &[BTreeSet<usize>] {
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
            (0..all.len()).map(|i| visible_from(&all, i)).collect()
        })
    }
}
