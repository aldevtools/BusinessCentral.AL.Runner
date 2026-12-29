//! Where the .NET sidecar of a run finds BC's service-tier assemblies (ADR-014 section 3, step 2; al-runner issue
//! 6924): the user's `--dotnet-assembly-dir` folders, then an extracted artifact in BcContainerHelper's cache
//! (`al_deps::cache::bcartifacts_sandbox`: `~/.bcartifacts.cache/sandbox`, then on Windows `C:\bcartifacts.cache\sandbox`): the
//! build in use (`run_build`; any build of the major when the run has none), then the folder al-runner fetches the assemblies a
//! DotNet declaration names into, by range from the platform artifact of the build in use (`al_deps::service_tier`).
//! The fetch runs only when that build is not extracted, and only for an assembly the user's folders do not hold. Then
//! last, for such a run, the newest extracted build of the major, when its runtime configuration names the .NET major
//! of the build in use (`al_testrun::dotnet_runtime::probe_folders`); a line names that folder when it serves an
//! assembly. Entry points: `dotnet_dirs`, `sidecar_and_renderer`.
use crate::args::TestArgs;
use al_deps::artifact::HttpCdn;
use al_deps::build::BuildId;
use al_deps::service_tier::ServiceTier;
use al_testrun::dotnet::{AssemblyFetch, SidecarConfig};
use al_testrun::dotnet_runtime::ServiceRuntime;
use std::path::{Path, PathBuf};
use std::sync::{Arc, Once};
use std::time::Duration;

/// The sidecar configuration of a run and its report renderer (ADR-040 amendment 2026-11-15), and the start note of an
/// offline run whose service tier's runtime is not known (`al_testrun::dotnet_runtime::start_note`). The renderer: BC's Word merger and Html
/// converter of the build in use, started on the first measured Html save. The renderer loads them from the user's folders,
/// the extracted artifact of that build itself, or else the sets it fetches of that build; never from another extracted build
/// of the major, which the sidecar probes last for a named build that is not extracted, and first for a run that names
/// no build (`al_testrun::dotnet::renderer_probe_dirs`).
pub fn sidecar_and_renderer(
    a: &TestArgs,
    build: Option<&BuildId>,
    major: u32,
    source_root: Option<PathBuf>,
) -> (SidecarConfig, Arc<dyn al_host::render::ReportRenderer>) {
    let cfg = SidecarConfig {
        sidecar: a.dotnet_sidecar.clone(),
        source_root,
        // Under the same cache root as the apps when the user chose one (issue 5747).
        cache_dir: al_testrun::dotnet::sidecar_cache_dir_from_env(a.cache_dir.as_deref()),
        allow_roll_forward: a.dotnet_allow_roll_forward,
        timeout: Duration::from_secs(a.dotnet_timeout_secs.unwrap_or(60)),
        // ADR-014 section 3, step 2 and issue 6924: the user's folders, an extracted artifact, then fetched assemblies.
        ..dotnet_dirs(a, build, major)
    };
    // Issue 8977: offline, the service tier's runtime is asked once here, before any test, from the cache only.
    if let Some(note) = al_testrun::dotnet_runtime::start_note(cfg.service_runtime.as_ref(), !a.no_download) {
        eprintln!("{note}");
    }
    let name = build.map(BuildId::to_string);
    let sandbox = al_deps::cache::bcartifacts_sandbox_from_env();
    let (assembly_dirs, fetch) =
        al_testrun::dotnet::renderer_probe_dirs(&a.dotnet_assembly_dirs, sandbox.as_deref(), name.as_deref());
    let renderer = al_testrun::report_render_pieces::run_renderer(
        SidecarConfig {
            assembly_dirs,
            other_build_dir: None,
            ..cfg.clone()
        },
        build.filter(|_| fetch).cloned(),
        &al_deps::cache::cache_root_from_env(a.cache_dir.as_deref()),
        !a.no_download,
    );
    (cfg, renderer)
}

/// Gives the run's `dotnet` configuration its report renderer and `--require-report-renderer`.
pub fn set_renderer(
    dotnet: &mut al_vm::dotnet::DotNetConfig,
    renderer: Arc<dyn al_host::render::ReportRenderer>,
    a: &TestArgs,
) {
    dotnet.renderer = renderer;
    dotnet.require_renderer = a.require_report_renderer;
}

/// A sidecar configuration with the probe folders and the fetch set, to fill in the rest of a run's configuration.
pub fn dotnet_dirs(a: &TestArgs, build: Option<&BuildId>, major: u32) -> SidecarConfig {
    dotnet_dirs_in(a, build, major, al_deps::cache::bcartifacts_sandbox_from_env())
}

