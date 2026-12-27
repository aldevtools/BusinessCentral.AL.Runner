//! `--installed-app NAME`: Microsoft's apps that are installed on the modeled server although no app of the run depends
//! on them (ADR-076, step 1). The app is named; al-deps finds its id in the artifact of the run's build
//! (`al_deps::installed`) and resolves it after the closure (`al_deps::select`).
//!
//! Entry points: `name_of` (the value of the option), `declarations` (what al-deps resolves), `admit` (the gate).

use al_deps::load::OutsideApp;
use al_deps::select::DepDecl;
use al_testrun::deps::Dependencies;

/// What the option admits, for the messages that stop a run (a message names no decision record).
const SUPPORTED: &str = "only Microsoft's apps from the artifact of the run's build are supported so far";

/// The admission gate of ADR-076 section 7: an app outside the closure runs only as a package of the artifact of the
/// run's build, of that build's major and minor, and with its name in no search folder. Every app that does not meet
/// this stops the run.
pub(crate) fn admit(dependencies: &Dependencies) -> Result<(), String> {
    let build = dependencies.build.as_ref().map(|u| (u.build.major(), u.build.minor()));
    let refused: Vec<String> = dependencies.outside.iter().filter_map(|o| why_not(o, build)).collect();
    if refused.is_empty() {
        return Ok(());
    }
    Err(format!("--installed-app: {SUPPORTED}.\n{}", refused.join("\n")))
}

/// Why `o` is not admitted in a run of the build of major and minor `build`, or `None` when it is.
fn why_not(o: &OutsideApp, build: Option<(u32, u32)>) -> Option<String> {
    let path = o.path.display();
    let why = if !o.also_at.is_empty() {
        format!(
            "the name is found in the artifact and in a search folder ({}), and the run does not choose between them",
            o.also_at.join("; ")
        )
    } else if !o.from_artifact {
        "it is not read from the artifact of the run's build".to_string()
    } else {
        match build {
            Some((major, minor)) if (o.version.0, o.version.1) == (major, minor) => return None,
            Some((major, minor)) => format!(
                "its version {} is not of the build's version {major}.{minor}",
                o.version
            ),
            None => "the run chose no build".to_string(),
        }
    };
    let by = match &o.pulled_in_by {
        Some(root) => format!(" (pulled in by {root})"),
        None => String::new(),
    };
    Some(format!("  {}{by} at {path}: {why}", o.name))
}

/// The app name `v`, a value of `--installed-app`, gives. An id and a path are refused: the artifact is searched by
/// name, and an app from another place is step 2 of ADR-076.
pub(crate) fn name_of(v: &str) -> Result<String, String> {
    let name = v.trim();
    let lower = name.to_ascii_lowercase();
    if name.is_empty() {
        return Err("--installed-app needs the name of an app".into());
    }
    if is_guid(name) {
        return Err(format!(
            "--installed-app {name}: the artifact is searched by name: pass the app's name"
        ));
    }
    if name.contains(['/', '\\']) || lower.ends_with(".app") || lower.ends_with(".zip") {
        return Err(format!(
            "--installed-app {name}: a path is not supported yet: {SUPPORTED}; pass the app's name"
        ));
    }
    Ok(name.to_string())
}

/// Whether `s` has the form of an app id, with or without braces.
fn is_guid(s: &str) -> bool {
    let s = s.strip_prefix('{').and_then(|s| s.strip_suffix('}')).unwrap_or(s);
    let groups: Vec<&str> = s.split('-').collect();
    groups.iter().map(|g| g.len()).eq([8, 4, 4, 4, 12])
        && groups.iter().all(|g| g.bytes().all(|b| b.is_ascii_hexdigit()))
}

/// The named apps for the resolver: any version, no id. The publisher sends the search to Microsoft's artifact.
pub(crate) fn declarations(names: &[String]) -> Vec<DepDecl> {
    names
        .iter()
        .map(|name| DepDecl {
            id: String::new(),
            name: name.clone(),
            publisher: "Microsoft".into(),
            min: Default::default(),
            optional: false,
        })
        .collect()
}

