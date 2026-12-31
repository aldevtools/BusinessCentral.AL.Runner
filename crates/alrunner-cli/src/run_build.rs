//! The one decision of which BC build a run is (al-runner issue 10235), for the service-tier assemblies and their .NET
//! runtime (`service_tier`) and the report renderer. In this order: the build Microsoft's apps came from (the cache or
//! the feed), the build `--bc-version` names with four numbers, else, with a shorter `--bc-version` or Microsoft
//! packages on disk, a build of that version whose service tier can serve the run, else the newest extracted build of
//! the major. The emit version (`run::run_emit_version`) takes only the first two steps. Entry points: `named`, `of_run`.
use al_deps::artifact::{ArtifactUse, HttpCdn};
use al_deps::build::{BuildId, BuildQuery};
use al_deps::cache::Store;
use al_deps::service_runtime::major_in_dir;
use al_deps::service_tier::service_dir;
use al_testrun::deps::{Dependencies, Provision};
use al_testrun::dotnet::{default_probe_dir, own_build_probe_dir};
use std::path::Path;

/// The build `--bc-version` names by itself. A shorter version (`29`, `29.1`) names no build.
pub fn named(bc_version: Option<&str>) -> Option<BuildId> {
    bc_version.and_then(|v| BuildId::parse(v).ok())
}

/// The build of the run of BC `major` over its loaded `dependencies`, printing the line [`choose`] gives.
pub fn of_run(
    dependencies: &Dependencies,
    bc_version: Option<&str>,
    major: u32,
    provision: &Provision,
) -> Option<BuildId> {
    let platform_package = loads_platform_package(dependencies);
    let published = |query: &BuildQuery| {
        let feed = al_deps::artifact::newest_published(&HttpCdn::from_env(), query);
        feed.ok().map(|selection| selection.build)
    };
    let feed = dependencies.build.as_ref();
    let (build, note) = choose(feed, bc_version, platform_package, major, provision, &published);
    if let Some(note) = note {
        eprintln!("{note}");
    }
    build
}

/// Whether the platform package `System.app` is among the loaded dependencies.
fn loads_platform_package(dependencies: &Dependencies) -> bool {
    let id = al_deps::select::SYSTEM_APP_ID;
    dependencies.apps.iter().any(|a| a.id.eq_ignore_ascii_case(id))
}

/// The build of the run of BC `major`, and a line to print when it is not of the version that was asked for. `None`:
/// nothing names a version, or no build has a usable service tier and none is extracted.
///
/// The version asked for without four numbers is `provision.query`'s: `--bc-version`, else `major` with the
/// `application` floor of app.json. `System.app` (`platform_package`: it is loaded) names no version: its minor is 0 in
/// every build of a major. Only a build with a [`usable`](usable_tier) service tier is taken: the build of the tests or
/// of the Microsoft packages (the query's preferred build), else the newest of the one a feed run would choose, the
/// cached and the extracted ones, else the newest published one. Else the newest extracted build of `major`, the folder
/// `al_testrun::dotnet::default_probe_dir` gives a run without a build. `published` is the newest build of the feed that
/// a query admits.
fn choose(
    feed: Option<&ArtifactUse>,
    bc_version: Option<&str>,
    platform_package: bool,
    major: u32,
    provision: &Provision,
    published: &dyn Fn(&BuildQuery) -> Option<BuildId>,
) -> (Option<BuildId>, Option<String>) {
    if let Some(u) = feed {
        return (Some(u.build.clone()), None);
    }
    if let Some(b) = named(bc_version) {
        return (Some(b), None);
    }
    let preferred = provision.query.preferred.clone();
    if bc_version.is_none() && preferred.is_none() && !platform_package {
        return (None, None);
    }
    let query = &provision.query;
    let sandbox = provision.local_artifacts.as_deref();
    let extracted = sandbox.and_then(|s| default_probe_dir(s, None, major));
    let usable = |b: &BuildId| usable_tier(b, provision, extracted.as_deref(), published);
    let store = Store::new(&al_deps::cache::cache_root_from_env(provision.cache_dir.as_deref()));
    let mut others = store.list_builds(&provision.country);
    others.extend(sandbox.map(al_deps::cache::local_builds).unwrap_or_default());
    others.retain(|b| query.pick(std::slice::from_ref(b)).is_some());
    // A feed run takes a cached build first, however old: it must not beat a newer extracted one.
    others.extend(provision.build_before_load());
    others.sort();
    let found = preferred
        .iter()
        .chain(others.iter().rev())
        .find(|b| usable(b))
        .cloned()
        .or_else(|| published(query).filter(|_| provision.download).filter(|b| usable(b)));
    if let Some(build) = found {
        let note = preferred.filter(|wanted| *wanted != build).map(|wanted| {
            format!(
                "note: BC build {wanted} of the local packages has no usable DotNet service tier here; the run's BC \
                 build is {build}"
            )
        });
        return (Some(build), note);
    }
    let Some(name) = sandbox
        .zip(extracted.as_deref())
        .and_then(|(s, dir)| dir.strip_prefix(s).ok()?.iter().next()?.to_str())
    else {
        return (None, None);
    };
    let wanted = preferred.map_or_else(|| format!("BC {}", query.prefix), |b| format!("BC build {b}"));
    let note = format!(
        "warning: {wanted} has no usable DotNet service tier here; DotNet service-tier assemblies and the .NET version \
         come from the extracted build {name}"
    );
    (BuildId::parse(name).ok(), Some(note))
}

