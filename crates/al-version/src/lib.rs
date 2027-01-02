//! BC versions and the run target (ADR-015).
//!
//! A leaf crate: no dependencies, no OS access (ADR-006). Everything that
//! depends on the Business Central version is a function of a [`Target`].
//!
//! `BcVersion::resolved_to` makes the target the build the Microsoft apps came from (minor and build
//! string; both CLIs call it, al-runner issue 8209). Entry points: `VersionError`, `BcVersion`,
//! `Runtime`, `Target`.

mod awaited;
mod choose;
mod gates;
mod inherit;
mod other_company;
mod symbols;
pub use awaited::{
    BulkWrite, analysisviews_is_a_section, api_obsolete_pending_measured, app_logo_jpeg_sizes_measured,
    bulk_commit_ends_cached_row, control_expr_arithmetic_visible_reads, failed_session_no_record_error_measured,
    failed_session_rollback_measured, fieldref_media_variant_evaluate_error, http_handler_response_measured,
    journal_temp_part_reads_after_refresh, list_new_line_next_stays_on_left_row, long_object_caption_is_whole,
    media_image_mime_validated, member_text_into_option_evaluate_error, page_save_values_function_measured,
    permission_set_relations_ignore_app_id, prompt_allow_connection_error,
    recordref_rename_text_into_integer_evaluates, request_page_extension_current_record,
    runner_function_next_kept_measured, runner_function_no_commit_measured, runner_function_range_commit_measured,
    runner_function_storage_measured, section_order_al0926, system_table_reads_measured,
    temporary_table_blob_line_breaks_measured, to_base64_leaves_dotnet_in_place, try_used_run_keeps_held_mark,
    visible_names_row_field_reads_yes, web_service_client_type_measured, web_service_session_measured,
    xrec_clear_in_cursor_row_goes_on, xrec_leading_params_measured,
};
pub use choose::{AppVersions, Chosen, TargetError, choose_target};
pub use gates::{
    Evidence, FeatureKeyRows, Gate, dev_endpoint_answers_unhandled_ui, feature_key_rows,
    getfield_finds_extension_fields, has as gate_on, host_move_refills_emptied_part, host_move_rereads_written_part,
    other_record_option_member_names_confirmed, other_table_slots_strict, platform_table_scopes_known,
    report_column_operator_error_wrapped, system_id_filter_after_stored_fields, test_runner_root_scope,
};
pub use inherit::{Key, Resolved, Source, Span, resolve, resolve_for};
pub use other_company::{OtherCompanyTables, other_company_tables};
pub use symbols::{ReleasedMinors, corpus_symbols, corpus_symbols_major};

use std::fmt;

/// The oldest BC major the runtime emulates (ADR-015: nothing older than 27).
pub const MIN_BC_MAJOR: u16 = 27;

/// Runtime major minus BC major (ADR-015 2.0): BC 27 is runtime 16.0.
const RUNTIME_OFFSET: u16 = 11;

#[derive(Debug, Clone, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum VersionError {
    Empty,
    BadPart(String),
    TooManyParts(String),
}

impl fmt::Display for VersionError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            VersionError::Empty => write!(f, "empty version"),
            VersionError::BadPart(s) => write!(f, "`{s}` is not a version number"),
            VersionError::TooManyParts(s) => write!(f, "`{s}` has too many parts"),
        }
    }
}

impl std::error::Error for VersionError {}

/// A Business Central server version. Compared by `(major, minor)`; the build
/// string is for reports only.
#[derive(Debug, Clone)]
pub struct BcVersion {
    pub major: u16,
    pub minor: u16,
    pub build: Option<String>,
}

/// An app runtime version (app.json `runtime`).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Runtime {
    pub major: u16,
    pub minor: u16,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Target {
    pub bc: BcVersion,
    pub runtime: Runtime,
    /// The `runtime` each app under test declares in its app.json, by app id (lower case), where it is below
    /// `runtime`: the builtins such an app may call are those of its own runtime (the AL compiler gives AL0666 for
    /// the others; al-runner issue 5573). Empty: every app sees `runtime`. Dependency apps are never listed.
    pub app_runtimes: Vec<(String, Runtime)>,
}

