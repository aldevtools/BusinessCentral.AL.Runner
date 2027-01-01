InterfaceListOfOtherApp => {
    id: "interface-list-of-other-app",
    assumed: "A family of interfaces with a list of bases that spans the app of the code and one other app, in the `extends` clauses the pinned corpus does not have: an interface of the other app over any number of roots, lists and one-base interfaces of that app (the probe has lists of three and of twelve roots), and a local list with a list, a chain or a one-base interface of the other app beside other bases, or with a root of the other app reached through local one-base interfaces. A call through each interface of the family runs the procedure of the codeunit in the variable, an assignment to each base keeps the codeunit, and a base variable `is` the derived interface. Implemented by codeunits of the app of the code, or by a codeunit or an enum of the other app. Served, marked, only where main refused the family (al-sema `lower/multi_extends.rs` `family_measured`). Not measured, so refused: such a family with a default member, with an enum of the app of the code, or over interfaces of a third app.",
    tests: "No Microsoft test. Local BC 29.0 (29.0.54011.55816), the tests of the probe in a pair of apps: all pass, and all fail with one wrong expected value.",
    probe: "Corpus pull request 2999 (branch 10632-other-app-list-of-many), tests/al-language/language/interfaces/general/LTIWCrossAppWide.Codeunit.al with tests/al-language-internals-fixture/LTIWFCrossAppWide.al, and the compile errors of a member declared again (al-sema `alcodes/interface_extends.rs`).",
    awaiting: Awaiting {
        issues: &[10632],
        cases: &[
            r#"corpus-pr2999:"LT IW CrossApp Wide Test""#,
            "must-not-compile:3930-interface-list-redeclares-other-app-member-built-in-types",
            "must-not-compile:3931-interface-list-redeclares-other-app-member-object-types",
            "must-not-compile:3932-interface-list-redeclares-other-app-member-object-by-number",
            "must-not-compile:3933-interface-list-other-app-root-and-local-same-member-record",
            "must-not-compile:3934-interface-list-other-app-root-and-local-same-member-page",
            "must-not-compile:3935-interface-extends-redeclares-member-object-by-number",
        ],
        since: "2027-01-01",
    },
}
