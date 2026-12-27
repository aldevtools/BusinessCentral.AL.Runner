//! `--installed-app NAME`: Microsoft's apps that are installed on the modeled server although no app of the run depends
//! on them (ADR-076, step 1). The app is named; al-deps finds its id in the artifact of the run's build
//! (`al_deps::installed`) and resolves it after the closure (`al_deps::select`).
//!
//! Entry points: `name_of` (the value of the option), `declarations` (what al-deps resolves).

use al_deps::select::DepDecl;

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
            "--installed-app {name}: a path is not supported yet (step 2 of ADR-076); pass the name of one of Microsoft's apps"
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

#[cfg(test)]
mod tests {
    use super::*;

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
    fn a_path_is_refused_and_names_step_2() {
        for path in ["libs/My App", "C:\\apps\\My App", "My App.app", "My App.Source.ZIP"] {
            let e = name_of(path).unwrap_err();
            assert!(e.contains(path) && e.contains("step 2"), "{e}");
        }
    }
}