/// Whether the service tier of build `b` can serve this run. An extracted build does when its folder names a .NET
/// version (that folder is then the run's, fetched or not). Another one does when the feed still has it and downloading
/// is on, or when its runtime configuration is cached. A cached tier may miss assemblies, which the `extracted` folder
/// fills only on the same .NET version (`al_testrun::dotnet_runtime::probe_folders`), so it needs that one.
fn usable_tier(
    b: &BuildId,
    provision: &Provision,
    extracted: Option<&Path>,
    published: &dyn Fn(&BuildQuery) -> Option<BuildId>,
) -> bool {
    let dotnet = |dir: &Path| major_in_dir(dir).and_then(Result::ok);
    let sandbox = provision.local_artifacts.as_deref();
    if let Some(own) = sandbox.and_then(|s| own_build_probe_dir(s, b.as_str())) {
        return dotnet(&own).is_some();
    }
    let cache_root = al_deps::cache::cache_root_from_env(provision.cache_dir.as_deref());
    let cached = dotnet(&service_dir(&cache_root, b));
    let filled = |cached| extracted.and_then(dotnet).is_none_or(|other| other == cached);
    let exact = || BuildQuery::new(Some(b.as_str()), b.major() as u16, None);
    cached.is_some_and(filled) || (provision.download && published(&exact()).is_some())
}

#[cfg(test)]
mod tests {
    use super::*;
    use al_deps::cache::Store;
    use al_deps::service_runtime::SERVER_RUNTIME_CONFIG;
    use std::path::Path;

    fn id(build: &str) -> BuildId {
        BuildId::parse(build).unwrap()
    }

    fn write_config(dir: &Path, dotnet: u32) {
        std::fs::create_dir_all(dir).unwrap();
        let config = format!(
            r#"{{"runtimeOptions":{{"frameworks":[{{"name":"Microsoft.NETCore.App","version":"{dotnet}.0.0"}}]}}}}"#
        );
        std::fs::write(dir.join(SERVER_RUNTIME_CONFIG), config).unwrap();
    }

    /// An extracted build of the BcContainerHelper cache at `root`, its service tier on .NET `dotnet`.
    fn extract(root: &Path, build: &str, dotnet: u32) {
        let platform = root.join("sandbox").join(build).join("platform");
        std::fs::create_dir_all(platform.join("Applications")).unwrap();
        write_config(
            &platform.join("ServiceTier/PFiles64/Microsoft Dynamics NAV/290/Service"),
            dotnet,
        );
    }

    /// A build whose apps al-runner's own cache holds, with no file of its service tier.
    fn cache_apps(root: &Path, build: &str) {
        let dir = Store::new(&root.join("cache")).build(&id(build));
        dir.save_tail("u", 1, b"x").unwrap();
        dir.put_entry("Applications/X.app", "u", b"x").unwrap();
    }