impl BcVersion {
    pub fn new(major: u16, minor: u16) -> Self {
        BcVersion {
            major,
            minor,
            build: None,
        }
    }

    /// `29`, `29.0`, `27.5` or a full build such as `29.0.54011.55816`.
    pub fn parse(s: &str) -> Result<Self, VersionError> {
        let parts = numbers(s, 4)?;
        let build = (parts.len() > 2).then(|| s.trim().to_string());
        Ok(BcVersion {
            major: parts[0],
            minor: parts.get(1).copied().unwrap_or(0),
            build,
        })
    }

    /// The run's version once the Microsoft apps were found: `build` is that build (`29.1.57326.58275`). The minor follows
    /// it, so a major-only `--bc-version 29` on a 29.1 build is the target `29.1` names (al-runner issue 8209). A build of
    /// another major is an error: the run would answer from the lists of a major the apps do not come from (al-runner
    /// issue 8243).
    pub fn resolved_to(&mut self, build: &str) -> Result<(), String> {
        if let Ok(b) = BcVersion::parse(build) {
            if b.major != self.major {
                return Err(format!(
                    "the Microsoft apps come from build {build} (BC {}), but the run targets BC {}; name the build to run on with --bc-version",
                    b.major, self.major
                ));
            }
            self.minor = b.minor;
        }
        self.build = Some(build.to_string());
        Ok(())
    }

    /// True when `prefix` (`27`, `27.5`) is a whole-segment prefix of this
    /// version: `27.5` matches `27.5.46862.1` but not `27.50`.
    pub fn matches_prefix(&self, prefix: &str) -> bool {
        let Ok(want) = numbers(prefix, 4) else {
            return false;
        };
        let have: Vec<u16> = match &self.build {
            Some(b) => match numbers(b, 4) {
                Ok(v) => v,
                Err(_) => return false,
            },
            None => vec![self.major, self.minor],
        };
        want.len() <= have.len() && have[..want.len()] == want[..]
    }
}

impl PartialEq for BcVersion {
    fn eq(&self, other: &Self) -> bool {
        (self.major, self.minor) == (other.major, other.minor)
    }
}
impl Eq for BcVersion {}
impl PartialOrd for BcVersion {
    fn partial_cmp(&self, other: &Self) -> Option<std::cmp::Ordering> {
        Some(self.cmp(other))
    }
}
impl Ord for BcVersion {
    fn cmp(&self, other: &Self) -> std::cmp::Ordering {
        (self.major, self.minor).cmp(&(other.major, other.minor))
    }
}

impl fmt::Display for BcVersion {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match &self.build {
            Some(b) => write!(f, "{b}"),
            None => write!(f, "{}.{}", self.major, self.minor),
        }
    }
}

impl Runtime {
    /// The runtime that ships with a BC major (BC 27 is 16.0).
    pub fn for_bc(major: u16) -> Runtime {
        Runtime {
            major: major.saturating_sub(RUNTIME_OFFSET),
            minor: 0,
        }
    }

    /// The newest runtime the real service tier of a BC major publishes. It is higher than `for_bc`
    /// for the majors the corpus has probed: BC 27.5 accepts up to 16.1 and BC 28.5 up to 17.1
    /// (corpus run 39110861115, refusals in run 39108859837); BC 29.0 accepts 18.0 (same runs).
    /// A major not probed yet gets `for_bc`.
    pub fn max_for_bc(major: u16) -> Runtime {
        match major {
            27 => Runtime { major: 16, minor: 1 },
            28 => Runtime { major: 17, minor: 1 },
            _ => Runtime::for_bc(major),
        }
    }

    /// The lowest runtime the runtime supports (BC 27's).
    pub fn floor() -> Runtime {
        Runtime::for_bc(MIN_BC_MAJOR)
    }

    pub fn parse(s: &str) -> Result<Runtime, VersionError> {
        let parts = numbers(s, 2)?;
        Ok(Runtime {
            major: parts[0],
            minor: parts.get(1).copied().unwrap_or(0),
        })
    }
}

