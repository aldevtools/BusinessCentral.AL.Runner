XmldocumentReadfromOutstream => {
    id: "xmldocument-readfrom-outstream",
    assumed: "`B := XmlDocument.ReadFrom(OutS, XD);`, a local OutStream as the first of two arguments and a local XmlDocument as the second, the result assigned, does not compile: AL0133 `Argument 1: cannot convert from 'OutStream' to 'Text'` at the first argument (al-sema `check/builtin_args.rs`). The same call with an InStream compiles. The call as a statement, the forms with XmlReadOptions, another argument type and a parameter or global are not judged and compile as before. A compile refusal ends before any test runs, so it carries no flagged-pass mark.",
    tests: "No Microsoft test. Outside report al-runner issue 9586: its repro gives AL0133 at argument 1 on AL compilers 16.2.28.57946 (runtime 16.0), 17.0.34.45391 (17.0) and 18.0.43.1464 (18.0), each with the System.app of its own release; the InStream form compiles on AL 18.",
    probe: "Corpus PR https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/1689 (open): must-not-compile 3878-xmldocument-readfrom-outstream.al expects this AL0133; checked locally with the AL 18 compiler and the symbols of the newest supported major.",
    awaiting: Awaiting {
        issues: &[9586],
        files: &["tests/must-not-compile/cases/3878-xmldocument-readfrom-outstream.al"],
        since: "2026-11-29",
    },
}