/// The start of a run names every app outside the closure (ADR-076 section 9), one line each.
pub(crate) fn start_lines(dependencies: &Dependencies) -> impl Iterator<Item = String> + '_ {
    dependencies.outside.iter().map(start_line)
}

fn start_line(o: &OutsideApp) -> String {
    let by = match &o.pulled_in_by {
        Some(root) => format!(", pulled in by {root}"),
        None => String::new(),
    };
    format!("installed app: {} {} from {}{by}", o.name, o.version, o.path.display())
}

/// The `--verbose` lines for the values of the option that added nothing (ADR-076 section 7): a name given twice, and
/// an app that is in the closure of the run or is one of the apps under test.
pub(crate) fn noop_lines(names: &[String], dependencies: &Dependencies) -> Vec<String> {
    let mut lines = Vec::new();
    for (i, name) in names.iter().enumerate() {
        let why = if names[..i].iter().any(|n| n.eq_ignore_ascii_case(name)) {
            "named twice"
        } else if !dependencies
            .outside
            .iter()
            .any(|o| o.pulled_in_by.is_none() && o.name.eq_ignore_ascii_case(name))
        {
            "the run has the app without the option; nothing added"
        } else {
            continue;
        };
        lines.push(format!("--installed-app {name}: {why}"));
    }
    lines
}

/// `installedApps` of the JSON outputs: every app outside the closure (empty: none).
pub(crate) fn json(dependencies: &Dependencies) -> serde_json::Value {
    dependencies.outside.iter().map(json_of).collect()
}

fn json_of(o: &OutsideApp) -> serde_json::Value {
    let mut app = serde_json::json!({
        "id": o.id,
        "name": o.name,
        "publisher": o.publisher,
        "version": o.version.to_string(),
        "origin": o.path.display().to_string(),
    });
    if let Some(root) = &o.pulled_in_by {
        app["pulledInBy"] = root.as_str().into();
    }
    app
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_pulled_in_app_says_which_app_pulled_it_in() {
        let o = OutsideApp {
            id: "22222222-0000-0000-0000-000000000031".into(),
            name: "Any".into(),
            publisher: "Microsoft".into(),
            version: "28.5.1.2".parse().unwrap(),
            path: "Any.Source.zip".into(),
            pulled_in_by: Some("Tests-TestLibraries".into()),
            from_artifact: true,
            also_at: Vec::new(),
        };
        assert_eq!(
            start_line(&o),
            "installed app: Any 28.5.1.2 from Any.Source.zip, pulled in by Tests-TestLibraries"
        );
        assert_eq!(json_of(&o)["pulledInBy"], "Tests-TestLibraries");
    }

    #[test]
    fn a_value_is_the_name_of_an_app() {
        for name in ["Tests-TestLibraries", "Library Assert", "Base Application (DK)"] {
            assert_eq!(name_of(name).as_deref(), Ok(name));
        }
        assert!(name_of(" ").is_err());
    }

    #[test]
    fn an_id_is_refused_and_the_message_asks_for_the_name() {
        for id in [
            "5d86850b-0d76-4eca-bd7b-951ad998e997",
            "{5D86850B-0D76-4ECA-BD7B-951AD998E997}",
        ] {
            let e = name_of(id).unwrap_err();
            assert!(e.contains(id) && e.contains("pass the app's name"), "{e}");
        }
    }

    #[test]
    fn a_path_is_refused_and_says_what_is_supported() {
        for path in ["libs/My App", "C:\\apps\\My App", "My App.app", "My App.Source.ZIP"] {
            let e = name_of(path).unwrap_err();
            assert!(e.contains(path) && e.contains(SUPPORTED) && !e.contains("ADR-"), "{e}");
        }
    }
}