impl fmt::Display for Runtime {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}.{}", self.major, self.minor)
    }
}

impl Target {
    /// The target for a BC version with the runtime that ships with it.
    pub fn for_bc(bc: BcVersion) -> Target {
        let runtime = Runtime::for_bc(bc.major);
        Target {
            bc,
            runtime,
            app_runtimes: Vec::new(),
        }
    }

    pub fn with_runtime(self, runtime: Runtime) -> Target {
        Target { runtime, ..self }
    }
}

/// Dot-separated decimal parts, at most `max` of them.
fn numbers(s: &str, max: usize) -> Result<Vec<u16>, VersionError> {
    let s = s.trim();
    if s.is_empty() {
        return Err(VersionError::Empty);
    }
    let parts: Vec<&str> = s.split('.').collect();
    if parts.len() > max {
        return Err(VersionError::TooManyParts(s.to_string()));
    }
    // A build counter can exceed u16 (`29.0.54011.55816`); only major and minor must fit.
    parts
        .iter()
        .enumerate()
        .map(|(i, p)| {
            if p.is_empty() || !p.bytes().all(|b| b.is_ascii_digit()) {
                return Err(VersionError::BadPart(p.to_string()));
            }
            match p.parse::<u16>() {
                Ok(n) => Ok(n),
                Err(_) if i >= 2 => Ok(u16::MAX),
                Err(_) => Err(VersionError::BadPart(p.to_string())),
            }
        })
        .collect()
}

/// The `Microsoft.NETCore.App` major the service tier of BC `major` runs on, measured on the platform artifacts
/// (`TargetFrameworkAttribute` of the service-tier assemblies; `"tfm"` of `Microsoft.Dynamics.Nav.Server.runtimeconfig.json`
/// where the artifact has it): 27.5.46862.48827 and 28.1.49838.50621 target `net8.0`; 29.0.54011.56307's
/// `Microsoft.Dynamics.Nav.OpenXml.dll` and `System.Drawing.Common.dll` target `.NETCoreApp,Version=v10.0` and reference
/// `System.Runtime 10.0.0.0` (al-runner issues 6924 and 5590). A newer major than the table knows gets the newest major
/// it names: the .NET helper then says which assembly did not load, and the table gets its row. Used only by a run with no
/// service tier to ask: BC 27 and 28 builds published from 2026-11-17 run on .NET 10, which their service tier's runtime
/// configuration says (`al_deps::service_runtime`).
pub fn dotnet_major_for_bc(major: u16) -> u32 {
    match major {
        ..=28 => 8,
        _ => 10,
    }
}

