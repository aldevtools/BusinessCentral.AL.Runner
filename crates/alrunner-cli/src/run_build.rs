//! The one decision of which BC build a run is (al-runner issue 10235), for what it takes of a build besides Microsoft's
//! apps: the service-tier assemblies and their .NET runtime (`service_tier`), the report renderer and the emit version.
//! In this order: the build Microsoft's apps came from (the cache or the feed), the build `--bc-version` names with four
//! numbers, else, with a shorter `--bc-version` or Microsoft packages on disk, the build a feed run would choose
//! (`al_testrun::deps::Provision::build_before_load`). Entry points: `named`, `of_run`.
use al_deps::artifact::ArtifactUse;
use al_deps::build::{BuildId, BuildQuery};
use al_testrun::deps::{Dependencies, Provision};

/// The build `--bc-version` names by itself. A shorter version (`29`, `29.1`) names no build.
pub fn named(bc_version: Option<&str>) -> Option<BuildId> {
    bc_version.and_then(|v| BuildId::parse(v).ok())
}

/// The build of the run over its loaded `dependencies`, printing the line [`choose`] gives.
pub fn of_run(dependencies: &Dependencies, bc_version: Option<&str>, provision: &Provision) -> Option<BuildId> {
    let system = system_version(dependencies);
    let (build, note) = choose(dependencies.build.as_ref(), bc_version, system, provision);
    if let Some(note) = note {
        eprintln!("{note}");
    }
    build
}

/// The version of the platform package `System.app` among the loaded dependencies.
fn system_version(dependencies: &Dependencies) -> Option<&str> {
    let id = al_deps::select::SYSTEM_APP_ID;
    let at = dependencies.apps.iter().position(|a| a.id.eq_ignore_ascii_case(id))?;
    dependencies.manifests.get(at).map(|m| m.version.as_str())
}

/// The build of the run, and a line to print when it is not the one the local packages are of. `None`: nothing names a
/// version, or no build stands for a shorter one (offline, none cached or extracted).
///
/// The version of the local packages: the build of the tests or of the Microsoft packages (`Provision::query`'s
/// preferred build), else the major and minor of `System.app`'s version `system`, which is no build number.
fn choose(
    feed: Option<&ArtifactUse>,
    bc_version: Option<&str>,
    system: Option<&str>,
    provision: &Provision,
) -> (Option<BuildId>, Option<String>) {
    if let Some(u) = feed {
        return (Some(u.build.clone()), None);
    }
    if let Some(b) = named(bc_version) {
        return (Some(b), None);
    }
    let preferred = provision.query.preferred.clone();
    if bc_version.is_none() && preferred.is_none() && system.is_none() {
        return (None, None);
    }
    let mut query: BuildQuery = provision.query.clone();
    if let (None, None, Some(system)) = (bc_version, &preferred, system) {
        query.prefix = system.split('.').take(2).collect::<Vec<_>>().join(".");
    }
    let build = Provision {
        cache_dir: provision.cache_dir.clone(),
        download: provision.download,
        query,
        local_artifacts: provision.local_artifacts.clone(),
        country: provision.country.clone(),
    }
    .build_before_load();
    let note = preferred.zip(build.as_ref()).and_then(|(wanted, build)| {
        (wanted != *build).then(|| {
            format!("note: BC build {wanted} of the local packages is not available; the run's BC build is {build}")
        })
    });
    (build, note)
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::path::Path;

    /// Offline, over the extracted builds `extracted` of a BcContainerHelper cache at `root`.
    fn provision(root: &Path, bc_version: Option<&str>, extracted: &[&str]) -> Provision {
        let sandbox = root.join("sandbox");
        for b in extracted {
            std::fs::create_dir_all(sandbox.join(b).join("platform/Applications")).unwrap();
        }
        Provision {
            cache_dir: Some(root.join("cache")),
            download: false,
            query: BuildQuery::new(bc_version, 29, None),
            local_artifacts: Some(sandbox),
            country: "w1".to_string(),
        }
    }

    const SYSTEM: Option<&str> = Some("29.0.55782.0");

    fn build_of(bc_version: Option<&str>, system: Option<&str>, extracted: &[&str]) -> Option<String> {
        let t = tempfile::tempdir().unwrap();
        let p = provision(t.path(), bc_version, extracted);
        choose(None, bc_version, system, &p).0.map(|b| b.to_string())
    }

    #[test]
    fn a_four_part_bc_version_is_the_build_whether_or_not_it_is_extracted() {
        let got = build_of(Some("29.0.1.1"), SYSTEM, &["29.0.1.1", "29.1.2.2"]);
        assert_eq!(got.as_deref(), Some("29.0.1.1"));
        let got = build_of(Some("29.0.1.1"), SYSTEM, &["29.1.2.2"]);
        assert_eq!(got.as_deref(), Some("29.0.1.1"));
    }

    #[test]
    fn a_short_bc_version_takes_the_newest_build_of_it_as_a_feed_run_does() {
        let extracted = ["29.0.1.1", "29.1.2.2", "29.1.3.3", "29.2.4.4"];
        let got = build_of(Some("29.1"), SYSTEM, &extracted);
        assert_eq!(got.as_deref(), Some("29.1.3.3"));
        let got = build_of(Some("29"), SYSTEM, &extracted);
        assert_eq!(got.as_deref(), Some("29.2.4.4"));
        assert_eq!(build_of(Some("29.5"), SYSTEM, &extracted), None);
    }

    #[test]
    fn without_bc_version_the_platform_package_names_the_minor() {
        let extracted = ["29.0.1.1", "29.1.2.2"];
        let got = build_of(None, SYSTEM, &extracted);
        assert_eq!(got.as_deref(), Some("29.0.1.1"));
        assert_eq!(build_of(None, None, &extracted), None, "no Microsoft package: no build");
    }

    #[test]
    fn another_build_than_the_one_of_the_local_packages_is_said() {
        let t = tempfile::tempdir().unwrap();
        let mut p = provision(t.path(), None, &["29.1.2.2"]);
        p.query = p.query.with_preferred(named(Some("29.0.7.7")));
        let (build, note) = choose(None, None, None, &p);
        assert_eq!(build.map(|b| b.to_string()).as_deref(), Some("29.1.2.2"));
        assert!(note.unwrap().contains("29.0.7.7"));
    }
}
