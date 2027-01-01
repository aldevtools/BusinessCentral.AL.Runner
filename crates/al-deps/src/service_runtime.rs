//! The `Microsoft.NETCore.App` major a BC build's service tier runs on (ADR-014 section 2): the version of that framework
//! in `Microsoft.Dynamics.Nav.Server.runtimeconfig.json`, the file the server is started with, in the service folder.
//!
//! The measured builds (`runtimeOptions.frameworks`) are `al_version::MEASURED_SERVICE_RUNTIMES`. The major is a fact
//! of the build's line (third number), not of the BC major: BC 27 and 28 have lines on .NET 8 and on .NET 10 for the
//! same minor.
//!
//! The `Microsoft.NETCore.App` major a build's service tier runs on, from
//! `Microsoft.Dynamics.Nav.Server.runtimeconfig.json` (a fact of the build: BC 27 and 28 builds of
//! one minor run on .NET 8 or 10). Entry points: `netcore_major`, `major_in_dir`, `major_of_tier`.
use crate::artifact::Cdn;
use crate::build::BuildId;
use crate::cache::Store;
use crate::service_tier::{ServiceTier, TierError, service_dir};
use std::path::Path;

/// The service folder's runtime configuration of the BC server.
pub const SERVER_RUNTIME_CONFIG: &str = "Microsoft.Dynamics.Nav.Server.runtimeconfig.json";

/// The major of the `Microsoft.NETCore.App` entry of `runtimeOptions.frameworks` in a runtime configuration, the form
/// every measured build has.
pub fn netcore_major(json: &[u8]) -> Result<u32, String> {
    let v: serde_json::Value =
        serde_json::from_slice(json).map_err(|e| format!("{SERVER_RUNTIME_CONFIG} is no JSON: {e}"))?;
    let version = v["runtimeOptions"]["frameworks"]
        .as_array()
        .into_iter()
        .flatten()
        .find(|f| f["name"].as_str() == Some("Microsoft.NETCore.App"))
        .and_then(|f| f["version"].as_str())
        .ok_or_else(|| format!("{SERVER_RUNTIME_CONFIG} names no Microsoft.NETCore.App framework version"))?;
    version
        .split('.')
        .next()
        .and_then(|m| m.parse().ok())
        .ok_or_else(|| format!("{SERVER_RUNTIME_CONFIG} names Microsoft.NETCore.App version '{version}'"))
}

/// The major the service folder `dir` runs on (an extracted artifact); `None` when `dir` holds no runtime configuration.
pub fn major_in_dir(dir: &Path) -> Option<Result<u32, String>> {
    let bytes = std::fs::read(dir.join(SERVER_RUNTIME_CONFIG)).ok()?;
    Some(netcore_major(&bytes).map_err(|e| format!("{}: {e}", dir.display())))
}

/// The builds of the artifact cache `cache_root` whose runtime configuration is cached, with the major each names.
pub fn cached_majors(cache_root: &Path) -> Vec<([u32; 4], u32)> {
    let Ok(rd) = std::fs::read_dir(Store::new(cache_root).dir()) else {
        return Vec::new();
    };
    rd.filter_map(|e| BuildId::parse(&e.ok()?.file_name().to_string_lossy()).ok())
        .filter_map(|b| Some((b.numbers(), major_in_dir(&service_dir(cache_root, &b))?.ok()?)))
        .collect()
}

