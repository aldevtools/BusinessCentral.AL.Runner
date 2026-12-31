//! `oracle/oracle.toml`: the corpus pin and one `[[version]]` table per BC major
//! (ADR-015 3.5).
//!
//! oracle/oracle.toml: versions, suites, corpus pin. Entry points: `OracleFile`, `VersionEntry`,
//! `SuiteEntry`.

use al_version::BcVersion;

#[derive(Clone, Debug, serde::Deserialize)]
pub struct OracleFile {
    pub corpus_repo: String,
    /// `corpus_app`: the corpus main app, or a list of them; read it through [`OracleFile::main_apps`].
    #[serde(rename = "corpus_app", deserialize_with = "one_or_list")]
    main_apps: Vec<String>,
    pub corpus_commit: String,
    /// The companies of the oracle's database (ADR-046 decision 2 and amendment 1, A6): the corpus run declares them as
    /// `--companies` does. Absent: one company.
    pub companies: Option<CompaniesValue>,
    /// Every released BC minor from 27.0 (`"29.1"`), copied by `tools/corpus_bump.sh` from the corpus results manifest
    /// (ADR-078 point 3); the corpus preprocessor symbols follow from it (`al_version::corpus_symbols`). Absent: the
    /// pinned corpus records no list, and its CI defines the major symbols only.
    pub released_minors: Option<Vec<String>>,
    #[serde(rename = "version")]
    pub versions: Vec<VersionEntry>,
}

/// A string is a list with one entry.
fn one_or_list<'de, D: serde::Deserializer<'de>>(d: D) -> Result<Vec<String>, D::Error> {
    #[derive(serde::Deserialize)]
    #[serde(untagged)]
    enum Form {
        One(String),
        List(Vec<String>),
    }
    Ok(match <Form as serde::Deserialize>::deserialize(d)? {
        Form::One(app) => vec![app],
        Form::List(apps) => apps,
    })
}

/// `companies` in `oracle.toml`: a list of names, the session company first, or `"all"`.
#[derive(Debug, Clone, PartialEq, Eq, serde::Deserialize)]
#[serde(untagged)]
pub enum CompaniesValue {
    Names(Vec<String>),
    Word(String),
}

impl CompaniesValue {
    /// The setting it stands for; a word other than `all`, an empty list or a name given twice is an error.
    pub fn companies(&self) -> Result<al_host::Companies, String> {
        match self {
            CompaniesValue::Word(w) if w == "all" => Ok(al_host::Companies::All),
            CompaniesValue::Word(w) => Err(format!("companies = \"{w}\": a list of names or \"all\"")),
            CompaniesValue::Names(n) if n.is_empty() => Err("companies = []: name at least the session company".into()),
            CompaniesValue::Names(n) => al_host::Companies::parse(&n.join(",")).map_err(|e| format!("companies: {e}")),
        }
    }
}

#[derive(Debug, Clone, serde::Deserialize)]
pub struct VersionEntry {
    pub major: u16,
    /// The corpus CI leg the oracle came from (the newest minor of the major).
    pub bc_version: String,
    /// The corpus commit this oracle was recorded for, when it is older than the pin. Absent
    /// means the pin. Accepted only when the corpus diff since then adds files and changes none
    /// (`pin::check`, ADR-007).
    pub corpus_commit: Option<String>,
    /// The full build, once the corpus records it.
    pub bc_build: Option<String>,
    /// The companies of this major's database, when they differ from the top-level `companies`.
    pub companies: Option<CompaniesValue>,
    pub workflow_run: Option<u64>,
    pub artifact_id: Option<u64>,
    /// The `runtime` the corpus apps were compiled and published with on this leg. The apps in the
    /// corpus declare the newest runtime; the CI patches it per leg to the newest the service tier
    /// accepts (27.5: 16.1, 28.5: 17.1, 29.0: 18.0, corpus run 39110861115). The corpus job compiles with this
    /// value, so what the runtime sees is what real BC ran. Absent: the app.json's own runtime.
    pub app_runtime: Option<String>,
    /// JUnit path, relative to the directory of `oracle.toml`.
    pub junit: String,
    /// Ratchet path, relative to the repository root.
    pub baseline: String,
    /// The other test apps the corpus holds (`[[version.suite]]`): each has its own oracle file,
    /// ratchet and report line. The main corpus app is the version's own `junit` and `baseline`.
    #[serde(default, rename = "suite")]
    pub suites: Vec<SuiteEntry>,
}

/// How an oracle file is written.
#[derive(Debug, Clone, Copy, PartialEq, Eq, serde::Deserialize, Default)]
#[serde(rename_all = "lowercase")]
pub enum OracleFormat {
    /// The corpus CI's JUnit (Linux legs).
    #[default]
    Junit,
    /// BcContainerHelper's XUnit (the Windows nightly).
    Xunit,
}

