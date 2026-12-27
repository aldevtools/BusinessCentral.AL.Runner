//! The name rule of installed apps (ADR-076 section 4): which app of the run's build a name without an id means.
//!
//! An app installed on the modeled server although nothing depends on it is named by the user. The name counts without
//! case, the manifest decides and not the file name, and a name that two apps have stops the run. The rule reads every
//! package that could be the app (country artifact, platform artifact, `Extensions/`) before the run takes one, so the
//! answer does not depend on what the cache already holds. From then on the app has its id and is resolved and fetched
//! like a dependency.
//!
//! Entry point: `BuildPackages::identify`. The resolution is `select::resolve`, the fetching `artifact::load_with_artifacts`.

use crate::artifact::{CountryZip, LocalPlatform, find_entries, rank_by_name, rank_extensions, read_manifest};
use crate::build::BuildId;
use crate::cache::BuildDir;
use crate::load::{Found, OutsideApp, Request, ScanCache};
use crate::remote::{RangeSource, RemoteZip};
use crate::select::{APPLICATION_APP_ID, DepDecl, SelectError};
use crate::zip::Entry;
use std::path::PathBuf;

/// The folder of a build's cache for packages read only to learn which app they hold. The dependency pool does not
/// search it.
const READ_FOR_NAMES: &str = "read-for-names";

/// An app that has the wanted name: its id, its name and where it was found.
pub(crate) struct Named {
    pub(crate) id: String,
    pub(crate) name: String,
    pub(crate) origin: String,
}

/// The error of a run that cannot have an installed app, for the reasons in `why`.
pub(crate) fn not_loaded(why: &[String]) -> String {
    format!("an installed app cannot be loaded: {}", why.join("\n"))
}

/// Whether an installed app still has only a name.
pub(crate) fn has_unidentified(installed: &[DepDecl]) -> bool {
    installed.iter().any(|d| d.id.is_empty())
}

/// The apps with the name of the installed app `dep` outside the build: the apps under test and the packages with source
/// of the search folders, `held` back ones included.
pub(crate) fn named_elsewhere(
    dep: &DepDecl,
    req: &Request<'_>,
    scans: &mut ScanCache,
    held: &[(PathBuf, Found)],
) -> Vec<Named> {
    for dir in req.search_dirs {
        scans
            .entry(dir.clone())
            .or_insert_with(|| crate::load::scan_path(dir, req.source_build));
    }
    let under_test = req
        .workspace_apps
        .iter()
        .map(|w| (&w.json.id, &w.json.name, w.origin.clone()));
    let searched = req.search_dirs.iter().filter_map(|d| scans.get(d)).flat_map(|s| &s.0);
    let packages = searched
        .chain(held.iter().map(|h| &h.1))
        .filter(|f| f.has_source)
        .map(|f| (&f.manifest.id, &f.manifest.name, f.path.display().to_string()));
    under_test
        .chain(packages)
        .filter(|(id, name, _)| dep.names_app(id, name))
        .map(|(id, name, origin)| Named {
            id: id.clone(),
            name: name.clone(),
            origin,
        })
        .collect()
}

/// Writes into each app outside the closure where its package is from: the artifact of the run's build (one of its
/// `folders` or single `files`) or not, and the places `also_at` lists for its id.
pub(crate) fn mark_origins(
    outside: &mut [OutsideApp],
    folders: &[PathBuf],
    files: &[PathBuf],
    also_at: &[(String, Vec<String>)],
) {
    for o in outside {
        o.from_artifact = folders.iter().any(|f| o.path.starts_with(f)) || files.contains(&o.path);
        if let Some((_, places)) = also_at.iter().find(|(id, _)| id.eq_ignore_ascii_case(&o.id)) {
            o.also_at = places.clone();
        }
    }
}

