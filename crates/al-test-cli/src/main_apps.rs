//! The corpus main apps (`corpus_app` of `oracle/oracle.toml`): the apps whose cases the main oracle and list hold.
//! Each is compiled as its own app with its own dependencies, as the other corpus test apps are, and all of them run in
//! one run. A case key holds no app, so a test codeunit name or id may be in one of them only.
//!
//! The main apps: publish order, dependencies and index over all of them. Entry point: `MainApps`.

use std::path::{Path, PathBuf};

use crate::config::OracleFile;
use crate::corpus::{self, CorpusIndex};
use crate::deps::{self, Dependencies, Provision};
use crate::target;
use al_version::AppVersions;

/// The folders of the main apps, in the order `corpus_app` lists them; never empty.
pub struct MainApps(Vec<PathBuf>);

impl MainApps {
    pub fn of(root: &Path, cfg: &OracleFile) -> MainApps {
        MainApps(cfg.main_apps().iter().map(|a| root.join(a)).collect())
    }

    /// The main apps of `root`'s own `oracle/oracle.toml`, for the checks that read the pinned corpus.
    pub fn pinned(root: &Path) -> Result<MainApps, String> {
        let path = root.join("oracle/oracle.toml");
        let text = al_deps::load::read_text(&path)?;
        let cfg = OracleFile::parse(&text).map_err(|e| format!("{}: {e}", path.display()))?;
        Ok(MainApps::of(root, &cfg))
    }

    /// One app standing where the main apps stand (a pass that publishes a suite's app alone).
    pub fn only(dir: PathBuf) -> MainApps {
        MainApps(vec![dir])
    }

    pub fn dirs(&self) -> &[PathBuf] {
        &self.0
    }

    /// The `runtime`, `platform` and `application` of the main apps, which one run compiles all of them for: an error
    /// when two of them differ.
    pub fn app_versions(&self) -> Result<AppVersions, String> {
        let first = target::read_app_versions(&self.0[0])?;
        for dir in &self.0[1..] {
            if target::read_app_versions(dir)? != first {
                return Err(format!(
                    "the main corpus apps {} and {} differ in app.json: `runtime`, `platform` and `application` must \
                     be the same",
                    self.0[0].display(),
                    dir.display()
                ));
            }
        }
        Ok(first)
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

    /// The folders a compile of the main apps reads: [`publish_dirs`](Self::publish_dirs), then the main apps.
    pub fn compile_dirs(&self) -> Result<Vec<PathBuf>, String> {
        let mut dirs = self.publish_dirs(&[])?;
        dirs.extend_from_slice(&self.0);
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
        deps::load_corpus(&self.0[0], &source_dirs, extra_dirs, provision, &extra)
    }

    /// The test codeunits of all main apps (`corpus::discover`), each with the position of its app in [`dirs`](Self::dirs).
    pub fn discover(&self) -> Result<CorpusIndex, String> {
        let mut all = CorpusIndex::default();
        for (app, dir) in self.0.iter().enumerate() {
            let one = corpus::discover(dir).map_err(|e| format!("{}: {e}", dir.display()))?;
            for (id, mut cu) in one.codeunits {
                let twice = |what: String, other: usize| {
                    format!(
                        "{what} is in two main corpus apps, {} and {}; a case key holds no app, so test codeunit \
                         names and ids must be unique across them",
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