impl OracleFormat {
    /// The test driver the oracle was recorded with (ADR-074, owner decision 2026-11-12): the corpus Linux legs write
    /// JUnit through bc-linux's runner, the Windows nightly writes XUnit through BcContainerHelper's
    /// `Run-TestsInBcContainer` (corpus `.github/workflows/nightly-windows.yml`, the isolation-probe step).
    pub fn driver(self) -> crate::runtime::TestDriver {
        match self {
            OracleFormat::Junit => crate::runtime::TestDriver::BcLinux,
            OracleFormat::Xunit => crate::runtime::TestDriver::BcContainerHelper,
        }
    }
}

/// A test app beyond the main corpus app, with the real-BC run that is its oracle.
#[derive(Debug, Clone, serde::Deserialize)]
pub struct SuiteEntry {
    /// The report name and the suffix of its output files; unique within a version.
    pub name: String,
    /// The app folder, relative to the repository root.
    pub app: String,
    /// Oracle path, relative to the directory of `oracle.toml`.
    pub oracle: String,
    /// The oracle's format, which also names the test driver it was recorded with ([`OracleFormat::driver`]). Absent:
    /// JUnit; an oracle whose document is the other format is an error when it is read (`oracle::OracleError::WrongFormat`),
    /// so a missing `format` never runs an XUnit oracle's suite under the bc-linux driver.
    #[serde(default)]
    pub format: OracleFormat,
    /// The test runner codeunit of the app the real run used (`-testRunnerCodeunitId`). Its
    /// `TestIsolation` property is how this suite is run. Absent: Microsoft's `Test Runner - Isol.
    /// Codeunit`, as for the main app.
    pub runner: Option<u32>,
    /// The BC build the oracle came from, when it is not the version's own leg (the isolation
    /// probe only runs in the Windows nightly).
    pub bc_version: Option<String>,
    /// The corpus commit of the oracle run, when it is older than the version's. Accepted only
    /// like `VersionEntry::corpus_commit` (ADR-007).
    pub corpus_commit: Option<String>,
    pub workflow_run: Option<u64>,
    pub artifact_id: Option<u64>,
    /// Ratchet path, relative to the repository root.
    pub baseline: String,
    /// The apps the corpus CI installs for this suite although no test app declares them (corpus
    /// `.github/workflows/ci.yml`, `extra_apps` of the job that runs the suite). They change what AL code sees (the
    /// test runner runs codeunits of Tests-TestLibraries around every test, `al-testrun` `runner_reset.rs`), so a
    /// suite that names any runs in an environment of its own: its own compile and run, with these apps loaded like
    /// declared dependencies, and without the main app's tests.
    #[serde(default)]
    pub extra_apps: Vec<ExtraApp>,
    /// Corpus app folders (relative to the repository root) the corpus CI publishes in the job of this suite only
    /// (corpus `.github/workflows/ci.yml`, `app_dirs` of that job: `tests/al-language-xhandler-*`, the cross-app
    /// default test handler fixtures). A pass publishes what the CI job of its suite lists (`job_order`), so a
    /// folder here that the job does not list is not published; without a job they are published in this suite's pass, in the
    /// order given here. No other pass gets them: a default handler of an installed app runs for the test codeunits of other
    /// apps.
    #[serde(default)]
    pub extra_dirs: Vec<String>,
    /// Service-tier settings the corpus CI sets for the job of this suite only, as `Name=value` (corpus
    /// `.github/workflows/ci.yml`, `server_settings` of that job). A suite with any runs in a pass of its own (each setting
    /// is per service tier); [`SuiteEntry::settings`] reads them, and a setting the runner does not know is an error.
    #[serde(default)]
    pub server_settings: Vec<String>,
    /// The job that recorded this suite's oracle published its app and no other corpus app (corpus
    /// `.github/workflows/nightly-windows.yml`, job `isolation-probe`, corpus PR 2034): the suite runs in a pass of its
    /// own that loads this suite's app only, without the main app and the other corpus apps (`pass.rs` `passes`).
    #[serde(default)]
    pub alone: bool,
    /// The corpus CI installs this suite's app in the job of this suite only (corpus `.github/workflows/ci.yml`, job
    /// `test-install-session`), and the app subscribes to events of every session of its environment (Company Triggers
    /// OnCompanyOpen, corpus tests/al-language-install-session/IsInstallSession.al:82): the suite runs in a pass of its own,
    /// shared with no other suite, with the main app loaded and without the main app's tests (`pass.rs` `passes`).
    #[serde(default)]
    pub own_environment: bool,
    /// Test files of this suite's app (path suffixes) whose cases the report does not compare with the oracle: the file
    /// says in its header that its tests fail on purpose and assert nothing (their failure text carries readings), and that
    /// they only share the id range of the suite's fixture (corpus tests/al-language-isolation-probe/src/DiscoveryOnRunProbe.al:1-17).
    /// Read once, where the suite's oracle is loaded (`main.rs`, `Selection::without`).
    #[serde(default)]
    pub readings_only_files: Vec<String>,
}

