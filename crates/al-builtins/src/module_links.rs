//! The four links of an app's manifest that `ModuleInfo` answers from BC 29 (runtime 18.0): `ContextSensitiveHelpUrl`, `EULA`,
//! `Help` and `PrivacyStatement`, read by al-deps and answered here only for the states corpus:"LT AC ModuleInfo Help" measures.
//!
//! `EULA`, `Help` and `PrivacyStatement` answer the manifest's text, cut after `LINK_LENGTH` characters. `ContextSensitiveHelpUrl`
//! does not: System Application states one and BC answers the empty text. For an app other than the two whose links the pinned tests
//! read, a stated link carries the assumption `module-info-stated-links`.
//!
//! Entry point: `native_for`.

use crate::assumptions::{Assumption, assume};
use crate::native::{NativeFn, Signal, unsupported};
use crate::value::{ModuleInfoState, Value};

/// System Application and Base Application: the apps whose stated links the pinned tests read
/// (corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_HelpTexts_SysApp, corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_HelpTexts_BaseApp).
const SYSTEM_APPLICATION: &str = "63ca2fa4-4f03-4f2b-a480-172fef340d3f";
const BASE_APPLICATION: &str = "437dbf0e-84ff-417a-965d-ed2bb9650972";

/// BC answers this many characters of a longer link (`module-info-stated-links`: 249, 250, 251 and 1000 measured).
const LINK_LENGTH: usize = 250;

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

fn is_app(m: &ModuleInfoState, id: &str) -> bool {
    crate::ops::parse_guid(id) == Some(m.id)
}

/// `EULA`, `Help` and `PrivacyStatement`: the empty text where the manifest states none (corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_HelpTexts_CurrentApp,
/// corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_HelpTexts_Fixture), the manifest's text for System Application and Base
/// Application, and for another app or another form of a link the same under `module-info-stated-links`.
fn stated(m: &ModuleInfoState, member: &str, of: fn(&ManifestLinks) -> &String) -> Result<Value, Signal> {
    let text = of(links(m, member)?);
    if text.is_empty() {
        return Ok(Value::Text("".into()));
    }
    let pinned_app = is_app(m, SYSTEM_APPLICATION) || is_app(m, BASE_APPLICATION);
    if !(pinned_app && text.starts_with("https://") && is_short_ascii_link(text)) {
        if !is_measured_form(text) {
            return unsupported(format!(
                "ModuleInfo.{member} of app '{}': a link that is not http or https, holds a control character, or is longer than {LINK_LENGTH} bytes and holds a blank or a non-ASCII character is not measured",
                m.name
            ));
        }
        assume(Assumption::ModuleInfoStatedLinks);
    }
    Ok(Value::Text(text.chars().take(LINK_LENGTH).collect::<String>().into()))
}

/// The form of the links the pinned tests read.
fn is_short_ascii_link(text: &str) -> bool {
    text.len() < LINK_LENGTH && text.bytes().all(|b| b.is_ascii_graphic())
}

/// The forms `module-info-stated-links` covers. The AL compiler refuses a link that is not http or https (AL1150).
fn is_measured_form(text: &str) -> bool {
    let link = text.trim_matches(' ').to_ascii_lowercase();
    (link.starts_with("https://") || link.starts_with("http://"))
        && !text.chars().any(|c| c.is_control() || c > '\u{ffff}')
        && (text.len() <= LINK_LENGTH || text.bytes().all(|b| b.is_ascii_graphic()))
}

/// `ContextSensitiveHelpUrl` is the empty text for an app whose manifest states none (corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_HelpTexts_CurrentApp,
/// corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_HelpTexts_BaseApp) and for System Application, whose manifest states one
/// (corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_HelpTexts_SysApp). Another app that states one: `module-info-stated-links`.
fn context_sensitive_help_url(m: &ModuleInfoState) -> Result<Value, Signal> {
    let states_one = !links(m, "ContextSensitiveHelpUrl")?
        .context_sensitive_help_url
        .is_empty();
    if states_one && !is_app(m, SYSTEM_APPLICATION) {
        assume(Assumption::ModuleInfoStatedLinks);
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
            links: links.map(Box::new),
        }
    }

    const OTHER: &str = "11111111-1111-1111-1111-111111111111";

    /// The answer of `help` and whether it carries the assumption; `None` when it is refused.
    fn answer(id: &str, text: &str) -> Option<(String, bool)> {
        let links = ManifestLinks {
            help: text.into(),
            ..Default::default()
        };
        let m = module(id, Some(links));
        let (got, marks) = crate::assumptions::with_marks_apart(|| stated(&m, "Help", |l| &l.help));
        match got {
            Ok(Value::Text(t)) => Some((t.to_string(), marks.has(Assumption::ModuleInfoStatedLinks))),
            Err(Signal::Unsupported(_)) => None,
            _ => panic!("{text}"),
        }
    }

    #[test]
    fn only_a_plain_link_of_a_pinned_app_is_clean() {
        let link = "https://example.com/?a=1&b=2";
        for (id, text, marked) in [
            (OTHER, "", false),
            (SYSTEM_APPLICATION, link, false),
            (BASE_APPLICATION, link, false),
            (OTHER, link, true),
            (SYSTEM_APPLICATION, "http://example.com", true),
            (OTHER, "HTTPS://Example.com/P", true),
            (OTHER, " https://example.com/a b ", true),
            (OTHER, "https://example.com/h\u{e9}lp", true),
        ] {
            assert_eq!(answer(id, text), Some((text.to_string(), marked)), "{id} {text}");
        }
    }

    #[test]
    fn a_long_link_is_cut_after_250_characters() {
        let link = |n: usize| format!("https://example.com/{}", "a".repeat(n - 20));
        for (n, got) in [(249, 249), (250, 250), (251, 250), (1000, 250)] {
            assert_eq!(answer(OTHER, &link(n)), Some((link(got), true)), "{n}");
        }
    }

    #[test]
    fn an_unmeasured_form_is_refused() {
        // 250 characters, 251 bytes; and 251 characters with a blank.
        let accented = format!("https://example.com/\u{e9}{}", "a".repeat(229));
        let blank = format!("https://example.com/ {}", "a".repeat(230));
        for text in [
            " ",
            "5",
            "ftp://example.com",
            "https://a\nb",
            "https://\u{1f600}",
            &accented,
            &blank,
        ] {
            assert_eq!(answer(OTHER, text), None, "{text}");
        }
    }

    #[test]
    fn a_context_help_url_is_never_answered() {
        let url = || {
            Some(ManifestLinks {
                context_sensitive_help_url: "https://example.com".into(),
                ..Default::default()
            })
        };
        for (m, marked) in [
            (module(SYSTEM_APPLICATION, url()), false),
            (module(OTHER, Some(Default::default())), false),
            (module(OTHER, url()), true),
        ] {
            let (got, marks) = crate::assumptions::with_marks_apart(|| context_sensitive_help_url(&m));
            assert!(matches!(got, Ok(Value::Text(t)) if t.is_empty()));
            assert_eq!(marks.has(Assumption::ModuleInfoStatedLinks), marked);
        }
    }

    #[test]
    fn a_module_without_known_links_refuses_every_member() {
        let m = module(SYSTEM_APPLICATION, None);
        assert!(matches!(context_sensitive_help_url(&m), Err(Signal::Unsupported(_))));
        assert!(matches!(stated(&m, "EULA", |l| &l.eula), Err(Signal::Unsupported(_))));
    }
}
