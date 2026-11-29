XmldocumentReadfromOutstream => {
    id: "xmldocument-readfrom-outstream",
    assumed: "`B := XmlDocument.ReadFrom(OutS, XD);`, a local OutStream as the first of two arguments and a local XmlDocument as the second, the result assigned, does not compile: AL0133 `Argument 1: cannot convert from 'OutStream' to 'Text'` at the first argument (al-sema `check/builtin_args.rs`). The same call with an InStream compiles. The call as a statement, the forms with XmlReadOptions, another argument type and a parameter or global are not judged and compile as before. A compile refusal ends before any test runs, so it carries no flagged-pass mark.",
    tests: "No Microsoft test. Outside report al-runner issue 9586: its repro gives AL0133 at argument 1 on AL compilers 16.2.28.57946 (runtime 16.0), 17.0.34.45391 (17.0) and 18.0.43.1464 (18.0), each with the System.app of its own release; the InStream form compiles on AL 18.",
    probe: "Wanted: a must-not-compile case `<n>-xmldocument-readfrom-outstream.al` with `// @expect AL0133 | Argument 1: cannot convert from 'OutStream' to 'Text'` (listed for the probe writer; no corpus pull request yet). The awaited file name is the planned one; the probe's pull request sets its number here.",
    awaiting: Awaiting {
        issues: &[9586],
        files: &["tests/must-not-compile/cases/xmldocument-readfrom-outstream.al"],
        since: "2026-11-29",
    },
}
