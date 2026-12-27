//! The passes of one version's corpus run: one compile and run per environment (ADR-063). Entry: `passes`.

use crate::{config, work};

/// One compile and run of a version. The main pass runs the main app and the suites that need no app beyond the
/// corpus CI's main environment; each other pass runs the suites whose CI job installs the same extra apps
/// (`SuiteEntry::extra_apps`), in an environment of their own, without the main app's tests. The suites of the main pass
/// have no publish list there: it is the main job's (`job_order`).
pub struct Pass {
    pub main: bool,
    /// (id, name) of the apps this pass loads beyond the declared dependencies.
    pub extra_apps: Vec<(String, String)>,
    /// The extra corpus folders the pass publishes (`SuiteEntry::extra_dirs`); they name the pass in `work.json`.
    pub extra_dirs: Vec<String>,
    /// The service-tier settings of the pass's suites (`SuiteEntry::server_settings`, as written there) and what they ask for.
    pub server_settings: Vec<String>,
    pub settings: config::ServerSettings,
    /// The pass loads its suites' apps only: no main app, no other corpus app (`SuiteEntry::alone`).
    pub alone: bool,
    /// The suite that has this pass to itself (`SuiteEntry::own_environment`); it names the pass in `work.json`.
    pub own_suite: Option<String>,
}

impl Pass {
    /// The pass's name in `metrics/<major>/work.json` (`work::pass_name`).
    pub fn work_name(&self) -> String {
        if let Some(suite) = &self.own_suite {
            return work::suite_pass_name(suite);
        }
        let extra_names: Vec<String> = self.extra_apps.iter().map(|(_, name)| name.clone()).collect();
        work::pass_name(self.main, &extra_names, &self.extra_dirs, &self.server_settings)
    }
}

/// The passes of `version`, the main one first, each with the version's table narrowed to its suites.
pub fn passes(version: &config::VersionEntry) -> Vec<(config::VersionEntry, Pass)> {
    let mut groups: Vec<(Vec<config::ExtraApp>, Vec<config::SuiteEntry>)> = vec![(Vec::new(), Vec::new())];
    for suite in &version.suites {
        // One pass per environment: the same extra apps, the same extra corpus folders and the same server settings.
        // A suite with `own_environment` shares its pass with no suite, not even another such one: the corpus CI runs
        // each in a job of its own.
        let same_env = |(extra, suites): &&mut (Vec<config::ExtraApp>, Vec<config::SuiteEntry>)| {
            !suite.own_environment
                && *extra == suite.extra_apps
                && suites.first().map_or(
                    suite.extra_dirs.is_empty() && suite.server_settings.is_empty() && !suite.alone,
                    |s| {
                        !s.own_environment
                            && s.extra_dirs == suite.extra_dirs
                            && s.server_settings == suite.server_settings
                            && s.alone == suite.alone
                    },
                )
        };
        match groups.iter_mut().find(same_env) {
            Some((_, suites)) => suites.push(suite.clone()),
            None => groups.push((suite.extra_apps.clone(), vec![suite.clone()])),
        }
    }
    groups
        .into_iter()
        .enumerate()
        .map(|(i, (extra, suites))| {
            let server_settings = suites.first().map(|s| s.server_settings.clone()).unwrap_or_default();
            let extra_dirs = suites.first().map(|s| s.extra_dirs.clone()).unwrap_or_default();
            // `OracleFile::parse` checked every suite's settings.
            let settings = suites.first().and_then(|s| s.settings().ok()).unwrap_or_default();
            let own_suite = suites.first().filter(|s| s.own_environment).map(|s| s.name.clone());
            let mut view = version.clone();
            view.suites = suites;
            let pass = Pass {
                main: i == 0,
                extra_apps: extra.into_iter().map(|a| (a.id, a.name)).collect(),
                extra_dirs,
                server_settings,
                settings,
                alone: view.suites.first().is_some_and(|s| s.alone),
                own_suite,
            };
            (view, pass)
        })
        .collect()
}