/// The major the service tier of `tier`'s build runs on, its runtime configuration read from the cache or else from the
/// platform artifact (and kept in the cache). The error says whether the file cannot be had at all
/// ([`TierError::unavailable`]) or what was read names no major.
pub fn major_of_tier<C: Cdn>(tier: &ServiceTier<C>) -> Result<u32, TierError> {
    match tier.service_file(SERVER_RUNTIME_CONFIG)? {
        Some(bytes) => netcore_major(&bytes).map_err(TierError::wrong),
        None => Err(TierError::wrong(format!(
            "the platform artifact of build {} has no {SERVER_RUNTIME_CONFIG}",
            tier.build()
        ))),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::service_tier::tests::{Platform, SVC, build};
    use crate::zip::testutil::Builder;

    /// The `frameworks` part of the measured files, with the version under test.
    fn config(netcore: &str) -> String {
        format!(
            r#"{{"runtimeOptions":{{"tfm":"net10.0","frameworks":[{{"name":"Microsoft.NETCore.App","version":"{netcore}"}},{{"name":"Microsoft.AspNetCore.App","version":"{netcore}"}}]}}}}"#
        )
    }

    fn platform(dir: &Path, files: &[(&str, &[u8])]) -> std::path::PathBuf {
        let mut b = Builder::new();
        for (name, bytes) in files {
            b = b.add(&format!("{SVC}/{name}"), bytes, true);
        }
        let path = dir.join("platform.zip");
        std::fs::write(&path, b.finish()).unwrap();
        path
    }

    #[test]
    fn the_major_is_the_netcore_framework_version_of_the_server_runtime_config() {
        assert_eq!(netcore_major(config("10.0.0").as_bytes()), Ok(10));
        assert_eq!(netcore_major(config("8.0.0").as_bytes()), Ok(8));
        // Another form than the measured `frameworks` list is not read.
        let single = r#"{"runtimeOptions":{"framework":{"name":"Microsoft.NETCore.App","version":"8.0.0"}}}"#;
        assert!(
            netcore_major(single.as_bytes())
                .unwrap_err()
                .contains("names no Microsoft.NETCore.App")
        );
        assert!(netcore_major(b"not json").unwrap_err().contains("is no JSON"));
    }

    #[test]
    fn the_config_of_a_fetched_tier_is_read_once_from_the_feed_and_then_from_the_cache() {
        let t = tempfile::tempdir().unwrap();
        let cfg = config("10.0.0");
        let zip = platform(t.path(), &[(SERVER_RUNTIME_CONFIG, cfg.as_bytes())]);
        let cache = t.path().join("c");
        let tier = ServiceTier::new(Platform(zip), &cache, build(), true);
        assert_eq!(major_of_tier(&tier), Ok(10));
        assert!(tier.dir().join(SERVER_RUNTIME_CONFIG).is_file());
        // Offline, with the feed gone, the cached file still answers.
        let off = ServiceTier::new(Platform(t.path().join("gone.zip")), &cache, build(), false);
        assert_eq!(major_of_tier(&off), Ok(10));
        assert_eq!(major_in_dir(&tier.dir()), Some(Ok(10)));
    }

    #[test]
    fn a_platform_without_the_config_or_offline_without_it_cached_is_an_error() {
        let t = tempfile::tempdir().unwrap();
        let zip = platform(t.path(), &[("Microsoft.Dynamics.Nav.Ncl.dll", b"x")]);
        let tier = ServiceTier::new(Platform(zip.clone()), &t.path().join("c"), build(), true);
        let e = major_of_tier(&tier).unwrap_err();
        assert!(
            e.why
                .contains("has no Microsoft.Dynamics.Nav.Server.runtimeconfig.json")
                && !e.unavailable,
            "{e:?}"
        );
        let off = ServiceTier::new(Platform(zip), &t.path().join("d"), build(), false);
        let e = major_of_tier(&off).unwrap_err();
        assert!(e.why.contains("downloading is off") && e.unavailable, "{e:?}");
        assert_eq!(major_in_dir(t.path()), None);
    }

    /// Review round 1 of PR 12748: a damaged cached index is not a build that cannot be had, and bytes that were read
    /// answer also when the cache cannot take them.
    #[test]
    fn a_damaged_cache_is_an_error_and_an_unwritable_one_still_answers() {
        let t = tempfile::tempdir().unwrap();
        let cfg = config("10.0.0");
        let zip = platform(t.path(), &[(SERVER_RUNTIME_CONFIG, cfg.as_bytes())]);
        let damaged = t.path().join("damaged");
        Store::new(&damaged)
            .build(&build())
            .save_tail("u", 7, b"garbage")
            .unwrap();
        let e = major_of_tier(&ServiceTier::new(Platform(zip.clone()), &damaged, build(), true)).unwrap_err();
        assert!(!e.unavailable, "{e:?}");
        // The cache root is a file: nothing can be written below it.
        let unwritable = t.path().join("file");
        std::fs::write(&unwritable, b"").unwrap();
        assert_eq!(
            major_of_tier(&ServiceTier::new(Platform(zip), &unwritable, build(), true)),
            Ok(10)
        );
    }
}
