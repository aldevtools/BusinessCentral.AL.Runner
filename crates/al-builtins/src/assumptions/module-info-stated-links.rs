ModuleInfoStatedLinks => {
    id: "module-info-stated-links",
    assumed: "The links an app states in its manifest, read through `ModuleInfo` (al-builtins module_links.rs). `EULA`, `Help` and `PrivacyStatement` answer the stated text of every app, the app under test and its dependencies included, from outside and from inside that app; a link longer than 250 characters is cut after 250. The text is kept as stated: http, an upper case scheme or host, a blank inside, before or after the link, and non-ASCII characters. `ContextSensitiveHelpUrl` answers the empty text although the app states one. Pinned, so carrying no mark: an https link of System Application and of Base Application, the context help link of System Application, and every link an app does not state (corpus:\"LT AC ModuleInfo Help\"). Refused: a text that is neither http nor https (the AL compiler refuses such an app), one with a control character or a character outside the basic plane, and a link of more than 250 bytes that holds a blank or a non-ASCII character.",
    tests: "None known in Microsoft's tests. A local BC of the major that has these members gave every answer below.",
    probe: "Corpus pull request 2874 (open), tests/al-language/session-system/ACBc29ModuleNavApp.al, the tests AC_ModuleInfo_StatedLinks_*: an app that states all four links, read by another app, by itself and through a ModuleInfo it hands out; links of 249, 250, 251 and 1000 characters; blanks; http, upper case and non-ASCII; an http context help link; the context help links of Application and Business Foundation. Not measured: a link of more than 250 bytes that holds a blank or a non-ASCII character.",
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
        ],
        since: "2026-12-26",
    },
}
