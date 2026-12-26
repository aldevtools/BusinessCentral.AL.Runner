ModuleInfoStatedLinks => {
    id: "module-info-stated-links",
    assumed: "The links an app states in its manifest, read through `ModuleInfo` (al-builtins module_links.rs). `EULA`, `Help` and `PrivacyStatement` answer the first 250 characters of the stated text, a shorter one whole, for every app, the app under test and its dependencies included, from outside and from inside that app; the text is otherwise kept as stated. `ContextSensitiveHelpUrl` answers the empty text although the app states one. The rule is the same for http and https in any case, with blanks, tabs and non-ASCII characters, up to 2048 characters. Pinned, so carrying no mark: the links System Application and Base Application ship, by their exact text, and a link an app does not state (corpus:\"LT AC ModuleInfo Help\"). A package with the id of one of these two apps and another link counts as any other app; no probe has such a package. Refused for all four members: a text that is neither http nor https, also a value that is no text (the AL compiler refuses such an app), a control character other than a tab, more than 2048 characters, and more than 250 characters with one outside the basic plane.",
    tests: "None known in Microsoft's tests. A local BC of the major that has these members gave every answer below.",
    probe: "Corpus pull request 2874 (open), tests/al-language/session-system/ACBc29ModuleNavApp.al, the tests AC_ModuleInfo_StatedLinks_*: an app that states all four links, read by another app, by itself and through a ModuleInfo it hands out; links of 249, 250, 251 and 1000 characters; blanks; http, upper case and non-ASCII; an http context help link; the context help links of Application and Business Foundation. Corpus pull request 9999 (open), tests/al-language/session-system/navapp/ModuleInfoLinkForms.Codeunit.al: 21 link texts, each stated for all four members: https, http and both in upper case with 249, 250 and 251 characters, https with 1001 and 2048, an upper case one of 2048 with a blank and a non-ASCII character, a blank and a non-ASCII character at 250 and 251, a tab, and a character outside the basic plane.",
    awaiting: Awaiting {
        issues: &[11631],
        cases: &[
            r#"corpus-pr2874:"LT AC ModuleInfo Help"/AC_ModuleInfo_StatedLinks_FromOutside"#,
            r#"corpus-pr2874:"LT AC ModuleInfo Help"/AC_ModuleInfo_StatedLinks_FromInside"#,
            r#"corpus-pr2874:"LT AC ModuleInfo Help"/AC_ModuleInfo_StatedLinks_HandedOut"#,
            r#"corpus-pr2874:"LT AC ModuleInfo Help"/AC_ModuleInfo_StatedLinks_249To251Characters"#,
            r#"corpus-pr2874:"LT AC ModuleInfo Help"/AC_ModuleInfo_StatedLinks_1000Characters"#,
            r#"corpus-pr2874:"LT AC ModuleInfo Help"/AC_ModuleInfo_StatedLinks_Blanks"#,
            r#"corpus-pr2874:"LT AC ModuleInfo Help"/AC_ModuleInfo_StatedLinks_Forms"#,
            r#"corpus-pr2874:"LT AC ModuleInfo Help"/AC_ModuleInfo_StatedLinks_HttpContextHelp"#,
            r#"corpus-pr2874:"LT AC ModuleInfo Help"/AC_ModuleInfo_StatedLinks_Application"#,
            r#"corpus-pr2874:"LT AC ModuleInfo Help"/AC_ModuleInfo_StatedLinks_BusinessFoundation"#,
            r#"corpus-pr9999:"SES ModuleInfo Link Forms""#,
        ],
        since: "2026-12-26",
    },
}
