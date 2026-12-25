//! The corpus main apps (`corpus_app` of `oracle/oracle.toml`): the apps whose cases the main oracle and list hold.
//! Each is compiled as its own app with its own dependencies, as the other corpus test apps are, and all of them run in
//! one run. A case key holds no app, so a codeunit name or id may be in one of them only.
//!
//! The main apps: publish order, dependencies and index over all of them. Entry point: `MainApps`.

use std::path::{Path, PathBuf};

use crate::config::OracleFile;
use crate::corpus::{self, CorpusIndex};
use crate::deps::{self, Dependencies, Provision};

/// The folders of the main apps, in the order `corpus_app` lists them; never empty.
pub struct MainApps(Vec<PathBuf>);

impl MainApps {
    pub fn of(root: &Path, cfg: &OracleFile) -> MainApps {
        MainApps(cfg.main_apps().iter().map(|a| root.join(a)).collect())
    }

    /// One app standing where the main apps stand (a pass that publishes a suite's app alone).
    pub fn only(dir: PathBuf) -> MainApps {
        MainApps(vec![dir])
    }

    pub fn dirs(&self) -> &[PathBuf] {
        &self.0
    }

    /// The app that stands for the main apps where one value serves the whole run (the app versions).
    pub fn first(&self) -> &Path {
        &self.0[0]
    }

    /// The corpus apps published before the main apps: those of each main app in turn (`deps::corpus_publish_dirs`),
    /// each once, without the folders in `skip` and without the main apps themselves.
    pub fn publish_dirs(&self, skip: &[PathBuf]) -> Result<Vec<PathBuf>, String> {
        let skip: Vec<PathBuf> = skip.iter().chain(&self.0).cloned().collect();
        let mut dirs: Vec<PathBuf> = Vec::new();
        for main in &self.0 {
            for dir in deps::corpus_publish_dirs_without(main, &skip)? {
                if !dirs.contains(&dir) && !self.0.contains(&dir) {
                    dirs.push(dir);
                }
            }
        }
        Ok(dirs)
    }

    /// `deps::load_corpus` of the main apps: the first one is the project, each further one is one of its source apps
    /// and a root of the dependency walk, so what it declares is loaded too. Loading an app makes it visible to no other.
    pub fn load_dependencies(
        &self,
        source_dirs: &[PathBuf],
        extra_dirs: &[PathBuf],
        provision: Option<&Provision>,
        extra: &[(String, String)],
    ) -> Result<Dependencies, String> {
        let mut source_dirs = source_dirs.to_vec();
        let mut extra = extra.to_vec();
        for dir in &self.0[1..] {
            let json = deps::app_json(dir)?;
            extra.push((json.id, json.name));
            source_dirs.push(dir.clone());
        }
        deps::load_corpus(self.first(), &source_dirs, extra_dirs, provision, &extra)
    }

    /// The test codeunits of all main apps (`corpus::discover`), each with the position of its app in [`dirs`](Self::dirs).
    pub fn discover(&self) -> Result<CorpusIndex, String> {
        let mut all = CorpusIndex::default();
        for (app, dir) in self.0.iter().enumerate() {
            let one = corpus::discover(dir).map_err(|e| format!("{}: {e}", dir.display()))?;
            for (id, mut cu) in one.codeunits {
                let twice = |what: String, other: usize| {
                    format!(
                        "{what} is in two main corpus apps, {} and {}; a case key holds no app, so codeunit names and \
                         ids must be unique across them",
                        self.0[other].display(),
                        dir.display()
                    )
                };
                if let Some(had) = all
                    .codeunits
                    .values()
                    .find(|c| c.app != app && c.name.eq_ignore_ascii_case(&cu.name))
                {
                    return Err(twice(format!("codeunit \"{}\"", cu.name), had.app));
                }
                if let Some(had) = all.codeunits.get(&id) {
                    return Err(twice(format!("codeunit id {id}"), had.app));
                }
                cu.app = app;
                all.codeunits.insert(id, cu);
            }
            all.files.extend(one.files);
        }
        Ok(all)
    }
}
