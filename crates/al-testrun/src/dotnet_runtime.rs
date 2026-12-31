//! Which `Microsoft.NETCore.App` the .NET sidecar runs on (ADR-014 section 2; al-runner issues 6924 and 5590).
//!
//! The sidecar is built once, for `net8.0`, and runs on the runtime major of the BC service tier in use: BC loads its
//! service-tier assemblies into that runtime, and an assembly built for a newer major does not load into an older one.
//! When the run has a service tier (a fetched one, `al_deps::service_tier`, or an extracted artifact), the major is the
//! one its runtime configuration names ([`ServiceRuntime`], `al_deps::service_runtime`): BC 27 and 28 builds of the
//! same minor run on .NET 8 or on .NET 10 (the measured list is in `al_deps::service_runtime`). Without a service tier
//! the BC major's table below decides, as measured on these builds (the `TargetFrameworkAttribute` of each assembly,
//! and the `tfm` of `Microsoft.Dynamics.Nav.Server.runtimeconfig.json` where the artifact has it):
//! - BC 27.5 (27.5.46862.48827) and 28.1 (28.1.49838.50621): `Microsoft.Dynamics.Nav.Server.dll`,
//!   `Microsoft.Dynamics.Nav.OpenXml.dll` and `System.Drawing.Common.dll` target `.NETCoreApp,Version=v8.0`; the
//!   runtimeconfig says `"tfm": "net8.0"`, `Microsoft.NETCore.App 8.0.0`.
//! - BC 29.0 (29.0.54011.56307): `Microsoft.Dynamics.Nav.OpenXml.dll` and `System.Drawing.Common.dll` target
//!   `.NETCoreApp,Version=v10.0` and reference `System.Runtime 10.0.0.0`. On .NET 8 the type load of
//!   `Microsoft.Dynamics.Nav.OpenXml.Spreadsheet.WorkbookWriter` fails with "Could not load file or assembly
//!   'System.Runtime, Version=10.0.0.0'"; on .NET 10 it loads.
//!
//! A newer BC major than the table knows runs on the newest major the table names: the sidecar then says which
//! assembly it could not load, and the table gets its row.
//!
//! The process is started as `dotnet exec --fx-version <version> AlDotNetSidecar.dll`, so the version is the one
//! chosen here. `DOTNET_ROLL_FORWARD=Major`, used before, never left .NET 8 when .NET 8 was installed: it rolls forward
//! only when the requested major is missing, which is why `--dotnet-allow-roll-forward` changed nothing on a machine
//! with .NET 8 and 10.
//!
//! Which `Microsoft.NETCore.App` the sidecar runs on: the major the runtime configuration of the
//! run's service tier names (`ServiceRuntime`: a fetched tier or an extracted service folder), else the BC major's
//! table (8 for BC 27-28, 10 for BC 29). A fetched tier whose configuration cannot be read takes the major of the nearest
//! known build, flagged (`nearest_need`); a configuration that is read and is wrong refuses every DotNet call.
//! The helper runs on the newest installed patch of it, or a newer major with `--dotnet-allow-roll-forward`. Another extracted build of
//! the major is probed last, and only on that major (`probe_folders`).
//! Entry points: `ServiceRuntime`, `need`, `probe_folders`, `start_note` (asked once at the start of an offline run), `runtime_major_for_bc`,
//! `pick_runtime`.

use al_deps::artifact::Cdn;
use al_deps::service_tier::ServiceTier;
use std::path::{Path, PathBuf};
use std::sync::Arc;

/// The runtime major the sidecar needs, and whose service tier needs it (`BC 29`, `BC build 27.5.54899.58349`), for the
/// refusal text.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Need {
    pub major: u32,
    pub of: Option<String>,
    /// The run's build and the build `major` or an assembly folder was taken from, when the run's own is not known or
    /// not to be had: each DotNet call is then flagged (`al_builtins::assumptions::inherited_build`).
    pub inherited: Option<(String, String)>,
    /// The run's build, when its own runtime configuration cannot be had ([`nearest_need`]): another build's folder
    /// ([`probe_folders`]) then makes the run inherited too, measured build or not.
    pub unread: Option<String>,
}

