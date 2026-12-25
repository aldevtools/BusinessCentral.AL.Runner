//! The four links of an app's manifest that `ModuleInfo` answers from BC 29 (runtime 18.0): `ContextSensitiveHelpUrl`, `EULA`,
//! `Help` and `PrivacyStatement`, read by al-deps and answered here only for the states corpus:"LT AC ModuleInfo Help" measures.
//!
//! `EULA`, `Help` and `PrivacyStatement` answer the manifest's text. `ContextSensitiveHelpUrl` does not: System Application
//! states one and BC answers the empty text.
//!
//! Entry point: `native_for`.

use crate::native::{NativeFn, Signal, unsupported};
use crate::value::{ModuleInfoState, Value};

/// System Application, the one app with a `contextSensitiveHelpUrl` whose `ContextSensitiveHelpUrl()` is measured.
const SYSTEM_APPLICATION: &str = "63ca2fa4-4f03-4f2b-a480-172fef340d3f";

/// The longest link the platform table Published Application holds (its columns EULA, Help and Privacy Statement).
const LINK_COLUMN: usize = 250;

/// The links as the manifest states them (`app.json`, or the `App` element of a package's `NavxManifest.xml`); empty for one
/// it does not state, as the AL compiler writes it into the package.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct ManifestLinks {
    pub context_sensitive_help_url: String,
    pub eula: String,
    pub help: String,
    pub privacy_statement: String,
}

/// The native of the `ModuleInfo` member `name`; `None` when it is not one of the four. `state` reads the receiver.
pub(crate) fn native_for(name: &str) -> Option<NativeFn> {
    let f: NativeFn = match name {
        "ContextSensitiveHelpUrl" => |_, r, _| context_sensitive_help_url(&crate::moduleinfo::state(r)?),
        "EULA" => |_, r, _| stated(&crate::moduleinfo::state(r)?, "EULA", |l| &l.eula),
        "Help" => |_, r, _| stated(&crate::moduleinfo::state(r)?, "Help", |l| &l.help),
        "PrivacyStatement" => |_, r, _| {
            stated(&crate::moduleinfo::state(r)?, "PrivacyStatement", |l| {
                &l.privacy_statement
            })
        },
        _ => return None,
    };
    Some(f)
}

fn links<'a>(m: &'a ModuleInfoState, member: &str) -> Result<&'a ManifestLinks, Signal> {
    match &m.links {
        Some(l) => Ok(l),
        None => unsupported(format!(
            "ModuleInfo.{member} of module '{}', whose manifest the run did not read or no corpus test measures",
            m.name
        )),
    }
}

/// `EULA`, `Help` and `PrivacyStatement`: the manifest's text for an `https` link (corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_HelpTexts_SysApp,
/// corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_HelpTexts_BaseApp), the empty text where it states none (corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_HelpTexts_CurrentApp,
/// corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_HelpTexts_Fixture). Any other text is not measured.
fn stated(m: &ModuleInfoState, member: &str, of: fn(&ManifestLinks) -> &String) -> Result<Value, Signal> {
    let text = of(links(m, member)?);
    let measured = text.is_empty()
        || (text.starts_with("https://") && text.len() <= LINK_COLUMN && text.bytes().all(|b| b.is_ascii_graphic()));
    if !measured {
        return unsupported(format!(
            "ModuleInfo.{member} of app '{}': only an https link of up to {LINK_COLUMN} ASCII characters without a blank is measured",
            m.name
        ));
    }
    Ok(Value::Text(text.as_str().into()))
}

/// `ContextSensitiveHelpUrl` is the empty text for an app whose manifest states none (corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_HelpTexts_CurrentApp,
/// corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_HelpTexts_BaseApp) and for System Application, whose manifest states one
/// (corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_HelpTexts_SysApp). Another app that states one is not measured.
fn context_sensitive_help_url(m: &ModuleInfoState) -> Result<Value, Signal> {
    let stated = !links(m, "ContextSensitiveHelpUrl")?
        .context_sensitive_help_url
        .is_empty();
    if stated && crate::ops::parse_guid(SYSTEM_APPLICATION) != Some(m.id) {
        return unsupported(format!(
            "ModuleInfo.ContextSensitiveHelpUrl of app '{}', whose manifest states a contextSensitiveHelpUrl: only System Application's is measured",
            m.name
        ));
    }
    Ok(Value::Text("".into()))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn module(id: &str, links: Option<ManifestLinks>) -> ModuleInfoState {
        ModuleInfoState {
            id: crate::ops::parse_guid(id).unwrap(),
            name: "App".into(),
            publisher: "P".into(),
            version: None,
            dependencies: Vec::new(),
            synthesized: false,
            dependencies_assume: None,
            links,
        }
    }

    const OTHER: &str = "11111111-1111-1111-1111-111111111111";

    fn help(text: &str) -> Result<Value, Signal> {
        let links = ManifestLinks {
            help: text.into(),
            ..Default::default()
        };
        stated(&module(OTHER, Some(links)), "Help", |l| &l.help)
    }

    #[test]
    fn a_link_answers_only_in_the_measured_forms() {
        let longest = format!("https://example.com/{}", "a".repeat(LINK_COLUMN - 20));
        for text in ["", "https://example.com/?a=1&b=2", &longest] {
            assert_eq!(help(text).unwrap(), Value::Text(text.into()), "{text}");
        }
        let longer = format!("{longest}a");
        for text in [
            "http://example.com",
            "https://a b",
            "https://h\u{e9}lp",
            " ",
            "5",
            &longer,
        ] {
            assert!(matches!(help(text), Err(Signal::Unsupported(_))), "{text}");
        }
    }

    #[test]
    fn a_context_help_url_is_never_answered_and_refused_for_another_app_than_system_application() {
        let url = || {
            Some(ManifestLinks {
                context_sensitive_help_url: "https://example.com".into(),
                ..Default::default()
            })
        };
        let empty = Value::Text("".into());
        assert_eq!(
            context_sensitive_help_url(&module(SYSTEM_APPLICATION, url())).unwrap(),
            empty
        );
        assert_eq!(
            context_sensitive_help_url(&module(OTHER, Some(Default::default()))).unwrap(),
            empty
        );
        assert!(matches!(
            context_sensitive_help_url(&module(OTHER, url())),
            Err(Signal::Unsupported(_))
        ));
    }

    #[test]
    fn a_module_without_known_links_refuses_every_member() {
        let m = module(SYSTEM_APPLICATION, None);
        assert!(matches!(context_sensitive_help_url(&m), Err(Signal::Unsupported(_))));
        assert!(matches!(stated(&m, "EULA", |l| &l.eula), Err(Signal::Unsupported(_))));
    }
}