/// The packages of the build a run chose.
pub(crate) enum BuildPackages<'a, S> {
    /// Read from artifacts on this machine.
    Local(&'a LocalPlatform),
    /// The feed: the platform artifact and, for a country other than `w1`, the country's, each with its cache folder.
    Feed {
        platform: (&'a (String, RemoteZip<S>), &'a BuildDir),
        country: Option<(&'a CountryZip<S>, BuildDir)>,
        download: bool,
    },
}

impl<S: RangeSource> BuildPackages<'_, S> {
    /// `dep`, an installed app named without an id, with the id and the name of the one app it means. `elsewhere` are
    /// the apps of that name outside the build: in the search folders and among the apps under test. When the name is
    /// there and in the build, the second value lists every place outside the build and one of the build (the front end
    /// does not choose between them, ADR-076 section 7); otherwise it is empty.
    pub(crate) fn identify(
        &self,
        dep: &DepDecl,
        elsewhere: Vec<Named>,
        build: &BuildId,
        log: &mut Vec<String>,
    ) -> Result<(DepDecl, Vec<String>), String> {
        let outside_the_build = elsewhere.len();
        let mut found = elsewhere;
        let mut without_source: Vec<String> = Vec::new();
        for (entry, bytes) in self.packages_for(dep)? {
            let Some((manifest, has_source)) = read_manifest(&bytes, &entry, build, log) else {
                continue;
            };
            if !dep.names_app(&manifest.id, &manifest.name) {
                log.push(format!(
                    "artifact: `{entry}` holds {} ({}), not {}; not used",
                    manifest.name, manifest.id, dep.name
                ));
            } else if has_source || manifest.id.eq_ignore_ascii_case(APPLICATION_APP_ID) {
                found.push(Named {
                    id: manifest.id,
                    name: manifest.name,
                    origin: format!("{entry} of BC build {build}"),
                });
            } else {
                without_source.push(entry);
            }
        }
        // Every package outside the build, and the first of the build's: it can have the app as source and as package.
        let places = if outside_the_build > 0 && found.len() > outside_the_build {
            found
                .iter()
                .take(outside_the_build + 1)
                .map(|a| a.origin.clone())
                .collect()
        } else {
            Vec::new()
        };
        let mut apps: Vec<Named> = Vec::new();
        for app in found {
            if !apps.iter().any(|a| a.id.eq_ignore_ascii_case(&app.id)) {
                apps.push(app);
            }
        }
        if apps.len() > 1 {
            let e = SelectError::TwoIds {
                name: dep.name.clone(),
                found: apps.iter().map(|a| format!("{} from {}", a.id, a.origin)).collect(),
            };
            return Err(e.to_string());
        }
        match apps.pop() {
            Some(app) => Ok((
                DepDecl {
                    id: app.id,
                    name: app.name,
                    ..dep.clone()
                },
                places,
            )),
            None => Err(SelectError::Missing {
                dep: dep.clone(),
                searched: Box::new([format!("BC build {build}")]),
                symbol_only: Box::new(without_source),
            }
            .to_string()),
        }
    }

    /// Every package of the build whose file name says it could be `dep`: its name in the artifact and its bytes.
    fn packages_for(&self, dep: &DepDecl) -> Result<Vec<(String, Vec<u8>)>, String> {
        match self {
            BuildPackages::Local(l) => rank_by_name(&l.files, |f| f.0.as_str(), dep)
                .into_iter()
                .chain(rank_extensions(&l.extensions, |f| f.0.as_str(), dep))
                .map(|(name, path)| {
                    let bytes = std::fs::read(path).map_err(|e| format!("{}: {e}", path.display()))?;
                    Ok((name.clone(), bytes))
                })
                .collect(),
            BuildPackages::Feed {
                platform: ((url, zip), dir),
                country,
                download,
            } => {
                let mut out = Vec::new();
                let mut read = |zip: &RemoteZip<S>, url: &str, dir: &BuildDir, entries: Vec<&Entry>| {
                    for e in entries {
                        out.push((e.name.clone(), read_for_name(zip, url, dir, e, *download)?));
                    }
                    Ok::<(), String>(())
                };
                if let Some((cz, dir)) = country {
                    read(&cz.zip, &cz.url, dir, find_entries(&cz.entries, dep))?;
                    let extensions = rank_extensions(&cz.extensions, |e| e.name.as_str(), dep);
                    read(&cz.zip, &cz.url, dir, extensions)?;
                }
                read(zip, url, dir, find_entries(&zip.entries, dep))?;
                Ok(out)
            }
        }
    }
}

/// One entry of the feed, kept in the cache outside the folder the dependency pool searches: a later run gives the same
/// answer without a download.
fn read_for_name<S: RangeSource>(
    zip: &RemoteZip<S>,
    url: &str,
    dir: &BuildDir,
    entry: &Entry,
    download: bool,
) -> Result<Vec<u8>, String> {
    let stored = || std::fs::read(dir.cached(&entry.name)?).ok();
    if let Some(bytes) = cached_for_name(dir, entry).or_else(stored) {
        return Ok(bytes);
    }
    if !download {
        return Err(format!(
            "`{}` of {url} could be the app and is not cached; downloading is off (--no-download)",
            entry.name
        ));
    }
    let bytes = zip
        .read(entry)
        .map_err(|e| format!("{url}: entry `{}`: {e}", entry.name))?;
    dir.put_entry_in(&folder_of(entry), &entry.name, url, &bytes)?;
    Ok(bytes)
}

/// The bytes of `entry` when a run read them for its name: fetching the app does not download them again.
pub(crate) fn cached_for_name(dir: &BuildDir, entry: &Entry) -> Option<Vec<u8>> {
    std::fs::read(dir.cached_in(&folder_of(entry), &entry.name)?).ok()
}

/// Two entries of different folders can have one file name, and that is the case the rule is for: a folder per entry.
fn folder_of(entry: &Entry) -> String {
    format!("{READ_FOR_NAMES}/{:08x}", crc32fast::hash(entry.name.as_bytes()))
}
