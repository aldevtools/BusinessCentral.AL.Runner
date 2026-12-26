//! The four links of an app's manifest that `ModuleInfo` answers from BC 29 (runtime 18.0): `ContextSensitiveHelpUrl`, `EULA`,
//! `Help` and `PrivacyStatement`, read by al-deps and answered here only for the states corpus:"LT AC ModuleInfo Help" measures.
//!
//! `EULA`, `Help` and `PrivacyStatement` answer the first `LINK_LENGTH` characters of the manifest's text. `ContextSensitiveHelpUrl`
//! does not: System Application states one and BC answers the empty text. A link the pinned tests read (`PINNED`) is a clean answer,
//! a link of another app in a measured form carries the assumption `module-info-stated-links`, and any other text is refused.
//!
//! Entry point: `native_for`.

use crate::assumptions::{Assumption, assume};
use crate::native::{NativeFn, Signal, unsupported};
use crate::value::{ModuleInfoState, Value};

const SYSTEM_APPLICATION: &str = "63ca2fa4-4f03-4f2b-a480-172fef340d3f";
const BASE_APPLICATION: &str = "437dbf0e-84ff-417a-965d-ed2bb9650972";

/// The stated links the pinned tests read, by app, member and text (corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_HelpTexts_SysApp,
/// corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_HelpTexts_BaseApp). Another link of these two apps is refused.
const PINNED: [(&str, &str, &str); 7] = [
    (
        SYSTEM_APPLICATION,
        "ContextSensitiveHelpUrl",
        "https://learn.microsoft.com/dynamics365/business-central/",
    ),
    (
        SYSTEM_APPLICATION,
        "EULA",
        "https://go.microsoft.com/fwlink/?linkid=2009120",
    ),
    (
        SYSTEM_APPLICATION,
        "Help",
        "https://go.microsoft.com/fwlink/?linkid=2103698",
    ),
    (
        SYSTEM_APPLICATION,
        "PrivacyStatement",
        "https://go.microsoft.com/fwlink/?linkid=724009",
    ),
    (
        BASE_APPLICATION,
        "EULA",
        "https://go.microsoft.com/fwlink/?linkid=2009120",
    ),
    (
        BASE_APPLICATION,
        "Help",
        "https://go.microsoft.com/fwlink/?linkid=2104024",
    ),
    (
        BASE_APPLICATION,
        "PrivacyStatement",
        "https://go.microsoft.com/fwlink/?LinkId=724009",
    ),
];

/// BC answers this many characters of a longer link (`module-info-stated-links`).
const LINK_LENGTH: usize = 250;

/// The longest link measured (`module-info-stated-links`).
const LONGEST_MEASURED: usize = 2048;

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

/// The link `of` the manifest of `m` that `member` reads, where its answer is known: none stated
/// (corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_HelpTexts_CurrentApp, corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_HelpTexts_Fixture),
/// a pinned one, or one of a form `module-info-stated-links` covers.
fn measured_link<'a>(
    m: &'a ModuleInfoState,
    member: &str,
    of: fn(&ManifestLinks) -> &String,
) -> Result<&'a str, Signal> {
    let text = of(links(m, member)?).as_str();
    if text.is_empty() {
        return Ok(text);
    }
    let is_app = |id: &str| crate::ops::parse_guid(id) == Some(m.id);
    if is_app(SYSTEM_APPLICATION) || is_app(BASE_APPLICATION) {
        if PINNED
            .iter()
            .any(|(id, of, link)| is_app(id) && *of == member && *link == text)
        {
            return Ok(text);
        }
        return unsupported(format!(
            "ModuleInfo.{member} of app '{}' with another link than the one a corpus test reads: not measured",
            m.name
        ));
    }
    if !is_measured_form(text) {
        return unsupported(format!(
            "ModuleInfo.{member} of app '{}': its link is not http or https, is longer than {LONGEST_MEASURED} characters, or holds a control character other than a tab or, beyond {LINK_LENGTH} characters, one outside the basic plane: not measured",
            m.name
        ));
    }
    assume(Assumption::ModuleInfoStatedLinks);
    Ok(text)
}

/// The forms `module-info-stated-links` covers, the same for all four members. The AL compiler refuses a link that is not http or
/// https (AL1150), so also a value that is no text.
fn is_measured_form(text: &str) -> bool {
    let link = text.trim_matches(' ').to_ascii_lowercase();
    let length = text.encode_utf16().count();
    (link.starts_with("https://") || link.starts_with("http://"))
        && length <= LONGEST_MEASURED
        && !text.chars().any(|c| c.is_control() && c != '\t')
        && (length <= LINK_LENGTH || text.chars().all(|c| c <= '\u{ffff}'))
}