/// The service-tier settings of a suite's job ([`SuiteEntry::server_settings`]) the runner knows how to follow.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct ServerSettings {
    /// `DisableWriteInsideTryFunctions=false` (the job "BC TryWrites"): writes inside a TryFunction whose result is used
    /// run, as `--allow-write-in-try-functions` does (al-runner issue 7143).
    pub allow_write_in_try_functions: bool,
    /// PublicWebBaseUrl, PublicWinBaseUrl, PublicSOAPBaseUrl and PublicODataBaseUrl (the job "BC HttpsUrls", corpus PR 2113):
    /// all four or none, as written.
    pub public_base_urls: Option<al_host::PublicBaseUrls>,
}

impl SuiteEntry {
    /// What [`SuiteEntry::server_settings`] asks for; an unknown setting or value is an error.
    pub fn settings(&self) -> Result<ServerSettings, String> {
        let mut out = ServerSettings::default();
        let mut public: [Option<String>; 4] = Default::default();
        for s in &self.server_settings {
            let (name, value) = s
                .split_once('=')
                .ok_or_else(|| format!("suite {}: server setting `{s}` is not Name=value", self.name))?;
            match (name.trim(), value.trim().to_ascii_lowercase().as_str()) {
                ("DisableWriteInsideTryFunctions", "false") => out.allow_write_in_try_functions = true,
                ("DisableWriteInsideTryFunctions", "true") => out.allow_write_in_try_functions = false,
                _ => {
                    let slot = [
                        "PublicWebBaseUrl",
                        "PublicWinBaseUrl",
                        "PublicSOAPBaseUrl",
                        "PublicODataBaseUrl",
                    ]
                    .iter()
                    .position(|n| *n == name.trim());
                    let Some(slot) = slot else {
                        return Err(format!(
                            "suite {}: server setting `{s}` is not one the runner follows (only DisableWriteInsideTryFunctions and the four Public...BaseUrl settings)",
                            self.name
                        ));
                    };
                    public[slot] = Some(value.trim().to_string());
                }
            }
        }
        out.public_base_urls = match public {
            [None, None, None, None] => None,
            [Some(web), Some(win), Some(soap), Some(odata)] => Some(al_host::PublicBaseUrls { web, win, soap, odata }),
            _ => {
                return Err(format!(
                    "suite {}: the settings PublicWebBaseUrl, PublicWinBaseUrl, PublicSOAPBaseUrl and PublicODataBaseUrl are followed together, all four or none",
                    self.name
                ));
            }
        };
        Ok(out)
    }
}

/// An app of `SuiteEntry::extra_apps`: the id it is found by, and its name for messages.
#[derive(Debug, Clone, PartialEq, Eq, serde::Deserialize)]
pub struct ExtraApp {
    pub id: String,
    pub name: String,
}

impl VersionEntry {
    /// The corpus commit this version's oracle belongs to.
    pub fn oracle_commit<'a>(&'a self, pin: &'a str) -> &'a str {
        self.corpus_commit.as_deref().unwrap_or(pin)
    }

    /// The app versions of the corpus app for this leg: its own, with `runtime` replaced by `app_runtime`.
    pub fn app_versions_for_leg(&self, mut app: al_version::AppVersions) -> Result<al_version::AppVersions, String> {
        if let Some(r) = &self.app_runtime {
            app.runtime = Some(
                al_version::Runtime::parse(r).map_err(|e| format!("version {}: app_runtime `{r}`: {e}", self.major))?,
            );
        }
        Ok(app)
    }

    /// The BC version of the oracle leg, with the build when it is known.
    pub fn bc(&self) -> BcVersion {
        let mut v = BcVersion::parse(&self.bc_version).unwrap_or_else(|_| BcVersion::new(self.major, 0));
        if let Some(b) = self.bc_build.as_deref().and_then(|b| BcVersion::parse(b).ok()) {
            v.build = b.build;
        }
        v
    }
}

impl OracleFile {
    /// The companies of `version`'s database: its own `companies`, else the top-level one, else one company.
    pub fn companies_of(&self, version: &VersionEntry) -> Result<al_host::Companies, String> {
        match version.companies.as_ref().or(self.companies.as_ref()) {
            Some(c) => c.companies(),
            None => Ok(al_host::Companies::One),
        }
    }

    /// The released minors the corpus symbols are computed from ([`OracleFile::released_minors`]).
    pub fn released(&self) -> al_version::ReleasedMinors {
        self.released_minors
            .as_deref()
            .map_or(al_version::ReleasedMinors::NotRecorded, |l| {
                al_version::ReleasedMinors::parse(l).expect("checked by OracleFile::parse")
            })
    }