/// The builds whose service-tier runtime configuration was measured on the artifact feed (2026-11-17, 2026-12-31), with
/// the `Microsoft.NETCore.App` major it names. On 2026-12-31 every build line (third number) of BC 27 and 28 on the feed
/// was read at its lowest and highest platform build: both builds of a line name the same major. Publication order does
/// not decide: the original 27 and 28 lines run on .NET 8 up to platform build 60647, the lines 54819 to 54985 on .NET
/// 10 from 58304. A test of `al-test-cli` requires every `bc_build` of `oracle/oracle.toml` here, with the major the
/// corpus sidecar's table gives its BC major (the corpus sidecar asks no service tier).
pub const MEASURED_SERVICE_RUNTIMES: &[(&str, u32)] = &[
    ("26.5.38752.58303", 8),
    ("26.5.38752.59041", 8),
    ("27.0.38460.55623", 8),
    ("27.0.38460.58964", 8),
    ("27.1.41698.55654", 8),
    ("27.1.41698.60642", 8),
    ("27.2.42879.55655", 8),
    ("27.2.42879.60414", 8),
    ("27.3.44313.55626", 8),
    ("27.3.44313.59033", 8),
    ("27.4.45366.55625", 8),
    ("27.4.45366.59037", 8),
    ("27.5.46862.55628", 8),
    ("27.5.46862.56249", 8),
    ("27.5.46862.58057", 8),
    ("27.5.46862.58294", 8),
    ("27.5.46862.60643", 8),
    ("28.0.46665.55698", 8),
    ("28.0.46665.58959", 8),
    ("28.1.49838.55703", 8),
    ("28.1.49838.60644", 8),
    ("28.2.50931.55702", 8),
    ("28.2.50931.59291", 8),
    ("28.3.52162.55707", 8),
    ("28.3.52162.59290", 8),
    ("28.4.53241.55685", 8),
    ("28.4.53241.59289", 8),
    ("28.5.54151.55686", 8),
    ("28.5.54151.56267", 8),
    ("28.5.54151.58194", 8),
    ("28.5.54151.60647", 8),
    ("27.0.54905.58351", 10),
    ("27.0.54905.58972", 10),
    ("27.1.54911.58345", 10),
    ("27.1.54911.60654", 10),
    ("27.2.54900.58350", 10),
    ("27.2.54900.60396", 10),
    ("27.3.54912.58343", 10),
    ("27.3.54912.59045", 10),
    ("27.4.54901.58346", 10),
    ("27.4.54901.59046", 10),
    ("27.5.54899.58349", 10),
    ("27.5.54899.60656", 10),
    ("28.0.54819.58342", 10),
    ("28.0.54819.60646", 10),
    ("28.1.54985.58304", 10),
    ("28.1.54985.60624", 10),
    ("28.2.54975.58344", 10),
    ("28.2.54975.60648", 10),
    ("28.3.54977.58352", 10),
    ("28.3.54977.60645", 10),
    ("28.4.54974.58353", 10),
    ("28.4.54974.60652", 10),
    ("28.5.54976.58348", 10),
    ("28.5.54976.60623", 10),
    ("29.0.54011.56262", 10),
    ("29.0.54011.58356", 10),
];

/// A build's four numbers, as the artifact feed names it.
pub type BuildNumbers = [u32; 4];