    fn provision(root: &Path, bc_version: Option<&str>, major: u16) -> Provision {
        Provision {
            cache_dir: Some(root.join("cache")),
            download: false,
            query: BuildQuery::new(bc_version, major, None),
            local_artifacts: Some(root.join("sandbox")),
            country: "w1".to_string(),
        }
    }

    /// `System.app` is loaded.
    const SYSTEM: bool = true;

    /// The build and the line of a run without a feed build; the feed holds `published`.
    fn chosen(p: &Provision, system: bool, published: &[&str]) -> (Option<String>, Option<String>) {
        let bc_version = p.query.explicit.then_some(p.query.prefix.as_str());
        let major: u32 = p.query.prefix.split('.').next().unwrap().parse().unwrap();
        let feed = |q: &BuildQuery| {
            published
                .iter()
                .map(|b| id(b))
                .find(|b| q.pick(std::slice::from_ref(b)).is_some())
        };
        let (build, note) = choose(None, bc_version, system, major, p, &feed);
        (build.map(|b| b.to_string()), note)
    }

    fn build_of(bc_version: Option<&str>, system: bool, extracted: &[&str]) -> Option<String> {
        let t = tempfile::tempdir().unwrap();
        for b in extracted {
            extract(t.path(), b, 8);
        }
        chosen(&provision(t.path(), bc_version, 29), system, &[]).0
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
    }

    #[test]
    fn a_cached_build_without_a_service_tier_does_not_replace_an_extracted_build_offline() {
        let t = tempfile::tempdir().unwrap();
        cache_apps(t.path(), "29.0.1.1");
        extract(t.path(), "29.0.0.9", 8);
        let got = chosen(&provision(t.path(), None, 29), SYSTEM, &[]);
        assert_eq!(got, (Some("29.0.0.9".into()), None));
    }

    #[test]
    fn a_cached_build_does_not_stand_in_for_the_packages_build_over_an_extracted_one() {
        let t = tempfile::tempdir().unwrap();
        cache_apps(t.path(), "29.0.8.8");
        extract(t.path(), "29.1.2.2", 8);
        let mut p = provision(t.path(), None, 29);
        p.query = p.query.with_preferred(named(Some("29.0.7.7")));
        let (build, note) = chosen(&p, false, &[]);
        assert_eq!(build.as_deref(), Some("29.1.2.2"));
        let note = note.unwrap();
        assert!(note.contains("29.0.7.7") && note.contains("29.1.2.2"), "{note}");
    }

    #[test]
    fn a_cached_build_gone_from_the_feed_does_not_replace_an_extracted_build() {
        let t = tempfile::tempdir().unwrap();
        cache_apps(t.path(), "29.0.1.1");
        extract(t.path(), "29.0.0.9", 8);
        let mut p = provision(t.path(), None, 29);
        p.download = true;
        assert_eq!(chosen(&p, SYSTEM, &[]).0.as_deref(), Some("29.0.0.9"));
        assert_eq!(chosen(&p, SYSTEM, &["29.0.1.1"]).0.as_deref(), Some("29.0.1.1"));
    }

    #[test]
    fn a_cached_runtime_configuration_offline_needs_the_dotnet_version_of_the_extracted_build() {
        for (cached, want) in [(8, "29.0.1.1"), (10, "29.0.0.9")] {
            let t = tempfile::tempdir().unwrap();
            cache_apps(t.path(), "29.0.1.1");
            let tier = al_deps::service_tier::service_dir(&t.path().join("cache"), &id("29.0.1.1"));
            write_config(&tier, cached);
            extract(t.path(), "29.0.0.9", 8);
            let got = chosen(&provision(t.path(), None, 29), SYSTEM, &[]).0;
            assert_eq!(got.as_deref(), Some(want), "cached tier on .NET {cached}");
        }
    }

    #[test]
    fn a_cached_build_is_no_build_of_the_run_offline_without_a_service_tier() {
        let t = tempfile::tempdir().unwrap();
        cache_apps(t.path(), "29.0.1.1");
        assert_eq!(chosen(&provision(t.path(), None, 29), SYSTEM, &[]), (None, None));
    }