    /// The corpus preprocessor symbols of `version`'s oracle leg (ADR-078 point 3).
    pub fn leg_symbols(&self, version: &VersionEntry) -> std::collections::BTreeSet<String> {
        al_version::corpus_symbols(&version.bc(), &self.released())
    }

    /// The corpus symbols of the oracle leg of each major, by major.
    pub fn legs_symbols(&self) -> std::collections::BTreeMap<u16, std::collections::BTreeSet<String>> {
        self.versions.iter().map(|v| (v.major, self.leg_symbols(v))).collect()
    }

    /// The folders of the corpus main apps, relative to the repository root; never empty. `main_apps::MainApps` owns
    /// what is done with them.
    pub fn main_apps(&self) -> &[String] {
        &self.main_apps
    }

    pub fn parse(text: &str) -> Result<OracleFile, String> {
        let f: OracleFile = toml::from_str(text).map_err(|e| e.to_string())?;
        if let Some(l) = &f.released_minors {
            al_version::ReleasedMinors::parse(l).map_err(|e| format!("released_minors: {e}"))?;
        }
        if let Some(c) = &f.companies {
            c.companies()?;
        }
        for v in &f.versions {
            if let Some(c) = &v.companies {
                c.companies().map_err(|e| format!("version {}: {e}", v.major))?;
            }
        }
        if f.main_apps.is_empty() {
            return Err("corpus_app = []: name at least one app".into());
        }
        if f.versions.is_empty() {
            return Err("no [[version]] table".into());
        }
        let mut seen = std::collections::BTreeSet::new();
        for v in &f.versions {
            let leg = BcVersion::parse(&v.bc_version)
                .map_err(|e| format!("version {}: bc_version `{}`: {e}", v.major, v.bc_version))?;
            if leg.major != v.major {
                return Err(format!("bc_version `{}` is not in major {}", v.bc_version, v.major));
            }
            if !seen.insert(v.major) {
                return Err(format!("major {} is listed twice", v.major));
            }
            let mut names = std::collections::BTreeSet::new();
            for suite in &v.suites {
                suite.settings().map_err(|e| format!("version {}: {e}", v.major))?;
                if !names.insert(suite.name.as_str()) {
                    return Err(format!("version {}: suite `{}` is listed twice", v.major, suite.name));
                }
            }
        }
        Ok(f)
    }

