//! The corpus main apps (`corpus_app` of `oracle/oracle.toml`): the apps whose cases the main oracle and list hold.
//! Each is compiled as its own app with its own dependencies, as the other corpus test apps are, and all of them run in
//! one run. A case key holds no app, so a test codeunit name or id may be in one of them only.
//!
//! The main apps: publish order, dependencies and index over all of them. Entry point: `MainApps`.

use std::path::{Path, PathBuf};

use crate::config::OracleFile;
use crate::corpus::{self, CorpusIndex};
use crate::deps::{self, Dependencies, Provision};
use crate::job_order;
use crate::target;
use al_version::AppVersions;

/// The folders of the main apps, in the order `corpus_app` lists them (never empty), and the root and oracle table they
/// come from; a single app standing in for them has no table.
pub struct MainApps {
    apps: Vec<PathBuf>,
    listed_by: Option<(PathBuf, OracleFile)>,
}

impl MainApps {
    pub fn of(root: &Path, cfg: &OracleFile) -> MainApps {
        MainApps {
            apps: cfg.main_apps().iter().map(|a| root.join(a)).collect(),
            listed_by: Some((root.to_path_buf(), cfg.clone())),
        }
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
        MainApps {
            apps: vec![dir],
            listed_by: None,
        }
    }

    pub fn dirs(&self) -> &[PathBuf] {
        &self.apps
    }

    /// The `runtime`, `platform` and `application` of the main apps, which one run compiles all of them for: an error
    /// when two of them differ.
    pub fn app_versions(&self) -> Result<AppVersions, String> {
        let first = target::read_app_versions(&self.apps[0])?;
        for dir in &self.apps[1..] {
            if target::read_app_versions(dir)? != first {
                return Err(format!(
                    "the main corpus apps {} and {} differ in app.json: `runtime`, `platform` and `application` must \
                     be the same",
                    self.apps[0].display(),
                    dir.display()
                ));
            }
        }
        Ok(first)
    }

    /// The corpus apps a run publishes before the main apps (`job_order::publish_dirs`, the one owner of that list); for
    /// an app without an oracle table, [`folder_dirs`](Self::folder_dirs).
    pub fn publish_dirs(&self) -> Result<Vec<PathBuf>, String> {
        let Some((root, cfg)) = &self.listed_by else {
            return self.folder_dirs(&[]);
        };
        let tested: Vec<&str> = cfg.main_apps().iter().map(String::as_str).collect();
        job_order::publish_dirs(root, cfg, &[], &tested)
    }

    /// The corpus apps the app folders say come before the main apps: those of each main app in turn
    /// (`deps::corpus_publish_dirs`), each once, without the folders in `skip` and without the main apps themselves. Not
    /// what a run publishes: it also holds apps that no CI job of a main app lists. `job_order` falls back to it for an
    /// app without a job, and the coverage maps read it, since they cover every corpus app next to the main apps.
    pub fn folder_dirs(&self, skip: &[PathBuf]) -> Result<Vec<PathBuf>, String> {
        let skip: Vec<PathBuf> = skip.iter().chain(&self.apps).cloned().collect();
        let mut dirs: Vec<PathBuf> = Vec::new();
        for main in &self.apps {
            for dir in deps::corpus_publish_dirs_without(main, &skip)? {
                if !dirs.contains(&dir) && !self.apps.contains(&dir) {
                    dirs.push(dir);
                }
            }
        }
        Ok(dirs)
    }

    /// The folders a compile of the main apps reads: [`publish_dirs`](Self::publish_dirs), then the main apps.
    pub fn compile_dirs(&self) -> Result<Vec<PathBuf>, String> {
        let mut dirs = self.publish_dirs()?;
        dirs.extend_from_slice(&self.apps);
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
        for dir in &self.apps[1..] {
            let json = deps::app_json(dir)?;
            extra.push((json.id, json.name));
            source_dirs.push(dir.clone());
        }
        deps::load_corpus(&self.apps[0], &source_dirs, extra_dirs, provision, &extra)
    }

    /// The test codeunits of all main apps (`corpus::discover`), each with the position of its app in [`dirs`](Self::dirs).
    pub fn discover(&self) -> Result<CorpusIndex, String> {
        let mut all = CorpusIndex::default();
        for (app, dir) in self.apps.iter().enumerate() {
            let one = corpus::discover(dir).map_err(|e| format!("{}: {e}", dir.display()))?;
            for (id, mut cu) in one.codeunits {
                let twice = |what: String, other: usize| {
                    format!(
                        "{what} is in two main corpus apps, {} and {}; a case key holds no app, so test codeunit \
                         names and ids must be unique across them",
                        self.apps[other].display(),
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