/// [`dotnet_dirs`] over the extracted artifacts in `sandbox`.
fn dotnet_dirs_in(a: &TestArgs, build: Option<&BuildId>, major: u32, sandbox: Option<PathBuf>) -> SidecarConfig {
    let name = build.map(BuildId::to_string);
    let extracted = sandbox
        .as_deref()
        .and_then(|s| al_testrun::dotnet::default_probe_dir(s, name.as_deref(), major));
    let cache_root = al_deps::cache::cache_root_from_env(a.cache_dir.as_deref());
    let run_tier = build.map(|b| {
        Arc::new(ServiceTier::new(
            HttpCdn::from_env(),
            &cache_root,
            b.clone(),
            !a.no_download,
        ))
    });
    let tier = run_tier.filter(|_| extracted.is_none());
    let fetched = tier.as_ref().map(|t| t.dir());
    // A named build that is not extracted: the newest extracted build of the major, probed after the own fetched folder
    // when it names the same .NET major (`al_testrun::dotnet_runtime::probe_folders`).
    let other_build_dir = sandbox
        .as_deref()
        .filter(|_| tier.is_some())
        .and_then(|s| al_testrun::dotnet::default_probe_dir(s, None, major));
    // The .NET major the sidecar runs on is the one the service tier it loads from names (al_testrun::dotnet_runtime):
    // the run build's own extracted folder or fetched tier, never another build's.
    let service_runtime = match (&extracted, &tier) {
        (Some(dir), _) => Some(ServiceRuntime::of_dir(dir.clone())),
        (None, Some(t)) => Some(ServiceRuntime::of_tier(t.clone())),
        (None, None) => None,
    };
    let assembly_dirs = al_testrun::dotnet::probe_dirs(
        &a.dotnet_assembly_dirs,
        sandbox.as_deref(),
        name.as_deref(),
        major,
        fetched.as_deref(),
    );
    // Issue 10235: a shorter --bc-version with no build to stand for it takes the newest extracted build, and says so.
    if let (None, Some(version), Some(dir)) = (build, &a.bc_version, &extracted) {
        eprintln!(
            "warning: no BC build of --bc-version {version} is cached or extracted; DotNet service-tier assemblies come \
             from {}",
            dir.display()
        );
    }
    let user = a.dotnet_assembly_dirs.clone();
    let other = other_build_dir.clone();
    let said = Arc::new(Once::new());
    SidecarConfig {
        assembly_dirs,
        // Without a service tier the .NET major follows the BC major (al_testrun::dotnet_runtime; issues 6924, 5590).
        bc_major: Some(major),
        service_runtime,
        other_build_dir,
        fetch_assembly: tier.map(|t| {
            AssemblyFetch(Arc::new(move |assembly: &str| {
                let fetched = fetch(&t, &user, assembly);
                let note = other.as_deref().and_then(|other| {
                    let major = al_deps::service_runtime::major_of_tier(&t).ok()?;
                    other_build_note(assembly, t.build(), &t.dir(), other, &user, major)
                });
                if let Some(note) = note {
                    said.call_once(|| eprintln!("{note}"));
                }
                fetched
            }))
        }),
        ..Default::default()
    }
}

/// The line for a DotNet assembly that `other`, another extracted build's service folder, serves to a run of `build`:
/// neither the user's folders nor `own`, the build's fetched folder, hold it, and `other` names the run's .NET `major`,
/// so the helper probes it (`al_testrun::dotnet_runtime::probe_folders`).
fn other_build_note(
    assembly: &str,
    build: &BuildId,
    own: &Path,
    other: &Path,
    user: &[PathBuf],
    major: u32,
) -> Option<String> {
    let holds = |d: &Path| al_testrun::dotnet::holds_assembly(d, assembly);
    let serves = matches!(al_deps::service_runtime::major_in_dir(other), Some(Ok(m)) if m == major);
    (serves && holds(other) && !holds(own) && !user.iter().any(|d| holds(d))).then(|| {
        format!(
            "warning: DotNet {assembly} of this run's BC build {build} is not available; it is loaded from another \
             build's service folder, {}",
            other.display()
        )
    })
}