    /// The entry for `--bc-version PREFIX`, or the newest entry without a flag.
    pub fn select(&self, requested: Option<&str>) -> Result<&VersionEntry, String> {
        let Some(prefix) = requested else {
            return Ok(self
                .versions
                .iter()
                .max_by_key(|v| v.major)
                .expect("parse checks for a table"));
        };
        let wanted = BcVersion::parse(prefix).map_err(|e| format!("--bc-version `{prefix}`: {e}"))?;
        if wanted.major < al_version::MIN_BC_MAJOR {
            return Err(format!(
                "BC {prefix} is not supported: BC {} and later only",
                al_version::MIN_BC_MAJOR
            ));
        }
        self.versions
            .iter()
            .filter(|v| {
                // A full build names the leg of its major and minor, whatever build the oracle pins: running the corpus
                // on another build is how a newly published one is tried (`main.rs`).
                let leg = BcVersion::parse(&v.bc_version).unwrap_or_else(|_| BcVersion::new(v.major, 0));
                v.bc().matches_prefix(prefix)
                    || (wanted.build.is_some() && (leg.major, leg.minor) == (wanted.major, wanted.minor))
            })
            .max_by_key(|v| v.major)
            .ok_or_else(|| {
                let mut known: Vec<_> = self.versions.iter().map(|v| (v.major, v.bc().to_string())).collect();
                known.sort();
                let known: Vec<_> = known.into_iter().map(|(_, s)| s).collect();
                format!("no oracle for BC {prefix}; known versions: {}", known.join(", "))
            })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const TOML: &str = r#"
corpus_repo   = "corpus"
corpus_app    = "corpus/tests/al-language"
corpus_commit = "abc"

[[version]]
major = 27
bc_version = "27.5"
junit = "27/junit.xml"
baseline = "metrics/27/not-passing.txt"

[[version]]
major = 29
bc_version = "29.0"
bc_build = "29.0.54011.55816"
workflow_run = 1
artifact_id = 2
junit = "29/junit.xml"
baseline = "metrics/29/not-passing.txt"

[[version]]
major = 28
bc_version = "28.5"
junit = "28/junit.xml"
baseline = "metrics/28/not-passing.txt"
"#;

    fn file() -> OracleFile {
        OracleFile::parse(TOML).unwrap()
    }

    // ADR-046 decision 2: `companies` declares the companies of the oracle's database; a [[version]] table may override it.
    #[test]
    fn companies_are_one_by_default_a_list_or_all_and_a_version_may_override_them() {
        let f = file();
        assert_eq!(f.companies_of(&f.versions[0]).unwrap(), al_host::Companies::One);
        let t = format!("companies = [\"A\", \"B\"]\n{TOML}");
        let f = OracleFile::parse(&t).unwrap();
        assert_eq!(
            f.companies_of(&f.versions[0]).unwrap(),
            al_host::Companies::List(vec!["A".into(), "B".into()])
        );
        let t = format!(
            "companies = [\"A\"]\n{}",
            TOML.replacen("major = 28", "major = 28\ncompanies = \"all\"", 1)
        );
        let f = OracleFile::parse(&t).unwrap();
        let v28 = f.versions.iter().find(|v| v.major == 28).unwrap();
        assert_eq!(f.companies_of(v28).unwrap(), al_host::Companies::All);
        for bad in ["companies = \"some\"", "companies = []", "companies = [\"A\", \"A\"]"] {
            assert!(OracleFile::parse(&format!("{bad}\n{TOML}")).is_err(), "{bad}");
        }
    }

    #[test]
    fn a_version_lists_its_other_test_apps() {
        let t = format!(
            r#"{TOML}
[[version.suite]]
name = "onprem"
app = "corpus/tests/al-language-onprem"
oracle = "28/junit-onprem.xml"
baseline = "metrics/28/not-passing-onprem.txt"

[[version.suite]]
name = "isolation-function"
app = "corpus/tests/al-language-isolation-probe"
format = "xunit"
runner = 61300
bc_version = "28.4"
corpus_commit = "old"
oracle = "28/xunit-isolation-function.xml"
baseline = "metrics/28/not-passing-isolation-function.txt"
"#
        );
        let f = OracleFile::parse(&t).unwrap();
        // The suites belong to the last [[version]] table, which is major 28 in TOML.
        let v = f.versions.iter().find(|v| v.major == 28).unwrap();
        assert_eq!(v.suites.len(), 2);
        assert_eq!(v.suites[0].format, OracleFormat::Junit);
        assert_eq!(v.suites[0].runner, None);
        assert_eq!(v.suites[1].format, OracleFormat::Xunit);
        assert_eq!(v.suites[1].runner, Some(61300));
        assert_eq!(v.suites[1].corpus_commit.as_deref(), Some("old"));
        assert!(f.versions.iter().find(|v| v.major == 27).unwrap().suites.is_empty());
    }

    // The corpus CI publishes some corpus app folders in the job of one suite only (job test-testlibraries, `app_dirs`:
    // the cross-app default test handler fixtures): such a suite names them in `extra_dirs`.
    #[test]
    fn a_suite_names_the_corpus_folders_its_job_publishes() {
        let t = format!(
            r#"{TOML}
[[version.suite]]
name = "testlibraries"
app = "corpus/tests/al-language-testlibraries"
oracle = "28/junit-testlibraries.xml"
baseline = "metrics/28/not-passing-testlibraries.txt"
extra_dirs = ["corpus/tests/al-language-xhandler-lib", "corpus/tests/al-language-xhandler-a"]
"#
        );
        let f = OracleFile::parse(&t).unwrap();
        let v = f.versions.iter().find(|v| v.major == 28).unwrap();
        assert_eq!(
            v.suites[0].extra_dirs,
            [
                "corpus/tests/al-language-xhandler-lib",
                "corpus/tests/al-language-xhandler-a"
            ]
        );
    }

    // The corpus nightly job `isolation-probe` publishes the probe app only (corpus PR 2034): the suite says `alone`.
    #[test]
    fn a_suite_says_its_job_published_its_app_alone() {
        let t = format!(
            r#"{TOML}
[[version.suite]]
name = "isolation-function"
app = "corpus/tests/al-language-isolation-probe"
oracle = "28/xunit-isolation-function.xml"
baseline = "metrics/28/not-passing-isolation-function.txt"
alone = true
"#
        );
        let f = OracleFile::parse(&t).unwrap();
        let v = f.versions.iter().find(|v| v.major == 28).unwrap();
        assert!(v.suites[0].alone);
        assert!(
            !OracleFile::parse(TOML)
                .unwrap()
                .versions
                .iter()
                .any(|v| v.suites.iter().any(|s| s.alone))
        );
    }

    // The isolation probe app holds DiscoveryOnRunProbe.al, whose tests fail on purpose and only read (its header): the suite names
    // the file, and a suite that names none keeps every case.
    #[test]
    fn a_suite_names_the_files_whose_cases_only_carry_readings() {
        let t = format!(
            r#"{TOML}
[[version.suite]]
name = "isolation-function"
app = "corpus/tests/al-language-isolation-probe"
oracle = "28/xunit-isolation-function.xml"
baseline = "metrics/28/not-passing-isolation-function.txt"
readings_only_files = ["src/DiscoveryOnRunProbe.al"]
"#
        );
        let f = OracleFile::parse(&t).unwrap();
        let v = f.versions.iter().find(|v| v.major == 28).unwrap();
        assert_eq!(v.suites[0].readings_only_files, ["src/DiscoveryOnRunProbe.al"]);
        assert!(
            OracleFile::parse(TOML)
                .unwrap()
                .versions
                .iter()
                .all(|v| v.suites.iter().all(|s| s.readings_only_files.is_empty()))
        );
    }

    // The corpus CI job "BC TryWrites" runs its app on a service tier with DisableWriteInsideTryFunctions=false (corpus
    // .github/workflows/ci.yml, job test-trywrite-allowed, `server_settings`): the suite names the setting, and runs as
    // `--allow-write-in-try-functions` does. A setting the runner does not know is an error, never ignored.
    // The corpus job "BC HttpsUrls" (corpus PR 2113, `server_settings`): the four public base addresses are followed together.
    #[test]
    fn a_suite_names_the_four_public_base_addresses_of_its_job() {
        let four = r#"["PublicWebBaseUrl=https://w/BC/", "PublicWinBaseUrl=https://x:1/BC/", "PublicSOAPBaseUrl=https://s:2/BC/WS/", "PublicODataBaseUrl=https://o:3/BC/OData/"]"#;
        let with = |settings: &str| {
            OracleFile::parse(&format!(
                r#"{TOML}
[[version.suite]]
name = "https-geturl"
app = "corpus/tests/al-language-https-geturl"
oracle = "28/junit-https.xml"
baseline = "metrics/28/not-passing-https.txt"
server_settings = {settings}
"#
            ))
        };
        let f = with(four).unwrap();
        let v = f.versions.iter().find(|v| v.major == 28).unwrap();
        let urls = v.suites[0].settings().unwrap().public_base_urls.unwrap();
        assert_eq!(
            (
                urls.web.as_str(),
                urls.win.as_str(),
                urls.soap.as_str(),
                urls.odata.as_str()
            ),
            (
                "https://w/BC/",
                "https://x:1/BC/",
                "https://s:2/BC/WS/",
                "https://o:3/BC/OData/"
            )
        );
        // Three of the four are no job of the corpus: an error, never a partial set.
        let three = four.replace(r#", "PublicODataBaseUrl=https://o:3/BC/OData/""#, "");
        assert!(with(&three).is_err());
    }

    // (the job "BC TryWrites")
    #[test]
    fn a_suite_names_the_server_settings_of_its_job() {
        let t = format!(
            r#"{TOML}
[[version.suite]]
name = "trywrite-allowed"
app = "corpus/tests/al-language-trywrite-allowed"
oracle = "28/junit-trywrite-allowed.xml"
baseline = "metrics/28/not-passing-trywrite-allowed.txt"
server_settings = ["DisableWriteInsideTryFunctions=false"]
"#
        );
        let f = OracleFile::parse(&t).unwrap();
        let v = f.versions.iter().find(|v| v.major == 28).unwrap();
        assert_eq!(
            v.suites[0].settings(),
            Ok(ServerSettings {
                allow_write_in_try_functions: true,
                ..ServerSettings::default()
            })
        );
        let default = t.replace("=false", "=true");
        let f = OracleFile::parse(&default).unwrap();
        let v = f.versions.iter().find(|v| v.major == 28).unwrap();
        assert_eq!(v.suites[0].settings(), Ok(ServerSettings::default()));
        assert!(OracleFile::parse(&t.replace("DisableWriteInsideTryFunctions", "SqlCommandTimeout")).is_err());
        assert!(OracleFile::parse(&t.replace("=false", "")).is_err());
    }

    // The corpus CI installs apps no test app declares for some suites (corpus .github/workflows/ci.yml, job
    // test-testlibraries, `extra_apps`): such a suite names them, and runs in an environment of its own.
    #[test]
    fn a_suite_names_the_apps_its_environment_adds() {
        let t = format!(
            r#"{TOML}
[[version.suite]]
name = "onprem"
app = "corpus/tests/al-language-onprem"
oracle = "28/junit-onprem.xml"
baseline = "metrics/28/not-passing-onprem.txt"

[[version.suite]]
name = "testlibraries"
app = "corpus/tests/al-language-testlibraries"
oracle = "28/junit-testlibraries.xml"
baseline = "metrics/28/not-passing-testlibraries.txt"
extra_apps = [
  {{ id = "5d86850b-0d76-4eca-bd7b-951ad998e997", name = "Tests-TestLibraries" }},
  {{ id = "7819d79d-feea-4f09-bbed-5bbaca4bf323", name = "Data Archive" }},
]
"#
        );
        let f = OracleFile::parse(&t).unwrap();
        let v = f.versions.iter().find(|v| v.major == 28).unwrap();
        assert!(v.suites[0].extra_apps.is_empty());
        let names: Vec<_> = v.suites[1].extra_apps.iter().map(|a| a.name.as_str()).collect();
        assert_eq!(names, ["Tests-TestLibraries", "Data Archive"]);
        assert_eq!(v.suites[1].extra_apps[1].id, "7819d79d-feea-4f09-bbed-5bbaca4bf323");
        // An app without its id cannot be looked up: the dependency apps are found by id.
        let no_id = t.replace(r#"id = "7819d79d-feea-4f09-bbed-5bbaca4bf323", "#, "");
        assert!(OracleFile::parse(&no_id).is_err());
    }

    #[test]
    fn a_suite_name_is_unique_within_its_version() {
        let t = format!(
            "{TOML}\n[[version.suite]]\nname = \"a\"\napp = \"x\"\noracle = \"o\"\nbaseline = \"b\"\n[[version.suite]]\nname = \"a\"\napp = \"y\"\noracle = \"o\"\nbaseline = \"b\"\n"
        );
        assert!(OracleFile::parse(&t).unwrap_err().contains("listed twice"));
    }

    #[test]
    fn parses_every_version_table() {
        let f = file();
        assert_eq!(f.versions.len(), 3);
        assert_eq!(f.versions[1].artifact_id, Some(2));
        assert_eq!(f.versions[0].bc_build, None);
    }

    #[test]
    fn a_version_may_record_an_older_corpus_commit() {
        let t = TOML.replace(
            "bc_build = \"29.0.54011.55816\"",
            "bc_build = \"29.0.54011.55816\"\ncorpus_commit = \"old\"",
        );
        let f = OracleFile::parse(&t).unwrap();
        assert_eq!(f.versions[1].oracle_commit("abc"), "old");
        assert_eq!(f.versions[0].oracle_commit("abc"), "abc");
    }

    #[test]
    fn no_flag_selects_the_newest_version() {
        assert_eq!(file().select(None).unwrap().major, 29);
    }

    #[test]
    fn a_prefix_selects_by_whole_segments() {
        let f = file();
        assert_eq!(f.select(Some("28")).unwrap().major, 28);
        assert_eq!(f.select(Some("27.5")).unwrap().major, 27);
        assert_eq!(f.select(Some("29.0.54011")).unwrap().major, 29);
    }

    #[test]
    fn an_unknown_prefix_lists_the_known_versions() {
        let e = file().select(Some("30")).unwrap_err();
        assert!(e.contains("no oracle for BC 30"), "{e}");
        assert!(e.contains("27.5") && e.contains("28.5") && e.contains("29.0"), "{e}");
        assert!(file().select(Some("27.50")).is_err());
        assert!(file().select(Some("27.0")).is_err(), "the oracle is the 27.5 leg");
    }

    #[test]
    fn a_version_below_27_is_not_supported() {
        let e = file().select(Some("26")).unwrap_err();
        assert!(e.contains("27 and later only"), "{e}");
    }

    #[test]
    fn a_garbage_flag_is_an_error() {
        assert!(file().select(Some("abc")).is_err());
    }

    /// A newly published Microsoft build must not change the corpus results unseen: CI and a local run load the build the
    /// oracle pins.
    #[test]
    fn the_committed_oracle_pins_a_microsoft_build_for_every_major() {
        let text = std::fs::read_to_string(concat!(env!("CARGO_MANIFEST_DIR"), "/../../oracle/oracle.toml")).unwrap();
        let f = OracleFile::parse(&text).unwrap();
        for v in &f.versions {
            let build = v
                .bc()
                .build
                .unwrap_or_else(|| panic!("BC {} has no `bc_build`", v.major));
            assert!(build.starts_with(&format!("{}.", v.major)), "{build}");
            assert_eq!(build.split('.').count(), 4, "{build}");
        }
    }

    /// The corpus sidecar runs on the BC major's table (`al_version::dotnet_major_for_bc`), not on the pinned build's service
    /// tier. A pin moved to a build on another .NET major (BC 27 and 28 builds from 2026-11-17 run on .NET 10) fails here
    /// until the pin's measured major is recorded in `al_version::MEASURED_SERVICE_RUNTIMES` and agrees with the table.
    #[test]
    fn every_pinned_build_runs_on_the_net_major_of_the_corpus_sidecar_table() {
        let text = std::fs::read_to_string(concat!(env!("CARGO_MANIFEST_DIR"), "/../../oracle/oracle.toml")).unwrap();
        let f = OracleFile::parse(&text).unwrap();
        for v in &f.versions {
            let build = v.bc_build.as_deref().unwrap_or_default();
            let measured = al_version::MEASURED_SERVICE_RUNTIMES
                .iter()
                .find(|(b, _)| *b == build)
                .map(|(_, m)| *m);
            assert_eq!(
                measured,
                Some(al_version::dotnet_major_for_bc(v.major)),
                "BC {} pins build '{build}': its measured .NET major must equal the corpus sidecar's table",
                v.major
            );
        }
    }

    #[test]
    fn the_leg_build_is_kept_when_recorded() {
        let f = file();
        assert_eq!(f.versions[1].bc().build.as_deref(), Some("29.0.54011.55816"));
        assert_eq!(f.versions[0].bc().to_string(), "27.5");
    }

    #[test]
    fn rejects_duplicate_majors_and_a_major_that_disagrees_with_the_leg() {
        let dup = TOML.replace("major = 28", "major = 27").replace("28.5", "27.4");
        assert!(OracleFile::parse(&dup).unwrap_err().contains("twice"));
        let bad = TOML.replace("bc_version = \"28.5\"", "bc_version = \"29.5\"");
        assert!(OracleFile::parse(&bad).unwrap_err().contains("28"));
        let none = "corpus_repo=\"c\"\ncorpus_app=\"a\"\ncorpus_commit=\"x\"\n";
        assert!(OracleFile::parse(none).is_err());
    }

    #[test]
    fn app_runtime_replaces_the_runtime_of_the_corpus_app() {
        let t = TOML.replace("bc_version = \"27.5\"", "bc_version = \"27.5\"\napp_runtime = \"16.1\"");
        let f = OracleFile::parse(&t).unwrap();
        let v = f.select(Some("27")).unwrap();
        // The corpus app.json declares 18.0; BC 27.5 refuses that, so the leg's runtime wins.
        let declared = al_version::AppVersions::parse(Some("18.0"), None, None).unwrap();
        let app = v.app_versions_for_leg(declared.clone()).unwrap();
        assert_eq!(app.runtime, Some(al_version::Runtime { major: 16, minor: 1 }));
        let c = al_version::choose_target(Some(&v.bc()), &app, &v.bc()).unwrap();
        assert_eq!(c.target.runtime.to_string(), "16.1");
        // Without app_runtime the app's own runtime stays (and BC 28 refuses nothing at 17.0).
        let v28 = f.select(Some("28")).unwrap();
        assert_eq!(v28.app_versions_for_leg(declared.clone()).unwrap(), declared);
        assert!(
            OracleFile::parse(&TOML.replace("bc_version = \"27.5\"", "bc_version = \"27.5\"\napp_runtime = \"x\""))
                .unwrap()
                .select(Some("27"))
                .unwrap()
                .app_versions_for_leg(declared)
                .is_err()
        );
    }

    /// Run 39110861115 published the corpus apps with these runtimes on the three legs.
    #[test]
    fn the_real_oracle_toml_records_the_runtime_per_major() {
        let text = std::fs::read_to_string(concat!(env!("CARGO_MANIFEST_DIR"), "/../../oracle/oracle.toml")).unwrap();
        let f = OracleFile::parse(&text).unwrap();
        let got: Vec<(u16, Option<&str>)> = f.versions.iter().map(|v| (v.major, v.app_runtime.as_deref())).collect();
        for (major, want) in [(27, "16.1"), (28, "17.1"), (29, "18.0")] {
            assert!(got.contains(&(major, Some(want))), "{got:?}");
        }
    }

    /// ADR-077 decision 7: the bump writes `mode`, `fresh`, `reused`, `oldest_source_run` and `ci_bc_build` into a
    /// [[version]] table (tools/corpus_bump_edit.py). The CLI reads the table as it did without them.
    #[test]
    fn the_provenance_fields_of_a_version_change_nothing_the_cli_reads() {
        let with = TOML.replace(
            "artifact_id = 2\n",
            "artifact_id = 2\nmode = \"subset\"\nfresh = 3\nreused = 4\noldest_source_run = 1\nci_bc_build = \"29.0.54011.55817\"\n",
        );
        assert_ne!(with, TOML);
        let (a, b) = (file(), OracleFile::parse(&with).unwrap());
        assert_eq!(format!("{:?}", a.versions), format!("{:?}", b.versions));
    }

    /// ADR-078 point 3: the bump copies the corpus's list of released minors into `released_minors`; absent, the corpus
    /// records none. An entry that is not `major.minor` is an error.
    #[test]
    fn released_minors_are_read_and_checked() {
        assert_eq!(file().released(), al_version::ReleasedMinors::NotRecorded);
        let with = TOML.replace(
            "corpus_commit = \"abc\"\n",
            "corpus_commit = \"abc\"\nreleased_minors = [\"29.1\", \"27.0\"]\n",
        );
        assert_eq!(
            OracleFile::parse(&with).unwrap().released(),
            al_version::ReleasedMinors::List(vec![(27, 0), (29, 1)])
        );
        let bad = TOML.replace(
            "corpus_commit = \"abc\"\n",
            "corpus_commit = \"abc\"\nreleased_minors = [\"29\"]\n",
        );
        assert!(OracleFile::parse(&bad).unwrap_err().starts_with("released_minors:"));
    }
}