impl Need {
    /// Marks the running test as flagged when the major is another build's. Call it at each use of the helper.
    pub fn mark(&self) {
        if let Some((run, from)) = &self.inherited {
            al_builtins::assumptions::inherited_build(run, from);
        }
    }
}

/// The function of a [`ServiceRuntime`]: the need, or why it cannot be known.
pub type NeedFn = dyn Fn() -> Result<Need, String> + Send + Sync;

/// The service tier the run's DotNet types load from, asked which runtime it runs on when the sidecar is first resolved
/// (`crate::dotnet::SidecarConfig::service_runtime`). An error refuses every DotNet call with its text.
#[derive(Clone)]
pub struct ServiceRuntime(pub Arc<NeedFn>);

impl std::fmt::Debug for ServiceRuntime {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("ServiceRuntime")
    }
}

/// The extracted builds of `sandbox` whose service folder has a runtime configuration, with the major each names.
fn extracted_majors(sandbox: &Path) -> Vec<([u32; 4], u32)> {
    al_deps::cache::local_builds(sandbox)
        .iter()
        .filter_map(|b| {
            let dir = crate::dotnet::own_build_probe_dir(sandbox, b.as_str())?;
            Some((b.numbers(), al_deps::service_runtime::major_in_dir(&dir)?.ok()?))
        })
        .collect()
}

/// The need of a tier whose runtime configuration cannot be had, for the reason `why` (`TierError::unavailable`: not
/// cached and downloading off, withdrawn from the feed, or a download that still fails after its retries): the .NET
/// version of the nearest known build (`al_version::nearest_service_runtime`; al-runner issue 12727), with one warning that names both builds.
fn nearest_need<C: Cdn>(tier: &ServiceTier<C>, sandbox: Option<&Path>, why: &str) -> Need {
    let mut known = sandbox.map(extracted_majors).unwrap_or_default();
    known.extend(al_deps::service_runtime::cached_majors(tier.cache_root()));
    let near = al_version::nearest_service_runtime(tier.build().numbers(), &known);
    let (major, from) = near.value;
    let from = from.map(|n| n.to_string()).join(".");
    // Measured on the named build itself: its own answer.
    let run = tier.build().to_string();
    let inherited = near.source.is_inherited().then(|| {
        eprintln!(
            "warning: the .NET version of BC build {run} is not known, using .NET {major} of BC build {from} (tests that use DotNet are flagged): {why}"
        );
        (run.clone(), from.clone())
    });
    Need {
        major,
        of: Some(format!("BC build {from}")),
        inherited,
        unread: Some(run),
    }
}

impl ServiceRuntime {
    /// The fetched service tier of a build: its runtime configuration, from the cache or the platform artifact, else
    /// [`nearest_need`] over the cached builds and the extracted ones of `sandbox`. Asked once.
    pub fn of_tier<C: Cdn + Send + Sync + 'static>(
        tier: Arc<ServiceTier<C>>,
        sandbox: Option<PathBuf>,
    ) -> ServiceRuntime
    where
        C::Src: Send,
    {
        let answer = std::sync::OnceLock::new();
        ServiceRuntime(Arc::new(move || {
            answer
                .get_or_init(|| {
                    let of = format!("BC build {}", tier.build());
                    match al_deps::service_runtime::major_of_tier(&tier) {
                        Ok(major) => Ok(Need {
                            major,
                            of: Some(of),
                            inherited: None,
                            unread: None,
                        }),
                        Err(e) if e.unavailable => Ok(nearest_need(&tier, sandbox.as_deref(), &e.why)),
                        Err(e) => Err(format!(
                            "the .NET runtime of {of}'s service tier is not known: {}",
                            e.why
                        )),
                    }
                })
                .clone()
        }))
    }

    /// The service folder of an extracted artifact, the folder the sidecar loads the service-tier assemblies from.
    pub fn of_dir(dir: PathBuf) -> ServiceRuntime {
        ServiceRuntime(Arc::new(move || {
            let of = format!("the service folder {}", dir.display());
            match al_deps::service_runtime::major_in_dir(&dir) {
                Some(Ok(major)) => Ok(Need {
                    major,
                    of: Some(of),
                    inherited: None,
                    unread: None,
                }),
                Some(Err(e)) => Err(format!("the .NET runtime of {of} is not known: {e}")),
                None => Err(format!(
                    "the .NET runtime of {of} is not known: it has no {}",
                    al_deps::service_runtime::SERVER_RUNTIME_CONFIG
                )),
            }
        }))
    }
}