fn fetch(tier: &ServiceTier<HttpCdn>, user: &[PathBuf], assembly: &str) -> Result<(), String> {
    if user.iter().any(|d| al_testrun::dotnet::holds_assembly(d, assembly)) {
        return Ok(());
    }
    let got = tier.ensure(assembly)?;
    if !got.files.is_empty() {
        eprintln!(
            "fetched {} BC service-tier assemblies ({:.1} MB) for DotNet {assembly} into {}",
            got.files.len(),
            got.bytes as f64 / 1_000_000.0,
            tier.dir().display()
        );
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    const NAMED: &str = "28.4.53241.56646";
    const NEWER: &str = "28.9.90000.90000";

    /// An extracted build of `dotnet` with `EditAnswer.dll` when `dll`.
    fn extract(sandbox: &Path, build: &str, dotnet: u32, dll: bool) -> PathBuf {
        let svc = sandbox
            .join(build)
            .join("platform/ServiceTier/PFiles64/Microsoft Dynamics NAV/280/Service");
        std::fs::create_dir_all(&svc).unwrap();
        let config = format!(
            r#"{{"runtimeOptions":{{"frameworks":[{{"name":"Microsoft.NETCore.App","version":"{dotnet}.0.0"}}]}}}}"#
        );
        std::fs::write(svc.join(al_deps::service_runtime::SERVER_RUNTIME_CONFIG), config).unwrap();
        if dll {
            std::fs::write(svc.join("EditAnswer.dll"), "").unwrap();
        }
        svc
    }

    fn run_of_named(root: &Path, user: Vec<PathBuf>) -> SidecarConfig {
        let a = TestArgs {
            cache_dir: Some(root.join("cache")),
            no_download: true,
            dotnet_assembly_dirs: user,
            ..Default::default()
        };
        let build = BuildId::parse(NAMED).unwrap();
        dotnet_dirs_in(&a, Some(&build), 28, Some(root.join("sandbox")))
    }

    /// The DLL table of issue 10235: an extracted named build serves alone, with its DLL or without it.
    #[test]
    fn an_extracted_named_build_is_the_only_service_folder() {
        for named_has_dll in [true, false] {
            let t = tempfile::tempdir().unwrap();
            let sandbox = t.path().join("sandbox");
            let own = extract(&sandbox, NAMED, 8, named_has_dll);
            extract(&sandbox, NEWER, 8, true);
            let cfg = run_of_named(t.path(), Vec::new());
            assert_eq!(cfg.assembly_dirs, vec![own]);
            assert_eq!(cfg.other_build_dir, None);
            assert!(cfg.fetch_assembly.is_none());
        }
    }

    /// The .NET table of issue 10235: the named build names the .NET major, also with `--dotnet-assembly-dir`; when it
    /// is not extracted and offline nothing of it is cached, its runtime is missing and no other build's is taken.
    #[test]
    fn the_named_build_names_the_dotnet_version() {
        for (named, newer) in [(8, Some(8)), (8, Some(10)), (10, Some(8)), (10, None)] {
            let t = tempfile::tempdir().unwrap();
            let sandbox = t.path().join("sandbox");
            let own = extract(&sandbox, NAMED, named, true);
            if let Some(newer) = newer {
                extract(&sandbox, NEWER, newer, true);
            }
            let cfg = run_of_named(t.path(), vec![own]);
            let need = (cfg.service_runtime.unwrap().0)().unwrap();
            assert_eq!(need.major, named, "{named} named, {newer:?} newer");
        }
        let t = tempfile::tempdir().unwrap();
        extract(&t.path().join("sandbox"), NEWER, 10, true);
        let cfg = run_of_named(t.path(), Vec::new());
        let missing = (cfg.service_runtime.unwrap().0)().unwrap_err();
        assert!(missing.contains(&format!("BC build {NAMED}")), "{missing}");
    }

    #[test]
    fn a_dll_of_another_build_is_named() {
        let t = tempfile::tempdir().unwrap();
        let other = extract(t.path(), NEWER, 8, true);
        let build = BuildId::parse(NAMED).unwrap();
        let own = t.path().join("own");
        let note = |user: &[PathBuf], major| other_build_note("EditAnswer", &build, &own, &other, user, major);
        let line = note(&[], 8).unwrap();
        assert!(line.contains(NAMED) && line.contains(NEWER), "{line}");
        assert_eq!(note(&[], 10), None, "the helper does not probe another .NET major");
        assert_eq!(
            note(std::slice::from_ref(&other), 8),
            None,
            "the user's folder serves it"
        );
        std::fs::create_dir_all(&own).unwrap();
        std::fs::write(own.join("EditAnswer.dll"), "").unwrap();
        assert_eq!(note(&[], 8), None, "the run's build serves it");
    }
}