    #[test]
    fn a_platform_package_of_another_major_does_not_change_the_major() {
        let t = tempfile::tempdir().unwrap();
        extract(t.path(), "27.5.1.1", 8);
        extract(t.path(), "29.0.1.1", 8);
        let got = chosen(&provision(t.path(), None, 27), SYSTEM, &[]);
        assert_eq!(got, (Some("27.5.1.1".into()), None));
    }

    #[test]
    fn a_short_version_without_a_build_takes_the_newest_extracted_build_and_says_so() {
        for (bc_version, floor, wanted) in [(None, Some((29, 5)), "BC 29"), (Some("29.5"), None, "BC 29.5")] {
            let t = tempfile::tempdir().unwrap();
            extract(t.path(), "29.1.2.2", 8);
            let mut p = provision(t.path(), bc_version, 29);
            p.query.floor = floor;
            let (build, note) = chosen(&p, SYSTEM, &[]);
            assert_eq!(build.as_deref(), Some("29.1.2.2"));
            let note = note.unwrap();
            assert!(note.contains(wanted) && note.contains("29.1.2.2"), "{note}");
        }
    }

    /// `System.app`'s minor is 0 in every build of a major, so it names no minor.
    #[test]
    fn without_bc_version_the_platform_package_takes_the_newest_build_of_the_major() {
        let extracted = ["29.0.1.1", "29.1.2.2"];
        let got = build_of(None, SYSTEM, &extracted);
        assert_eq!(got.as_deref(), Some("29.1.2.2"));
        assert_eq!(
            build_of(None, false, &extracted),
            None,
            "no Microsoft package: no build"
        );
        let t = tempfile::tempdir().unwrap();
        extract(t.path(), "29.1.2.2", 8);
        let got = chosen(&provision(t.path(), None, 29), SYSTEM, &[]);
        assert_eq!(got, (Some("29.1.2.2".into()), None));
    }

    #[test]
    fn the_app_floor_of_a_minor_is_met_beside_a_platform_package_of_minor_zero() {
        let t = tempfile::tempdir().unwrap();
        extract(t.path(), "29.1.2.2", 8);
        let mut p = provision(t.path(), None, 29);
        p.query.floor = Some((29, 1));
        assert_eq!(chosen(&p, SYSTEM, &[]), (Some("29.1.2.2".into()), None));
    }

    #[test]
    fn downloading_takes_the_newest_build_of_the_major_as_a_feed_run_does() {
        let t = tempfile::tempdir().unwrap();
        cache_apps(t.path(), "29.0.1.1");
        cache_apps(t.path(), "29.1.2.2");
        let mut p = provision(t.path(), None, 29);
        p.download = true;
        let got = chosen(&p, SYSTEM, &["29.0.1.1", "29.1.2.2"]).0;
        assert_eq!(got, p.build_before_load().map(|b| b.to_string()));
        assert_eq!(got.as_deref(), Some("29.1.2.2"));
    }

    #[test]
    fn an_older_cached_build_does_not_replace_a_newer_extracted_build() {
        for download in [false, true] {
            let t = tempfile::tempdir().unwrap();
            cache_apps(t.path(), "29.0.1.1");
            let tier = al_deps::service_tier::service_dir(&t.path().join("cache"), &id("29.0.1.1"));
            write_config(&tier, 8);
            extract(t.path(), "29.1.2.2", 8);
            let mut p = provision(t.path(), Some("29"), 29);
            p.download = download;
            let got = chosen(&p, SYSTEM, &["29.0.1.1"]).0;
            assert_eq!(got.as_deref(), Some("29.1.2.2"), "download {download}");
        }
    }

    #[test]
    fn another_build_than_the_one_of_the_local_packages_is_said() {
        let t = tempfile::tempdir().unwrap();
        extract(t.path(), "29.1.2.2", 8);
        let mut p = provision(t.path(), None, 29);
        p.query = p.query.with_preferred(named(Some("29.0.7.7")));
        let (build, note) = chosen(&p, false, &[]);
        assert_eq!(build.as_deref(), Some("29.1.2.2"));
        assert!(note.unwrap().contains("29.0.7.7"));
    }
}