/// The folders the sidecar probes, in order: `dirs` (the user's folders, the run build's own extracted or fetched
/// service folder), then `other_build`, the newest extracted build of the BC major for a named build that is not
/// extracted (alrunner-cli `service_tier::dotnet_dirs`), only when its runtime configuration names the major `need`
/// holds, the one the run build's own service tier names. Asked at the sidecar's resolve, so the run build's tier is
/// read lazily. Main served that folder for such a run (as the only one, without a fetch); it stays the last source
/// here, so the run build's own assemblies win whenever they are cached or fetched. When the run build's own runtime
/// configuration cannot be had ([`Need::unread`]), its assemblies may come from that folder: `need` is then inherited
/// from it, so each DotNet call is flagged.
pub fn probe_folders(dirs: &[PathBuf], other_build: Option<&Path>, need: &mut Need) -> Vec<PathBuf> {
    let mut out = dirs.to_vec();
    let serves = |d: &&Path| matches!(al_deps::service_runtime::major_in_dir(d), Some(Ok(m)) if m == need.major);
    if let Some(other) = other_build.filter(serves) {
        if let Some(run) = &need.unread {
            let from = other
                .ancestors()
                .filter_map(|a| a.file_name())
                .find_map(|n| al_deps::build::BuildId::parse(&n.to_string_lossy()).ok())
                .map_or_else(|| other.display().to_string(), |b| b.to_string());
            need.inherited.get_or_insert_with(|| (run.clone(), from));
        }
        out.push(other.to_path_buf());
    }
    out
}

/// Run start (issue 8977): with downloading off, asks the run's service tier once which runtime it runs on, before any
/// test, from the cache and the disk only; the answer names the build and the missing file here, once, instead of first
/// at a DotNet call. With downloading on it asks nothing and makes no request: the tier is asked at the first DotNet call.
/// `Some`: the line to print, when every DotNet call of the run will be refused with that reason.
pub fn start_note(service: Option<&ServiceRuntime>, download: bool) -> Option<String> {
    if download {
        return None;
    }
    let why = (service?.0)().err()?;
    Some(format!("warning: every DotNet call of this run will be refused: {why}"))
}

/// What the sidecar needs: the service tier's own answer when the run has one, else the BC major's table.
pub fn need(service: Option<&ServiceRuntime>, bc_major: Option<u32>) -> Result<Need, String> {
    match service {
        Some(s) => (s.0)(),
        None => Ok(Need {
            major: runtime_major_for_bc(bc_major),
            of: bc_major.map(|m| format!("BC {m}")),
            inherited: None,
            unread: None,
        }),
    }
}

/// The `Microsoft.NETCore.App` major the service tier of BC `bc_major` runs on when the run has no service tier to ask
/// (`al_version::dotnet_major_for_bc`, which holds the measured table); `None` (no BC version known, such as a run with
/// no platform package) gives 8, the major of the sidecar's build.
pub fn runtime_major_for_bc(bc_major: Option<u32>) -> u32 {
    bc_major.map_or(8, |m| {
        al_version::dotnet_major_for_bc(u16::try_from(m).unwrap_or(u16::MAX))
    })
}