/// `EULA`, `Help` and `PrivacyStatement`: the first `LINK_LENGTH` characters of the link.
fn stated(m: &ModuleInfoState, member: &str, of: fn(&ManifestLinks) -> &String) -> Result<Value, Signal> {
    let link = measured_link(m, member, of)?;
    Ok(Value::Text(link.chars().take(LINK_LENGTH).collect::<String>().into()))
}

/// `ContextSensitiveHelpUrl` is the empty text whether the manifest states one or not (corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_HelpTexts_SysApp,
/// corpus:"LT AC ModuleInfo Help"/AC_ModuleInfo_HelpTexts_BaseApp).
fn context_sensitive_help_url(m: &ModuleInfoState) -> Result<Value, Signal> {
    measured_link(m, "ContextSensitiveHelpUrl", |l| &l.context_sensitive_help_url)?;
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

    const MEMBERS: [&str; 4] = ["ContextSensitiveHelpUrl", "EULA", "Help", "PrivacyStatement"];

    /// What `member` answers for an app that states `text` for all four, and whether the answer carries the assumption; `None`
    /// when it is refused.
    fn answer(id: &str, member: &str, text: &str) -> Option<(String, bool)> {
        let m = module(
            id,
            Some(ManifestLinks {
                context_sensitive_help_url: text.into(),
                eula: text.into(),
                help: text.into(),
                privacy_statement: text.into(),
            }),
        );
        let (got, marks) = crate::assumptions::with_marks_apart(|| match member {
            "ContextSensitiveHelpUrl" => context_sensitive_help_url(&m),
            "EULA" => stated(&m, member, |l| &l.eula),
            "Help" => stated(&m, member, |l| &l.help),
            _ => stated(&m, member, |l| &l.privacy_statement),
        });
        match got {
            Ok(Value::Text(t)) => Some((t.to_string(), marks.has(Assumption::ModuleInfoStatedLinks))),
            Err(Signal::Unsupported(_)) => None,
            _ => panic!("{member} {text}"),
        }
    }

    /// The text `member` answers when BC keeps `kept` of the link.
    fn kept(member: &str, kept: &str) -> String {
        if member == "ContextSensitiveHelpUrl" { "" } else { kept }.to_string()
    }

    #[test]
    fn only_a_pinned_link_is_clean() {
        for (id, member, link) in PINNED {
            assert_eq!(
                answer(id, member, link),
                Some((kept(member, link), false)),
                "{id} {member}"
            );
            // The same app with another link is refused, and another app with the same link.
            let other = format!("{link}1");
            assert_eq!(answer(id, member, &other), None, "{id} {member}");
            assert_eq!(
                answer(OTHER, member, link),
                Some((kept(member, link), true)),
                "{member}"
            );
        }
        for member in MEMBERS {
            assert_eq!(answer(OTHER, member, ""), Some((String::new(), false)));
        }
    }

    #[test]
    fn a_link_keeps_its_first_250_characters() {
        for start in [
            "https://example.com/",
            "HTTPS://EXAMPLE.COM/",
            "http://example.com/",
            "HTTP://EXAMPLE.COM/",
            " https://example.com/a b\u{e9}\t",
        ] {
            let link = |n: usize| format!("{start}{}", "a".repeat(n - start.chars().count()));
            for member in MEMBERS {
                for n in [249, 250, 251, 1001, 2048] {
                    let cut = kept(member, &link(n.min(250)));
                    assert_eq!(
                        answer(OTHER, member, &link(n)),
                        Some((cut, true)),
                        "{member} {start} {n}"
                    );
                }
                assert_eq!(answer(OTHER, member, &link(2049)), None, "{member} {start}");
            }
        }
        let short = "https://example.com/\u{1f600}";
        assert_eq!(answer(OTHER, "Help", short), Some((short.into(), true)));
    }

    #[test]
    fn an_unmeasured_form_is_refused() {
        let split = format!("https://example.com/{}\u{1f600}", "a".repeat(229));
        for text in [" ", "5", "ftp://example.com", "https://a\nb", "https://a\u{7f}", &split] {
            for member in MEMBERS {
                assert_eq!(answer(OTHER, member, text), None, "{member} {text}");
            }
        }
    }

    #[test]
    fn a_module_without_known_links_refuses_every_member() {
        let m = module(SYSTEM_APPLICATION, None);
        assert!(matches!(context_sensitive_help_url(&m), Err(Signal::Unsupported(_))));
        assert!(matches!(stated(&m, "EULA", |l| &l.eula), Err(Signal::Unsupported(_))));
    }
}