/// The .NET major for `build`, whose own runtime configuration cannot be read (al-runner issue 12727): the value of a
/// known build (`on_disk`, the extracted and cached ones, and [`MEASURED_SERVICE_RUNTIMES`]) of the same build line
/// (major and third number), else of the same major, else of any, picked by [`resolve`] in the order major, line,
/// platform build. The minor does not count: the line decides the .NET version. The second value is the build it was
/// taken from, and the source says whether that build is `build` itself (measured) or another one (inherited: the pass
/// is flagged).
pub fn nearest_service_runtime(build: BuildNumbers, on_disk: &[(BuildNumbers, u32)]) -> Resolved<(u32, BuildNumbers)> {
    let measured = MEASURED_SERVICE_RUNTIMES.iter().filter_map(|(b, net)| {
        let mut parts = b.split('.').map(|p| p.parse().ok());
        Some(([parts.next()??, parts.next()??, parts.next()??, parts.next()??], *net))
    });
    let mut known: Vec<(BuildNumbers, u32)> = on_disk.iter().copied().chain(measured).collect();
    // Stable: a build both on disk and measured keeps the disk's answer.
    let order = |[major, minor, line, platform]: BuildNumbers| [major, line, platform, minor];
    known.sort_by_key(|k| order(k.0));
    known.dedup_by_key(|k| k.0);
    let same = |matches: &dyn Fn(BuildNumbers) -> bool| {
        let near: Vec<_> = known.iter().filter(|k| matches(k.0)).copied().collect();
        (!near.is_empty()).then_some(near)
    };
    let near = same(&|b| (b[0], b[2]) == (build[0], build[2]))
        .or_else(|| same(&|b| b[0] == build[0]))
        .unwrap_or_else(|| known.clone());
    // `Key` holds one build number and an artifact build has two, so each is keyed by its place among `near`: the known
    // ones odd, `build` itself on its own place or between its neighbors.
    let major = |b: BuildNumbers| u16::try_from(b[0]).unwrap_or(u16::MAX);
    let table: Vec<(Span, (u32, BuildNumbers))> = (0..)
        .zip(&near)
        .map(|(i, &(b, net))| (Span::build(major(b), 0, 2 * i + 1), (net, b)))
        .collect();
    let below = near.iter().take_while(|k| order(k.0) < order(build)).count() as u32;
    let own = near.iter().any(|k| k.0 == build);
    resolve(&table, Key::new(major(build), 0, 2 * below + u32::from(own)))
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Al-runner issue 12727: the known build whose .NET version a build without a readable one takes.
    #[test]
    fn a_build_without_a_runtime_configuration_takes_the_nearest_known_build() {
        let of = |build, on_disk: &[(BuildNumbers, u32)]| {
            let r = nearest_service_runtime(build, on_disk);
            (r.value.0, r.value.1, r.source.is_inherited())
        };
        // The same build line (third number) first, by platform build: the nearest at or below, else the oldest.
        let disk = [([29, 1, 100, 1], 8), ([29, 1, 100, 3], 10), ([29, 2, 90, 9], 8)];
        assert_eq!(of([29, 1, 100, 2], &disk), (8, [29, 1, 100, 1], true));
        assert_eq!(of([29, 1, 100, 9], &disk), (10, [29, 1, 100, 3], true));
        assert_eq!(of([29, 1, 100, 0], &disk), (8, [29, 1, 100, 1], true));
        // No build of the line: the nearest line of the major at or below, whatever the minor and the platform build.
        let disk = [([31, 1, 100, 900], 8), ([31, 0, 300, 10], 10)];
        assert_eq!(of([31, 2, 200, 950], &disk), (8, [31, 1, 100, 900], true));
        assert_eq!(of([31, 0, 400, 1], &disk), (10, [31, 0, 300, 10], true));
        assert_eq!(of([31, 4, 50, 950], &disk), (8, [31, 1, 100, 900], true));
        // The reporter's build, and builds Microsoft may withdraw: the original lines stay on .NET 8, also when published
        // after the .NET 10 lines (platform 58348 and later).
        for build in [
            [28, 0, 46665, 47126],
            [27, 0, 38000, 40000],
            [27, 4, 45366, 40000],
            [28, 2, 50931, 59000],
        ] {
            assert_eq!(of(build, &[]).0, 8, "{build:?}");
        }
        assert_eq!(of([28, 2, 54975, 59000], &[]).0, 10);
        // A line the feed never had takes the nearest line number below it.
        assert_eq!(of([27, 6, 50000, 61000], &[]).0, 8);
        assert_eq!(of([28, 6, 55000, 61000], &[]).0, 10);
        assert_eq!(of([29, 1, 57326, 59368], &[]), (10, [29, 0, 54011, 58356], true));
        // No build of the major: the newest known below it.
        assert_eq!(of([30, 0, 1, 1], &[]), (10, [29, 0, 54011, 58356], true));
        // The build itself, measured or on disk, is not inherited.
        assert_eq!(of([28, 5, 54151, 56267], &[]), (8, [28, 5, 54151, 56267], false));
    }

    fn bc(s: &str) -> BcVersion {
        BcVersion::parse(s).unwrap()
    }

    // al-runner issue 8209: `--bc-version 29`, `29.1` and the full build pick the same 29.1 build, so the target is that
    // build however it was named. With no platform build known the Feature Key rows of 29.0 are inherited in all
    // three (the 29.1 list follows the platform build, `feature_key_rows`).
    #[test]
    fn the_target_follows_the_build_the_microsoft_apps_come_from() {
        let build = "29.1.57326.58275";
        for asked in ["29", "29.1", build] {
            let mut t = Target::for_bc(bc(asked));
            t.bc.resolved_to(build).unwrap();
            assert_eq!(
                (t.bc.major, t.bc.minor, t.bc.to_string()),
                (29, 1, build.to_string()),
                "{asked}"
            );
            assert_eq!(feature_key_rows(Some(&t), None).value, FeatureKeyRows::Bc29, "{asked}");
        }
        // Neighbor: a 29.0 build keeps main's 29.0 rows.
        let mut t = Target::for_bc(bc("29"));
        t.bc.resolved_to("29.0.54011.56262").unwrap();
        assert_eq!(feature_key_rows(Some(&t), None).value, FeatureKeyRows::Bc29);
    }

    // al-runner issue 8243: Microsoft apps of another major than the target's stop the run with both versions named, so
    // no reader of the minor answers from the list of a major the apps do not come from.
    #[test]
    fn a_build_of_another_major_is_an_error_that_names_both() {
        let mut t = Target::for_bc(bc("28"));
        let e = t.bc.resolved_to("27.5.46862.58057").unwrap_err();
        assert!(e.contains("27.5.46862.58057") && e.contains("BC 28"), "{e}");
        // Neighbor: a build of the same major still sets the minor.
        let mut t = Target::for_bc(bc("28"));
        t.bc.resolved_to("28.5.54151.58194").unwrap();
        assert_eq!((t.bc.major, t.bc.minor), (28, 5));
    }

    #[test]
    fn runtime_is_bc_major_minus_eleven() {
        assert_eq!(Runtime::for_bc(27), Runtime { major: 16, minor: 0 });
        assert_eq!(Runtime::for_bc(28), Runtime { major: 17, minor: 0 });
        assert_eq!(Runtime::for_bc(29), Runtime { major: 18, minor: 0 });
        assert_eq!(Runtime::floor(), Runtime::for_bc(27));
    }

    #[test]
    fn parses_major_minor_and_full_build() {
        assert_eq!((bc("29").major, bc("29").minor), (29, 0));
        assert_eq!((bc("27.5").major, bc("27.5").minor), (27, 5));
        let full = bc("29.0.54011.55816");
        assert_eq!((full.major, full.minor), (29, 0));
        assert_eq!(full.build.as_deref(), Some("29.0.54011.55816"));
        assert_eq!(bc("27.5").build, None);
    }

    #[test]
    fn rejects_garbage() {
        assert_eq!(BcVersion::parse(""), Err(VersionError::Empty));
        assert!(matches!(BcVersion::parse("x.1"), Err(VersionError::BadPart(_))));
        assert!(matches!(BcVersion::parse("27..1"), Err(VersionError::BadPart(_))));
        assert!(matches!(
            BcVersion::parse("1.2.3.4.5"),
            Err(VersionError::TooManyParts(_))
        ));
    }

    #[test]
    fn compares_by_major_and_minor_only() {
        assert!(bc("28.5") > bc("28.0"));
        assert!(bc("29") > bc("28.5"));
        assert_eq!(bc("29.0.1.2"), bc("29.0"));
        assert!(bc("27.10") > bc("27.5"));
    }

    #[test]
    fn prefix_matches_whole_segments() {
        let v = bc("27.5.46862.53931");
        assert!(v.matches_prefix("27"));
        assert!(v.matches_prefix("27.5"));
        assert!(v.matches_prefix("27.5.46862"));
        assert!(!v.matches_prefix("27.50"));
        assert!(!v.matches_prefix("2"));
        assert!(!v.matches_prefix("28"));
        assert!(bc("27.50").matches_prefix("27.50"));
    }

    #[test]
    fn parses_runtime() {
        assert_eq!(Runtime::parse("16.0"), Ok(Runtime { major: 16, minor: 0 }));
        assert_eq!(Runtime::parse("17"), Ok(Runtime { major: 17, minor: 0 }));
        assert!(Runtime::parse("a.b").is_err());
        assert!(Runtime::parse("1.2.3").is_err());
        assert!(Runtime { major: 17, minor: 0 } > Runtime { major: 16, minor: 9 });
    }

    #[test]
    fn target_takes_the_runtime_of_its_bc_major() {
        let t = Target::for_bc(bc("29.0"));
        assert_eq!(t.runtime, Runtime { major: 18, minor: 0 });
        let t = t.with_runtime(Runtime { major: 16, minor: 0 });
        assert_eq!(t.bc.major, 29);
        assert_eq!(t.runtime.major, 16);
    }

    #[test]
    fn bc_27_and_28_run_on_net8_and_bc_29_on_net10() {
        assert_eq!(dotnet_major_for_bc(27), 8);
        assert_eq!(dotnet_major_for_bc(28), 8);
        assert_eq!(dotnet_major_for_bc(29), 10);
        assert_eq!(dotnet_major_for_bc(30), 10);
    }
}