fn major(v: &str) -> Option<u32> {
    v.split('.').next()?.parse().ok()
}

/// A version's numeric parts, for ordering (`10.0.13` after `10.0.8`); a part that is not a number orders first.
fn parts(v: &str) -> Vec<u64> {
    v.split(['.', '-']).map(|p| p.parse().unwrap_or(0)).collect()
}

/// The runtime the sidecar runs on, picked from the installed `versions` (`dotnet --list-runtimes`).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RuntimeChoice {
    /// The version passed to `--fx-version`.
    pub version: String,
    /// The major the BC version needs.
    pub needed: u32,
    /// Whether `version` is of a newer major than `needed` (`--dotnet-allow-roll-forward`).
    pub rolled_forward: bool,
}

/// Picks the newest installed version of the needed major. When there is none and `allow_roll_forward` is set, the
/// newest version of the lowest installed major above it. Otherwise the reason, as the refusal of every DotNet call.
pub fn pick_runtime(versions: &[String], need: &Need, allow_roll_forward: bool) -> Result<RuntimeChoice, String> {
    let needed = need.major;
    let newest_of = |m: u32| {
        versions
            .iter()
            .filter(|v| major(v) == Some(m))
            .max_by_key(|v| parts(v))
            .cloned()
    };
    if let Some(version) = newest_of(needed) {
        return Ok(RuntimeChoice {
            version,
            needed,
            rolled_forward: false,
        });
    }
    let higher = versions.iter().filter_map(|v| major(v)).filter(|m| *m > needed).min();
    if allow_roll_forward {
        if let Some(version) = higher.and_then(newest_of) {
            return Ok(RuntimeChoice {
                version,
                needed,
                rolled_forward: true,
            });
        }
    }
    let found = if versions.is_empty() {
        "no Microsoft.NETCore.App runtime".to_string()
    } else {
        format!("found {}", versions.join(", "))
    };
    let why = match &need.of {
        Some(of) => format!(" ({of}'s service tier runs on .NET {needed})"),
        None => String::new(),
    };
    let hint = if higher.is_some() {
        " (--dotnet-allow-roll-forward runs it on a newer major)"
    } else {
        ""
    };
    Err(format!(
        "needs the .NET {needed} runtime{why}; {found}; install Microsoft.NETCore.App {needed}.x{hint}"
    ))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn vs(list: &[&str]) -> Vec<String> {
        list.iter().map(|s| s.to_string()).collect()
    }

    fn of_bc(major: u32, bc: Option<u32>) -> Need {
        Need {
            major,
            of: bc.map(|m| format!("BC {m}")),
            inherited: None,
            unread: None,
        }
    }

    /// An extracted service folder whose runtime configuration names `netcore`.
    fn folder(root: &Path, build: &str, netcore: &str) -> PathBuf {
        let dir = root.join(build).join("Service");
        std::fs::create_dir_all(&dir).unwrap();
        let cfg = format!(
            r#"{{"runtimeOptions":{{"frameworks":[{{"name":"Microsoft.NETCore.App","version":"{netcore}"}}]}}}}"#
        );
        std::fs::write(dir.join(al_deps::service_runtime::SERVER_RUNTIME_CONFIG), cfg).unwrap();
        dir
    }

    /// Issue 8977: offline, a service tier that cannot name its runtime is said once at the start of the run.
    #[test]
    fn the_start_note_names_why_every_dotnet_call_is_refused() {
        let t = tempfile::tempdir().unwrap();
        let note = start_note(Some(&ServiceRuntime::of_dir(t.path().to_path_buf())), false).unwrap();
        assert!(
            note.starts_with("warning: every DotNet call of this run will be refused: "),
            "{note}"
        );
        // A tier that answers, and a run without one, have no note.
        let dir = folder(t.path(), "29.0.54011.55816", "10.0.0");
        assert_eq!(start_note(Some(&ServiceRuntime::of_dir(dir)), false), None);
        assert_eq!(start_note(None, false), None);
    }

    /// Issue 8977, review round 1: with downloading on, the start of a run does not ask the service tier at all, so it
    /// makes no request; the tier is asked at the first DotNet call, as before the start note.
    #[test]
    fn with_downloading_on_the_start_note_does_not_ask_the_service_tier() {
        use std::sync::atomic::{AtomicU32, Ordering};
        let calls = Arc::new(AtomicU32::new(0));
        let counted = calls.clone();
        let rt = ServiceRuntime(Arc::new(move || {
            counted.fetch_add(1, Ordering::SeqCst);
            Err("asked".into())
        }));
        assert_eq!(start_note(Some(&rt), true), None);
        assert_eq!(calls.load(Ordering::SeqCst), 0);
        // An online tier whose feed cannot be reached: no note, and nothing is written into its folder.
        let cache = tempfile::tempdir().unwrap();
        let build = al_deps::build::BuildId::parse("29.0.54011.55816").unwrap();
        let tier = Arc::new(ServiceTier::new(
            al_deps::artifact::HttpCdn::new("http://127.0.0.1:9"),
            cache.path(),
            build.clone(),
            true,
        ));
        assert_eq!(start_note(Some(&ServiceRuntime::of_tier(tier, None)), true), None);
        assert!(!al_deps::service_tier::service_dir(cache.path(), &build).exists());
    }

    #[test]
    fn bc_27_and_28_run_on_net8_and_bc_29_on_net10() {
        assert_eq!(runtime_major_for_bc(None), 8);
        assert_eq!(runtime_major_for_bc(Some(27)), 8);
        assert_eq!(runtime_major_for_bc(Some(28)), 8);
        assert_eq!(runtime_major_for_bc(Some(29)), 10);
        assert_eq!(runtime_major_for_bc(Some(30)), 10);
    }

    #[test]
    fn the_newest_patch_of_the_needed_major_is_picked_even_when_8_is_installed() {
        let installed = vs(&["8.0.32", "9.0.15", "10.0.8", "10.0.13"]);
        let c = pick_runtime(&installed, &of_bc(10, Some(29)), false).unwrap();
        assert_eq!(c.version, "10.0.13");
        assert!(!c.rolled_forward);
        assert_eq!(
            pick_runtime(&installed, &of_bc(8, Some(28)), false).unwrap().version,
            "8.0.32"
        );
    }

    #[test]
    fn a_missing_major_is_refused_with_the_bc_version_and_what_was_found() {
        let why = pick_runtime(&vs(&["8.0.32"]), &of_bc(10, Some(29)), false).unwrap_err();
        assert_eq!(
            why,
            "needs the .NET 10 runtime (BC 29's service tier runs on .NET 10); found 8.0.32; install Microsoft.NETCore.App 10.x"
        );
        let why = pick_runtime(&[], &of_bc(8, None), false).unwrap_err();
        assert_eq!(
            why,
            "needs the .NET 8 runtime; no Microsoft.NETCore.App runtime; install Microsoft.NETCore.App 8.x"
        );
    }

    #[test]
    fn roll_forward_takes_the_lowest_higher_major_only_when_the_needed_one_is_missing() {
        let installed = vs(&["9.0.6", "9.0.22", "10.0.14"]);
        let why = pick_runtime(&installed, &of_bc(8, None), false).unwrap_err();
        assert!(why.contains("--dotnet-allow-roll-forward"), "{why}");
        let c = pick_runtime(&installed, &of_bc(8, None), true).unwrap();
        assert_eq!((c.version.as_str(), c.rolled_forward), ("9.0.22", true));
        // With the needed major installed, the flag changes nothing.
        let c = pick_runtime(&vs(&["8.0.33", "10.0.14"]), &of_bc(8, Some(28)), true).unwrap();
        assert_eq!((c.version.as_str(), c.rolled_forward), ("8.0.33", false));
    }

    /// The run build's own service tier in the cache `cache`, offline or online with a feed that cannot be reached: its
    /// runtime configuration names `netcore` when `Some`, and the folder holds `dlls`.
    fn own_tier(
        cache: &Path,
        netcore: Option<&str>,
        dlls: &[&str],
        download: bool,
    ) -> Arc<ServiceTier<al_deps::artifact::HttpCdn>> {
        let build = al_deps::build::BuildId::parse("29.0.54011.55816").unwrap();
        let dir = al_deps::service_tier::service_dir(cache, &build);
        std::fs::create_dir_all(&dir).unwrap();
        if let Some(v) = netcore {
            let cfg = format!(
                r#"{{"runtimeOptions":{{"frameworks":[{{"name":"Microsoft.NETCore.App","version":"{v}"}}]}}}}"#
            );
            std::fs::write(dir.join(al_deps::service_runtime::SERVER_RUNTIME_CONFIG), cfg).unwrap();
        }
        write_dlls(&dir, dlls);
        Arc::new(ServiceTier::new(
            al_deps::artifact::HttpCdn::new("http://127.0.0.1:9"),
            cache,
            build,
            download,
        ))
    }

    fn write_dlls(dir: &Path, dlls: &[&str]) {
        for d in dlls {
            std::fs::write(dir.join(format!("{d}.dll")), b"").unwrap();
        }
    }

    /// The extracted service folder of another build of the major (29.1), on `netcore`, holding `dlls`.
    fn other_build(root: &Path, netcore: &str, dlls: &[&str]) -> PathBuf {
        let dir = folder(root, "29.1.57326.58076", netcore);
        write_dlls(&dir, dlls);
        dir
    }

    /// The probe folders of a named build that is not extracted (alrunner-cli `dotnet_dirs`: the own fetched folder),
    /// with the other build's folder, as the sidecar's resolve makes them; and the folder each of `names` loads from.
    fn served(
        tier: &Arc<ServiceTier<al_deps::artifact::HttpCdn>>,
        other: &Path,
        names: &[&str],
    ) -> Result<Vec<Option<PathBuf>>, String> {
        let mut need = need(Some(&ServiceRuntime::of_tier(tier.clone(), None)), Some(29))?;
        let dirs = probe_folders(&[tier.dir()], Some(other), &mut need);
        Ok(names
            .iter()
            .map(|n| dirs.iter().find(|d| crate::dotnet::holds_assembly(d, n)).cloned())
            .collect())
    }

    /// Review round 2 of PR 10195, downloading on: the own fetched folder comes first, the other build's folder after it.
    #[test]
    fn online_the_own_fetched_folder_wins_over_another_builds_folder() {
        let (cache, t) = (tempfile::tempdir().unwrap(), tempfile::tempdir().unwrap());
        let tier = own_tier(cache.path(), Some("10.0.0"), &["A"], true);
        let other = other_build(t.path(), "10.0.0", &["A"]);
        assert_eq!(served(&tier, &other, &["A"]), Ok(vec![Some(tier.dir())]));
    }

    /// Downloading off, every assembly in the own cache: the own folder serves them all.
    #[test]
    fn offline_with_every_assembly_cached_the_own_folder_serves() {
        let (cache, t) = (tempfile::tempdir().unwrap(), tempfile::tempdir().unwrap());
        let tier = own_tier(cache.path(), Some("10.0.0"), &["A", "B"], false);
        let other = other_build(t.path(), "10.0.0", &["A", "B"]);
        assert_eq!(
            served(&tier, &other, &["A", "B"]),
            Ok(vec![Some(tier.dir()), Some(tier.dir())])
        );
    }

    /// Downloading off, only the own runtime configuration and some assemblies cached (the edge gate's bucket suites on
    /// 29.0 with 29.1 extracted): another build of the major on the same .NET major fills what is missing, as main did.
    #[test]
    fn offline_with_some_assemblies_cached_another_build_on_the_same_net_major_fills_the_rest() {
        let (cache, t) = (tempfile::tempdir().unwrap(), tempfile::tempdir().unwrap());
        let tier = own_tier(cache.path(), Some("10.0.0"), &["A"], false);
        let other = other_build(t.path(), "10.0.0", &["A", "B"]);
        assert_eq!(
            served(&tier, &other, &["A", "B"]),
            Ok(vec![Some(tier.dir()), Some(other.clone())])
        );
        let empty = tempfile::tempdir().unwrap();
        let none = own_tier(empty.path(), Some("10.0.0"), &[], false);
        assert_eq!(served(&none, &other, &["A"]), Ok(vec![Some(other)]));
    }

    /// Downloading off, another build of the major on another .NET major: its folder is not probed.
    #[test]
    fn another_build_on_another_net_major_is_not_probed() {
        let (cache, t) = (tempfile::tempdir().unwrap(), tempfile::tempdir().unwrap());
        let tier = own_tier(cache.path(), Some("10.0.0"), &["A"], false);
        let other = other_build(t.path(), "8.0.0", &["A", "B"]);
        assert_eq!(served(&tier, &other, &["A", "B"]), Ok(vec![Some(tier.dir()), None]));
    }

    /// A feed that answers every request with `status`, and how many it got.
    fn feed(status: &'static str) -> (String, Arc<std::sync::atomic::AtomicU32>) {
        use std::io::{Read, Write};
        let listener = std::net::TcpListener::bind("127.0.0.1:0").unwrap();
        let url = format!("http://{}", listener.local_addr().unwrap());
        let asked = Arc::new(std::sync::atomic::AtomicU32::new(0));
        let count = asked.clone();
        std::thread::spawn(move || {
            for mut s in listener.incoming().flatten() {
                count.fetch_add(1, std::sync::atomic::Ordering::SeqCst);
                let _ = s.read(&mut [0u8; 4096]);
                let _ = write!(s, "HTTP/1.1 {status}\r\nContent-Length: 0\r\nConnection: close\r\n\r\n");
            }
        });
        (url, asked)
    }

    /// Issue 12727: a build the feed no longer has, and a feed that keeps failing after the download's retries, give the
    /// nearest known build's .NET version, flagged, not a refusal.
    #[test]
    fn a_withdrawn_build_and_a_failing_feed_take_the_nearest_known_build() {
        for (status, requests) in [("404 Not Found", 1), ("503 Service Unavailable", 3)] {
            let (url, asked) = feed(status);
            let cache = tempfile::tempdir().unwrap();
            let build = al_deps::build::BuildId::parse("28.0.46665.47126").unwrap();
            let cdn = al_deps::artifact::HttpCdn::new(&url);
            let tier = Arc::new(ServiceTier::new(cdn, cache.path(), build, true));
            let service = ServiceRuntime::of_tier(tier, None);
            let need = need(Some(&service), Some(28)).unwrap();
            assert_eq!((need.major, need.of.as_deref()), (8, Some("BC build 28.0.46665.55698")));
            assert_eq!(
                need.inherited,
                Some(("28.0.46665.47126".into(), "28.0.46665.55698".into())),
                "{status}"
            );
            // Asked once, however often the run asks.
            assert_eq!((service.0)(), Ok(need));
            assert_eq!(asked.load(std::sync::atomic::Ordering::SeqCst), requests, "{status}");
        }
    }

    /// A runtime configuration that is read and names no framework is still refused: nothing is taken from another build.
    #[test]
    fn a_wrong_runtime_configuration_is_refused_and_a_readable_one_is_not_flagged() {
        let cache = tempfile::tempdir().unwrap();
        let tier = own_tier(cache.path(), Some("10.0.0"), &[], false);
        let good = need(Some(&ServiceRuntime::of_tier(tier.clone(), None)), Some(29)).unwrap();
        assert_eq!((good.major, good.inherited), (10, None));
        std::fs::write(tier.dir().join(al_deps::service_runtime::SERVER_RUNTIME_CONFIG), "{}").unwrap();
        let why = need(Some(&ServiceRuntime::of_tier(tier, None)), Some(29)).unwrap_err();
        assert!(why.contains("names no Microsoft.NETCore.App"), "{why}");
    }

    /// Review round 1 of PR 12748: a measured build whose configuration cannot be had takes its own .NET version
    /// unflagged, but another build's folder in the probe list flags the run; a readable configuration never does.
    #[test]
    fn another_builds_folder_flags_a_run_only_when_the_own_configuration_cannot_be_had() {
        let (cache, t) = (tempfile::tempdir().unwrap(), tempfile::tempdir().unwrap());
        let other = other_build(t.path(), "10.0.0", &["A"]);
        let build = al_deps::build::BuildId::parse("29.0.54011.58356").unwrap();
        let cdn = al_deps::artifact::HttpCdn::new("http://127.0.0.1:9");
        let tier = Arc::new(ServiceTier::new(cdn, cache.path(), build, false));
        let mut unread = need(Some(&ServiceRuntime::of_tier(tier, None)), Some(29)).unwrap();
        assert_eq!(unread.inherited, None);
        probe_folders(&[], None, &mut unread);
        assert_eq!(unread.inherited, None, "no other folder");
        probe_folders(&[], Some(&other), &mut unread);
        assert_eq!(
            unread.inherited,
            Some(("29.0.54011.58356".into(), "29.1.57326.58076".into()))
        );
        let readable = tempfile::tempdir().unwrap();
        let tier = own_tier(readable.path(), Some("10.0.0"), &[], false);
        let mut own = need(Some(&ServiceRuntime::of_tier(tier, None)), Some(29)).unwrap();
        assert_eq!(probe_folders(&[], Some(&other), &mut own), vec![other.clone()]);
        assert_eq!(own.inherited, None);
    }

    /// Downloading off, the own runtime configuration not cached: the .NET version of a measured build of the line, and
    /// another extracted build on that major fills the folders.
    #[test]
    fn offline_without_the_own_runtime_configuration_takes_the_nearest_known_build() {
        let (cache, t) = (tempfile::tempdir().unwrap(), tempfile::tempdir().unwrap());
        let tier = own_tier(cache.path(), None, &["A"], false);
        let other = other_build(t.path(), "10.0.0", &["A"]);
        assert_eq!(served(&tier, &other, &["A"]), Ok(vec![Some(tier.dir())]));
    }

    /// Downloading on, the fetch fails after the own runtime configuration was cached: another build of the major on the
    /// same .NET major fills what is missing, and the failed fetch is not reported (a probe folder holds the assembly).
    #[test]
    fn a_failed_fetch_is_filled_by_another_build_on_the_same_net_major_without_a_warning() {
        let (cache, t) = (tempfile::tempdir().unwrap(), tempfile::tempdir().unwrap());
        let tier = own_tier(cache.path(), Some("10.0.0"), &["A"], true);
        let other = other_build(t.path(), "10.0.0", &["A", "B"]);
        let why = tier.ensure("B").unwrap_err();
        assert_eq!(
            served(&tier, &other, &["A", "B"]),
            Ok(vec![Some(tier.dir()), Some(other.clone())])
        );
        let mut need = need(Some(&ServiceRuntime::of_tier(tier.clone(), None)), Some(29)).unwrap();
        let dirs = probe_folders(&[tier.dir()], Some(&other), &mut need);
        assert_eq!(crate::dotnet::fetch_warning("B", &why, &dirs), None);
        let warning = crate::dotnet::fetch_warning("C", &why, &dirs).unwrap();
        assert!(
            warning.starts_with("warning: DotNet assembly C was not fetched from the BC artifacts: "),
            "{warning}"
        );
    }
}
