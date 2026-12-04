ExtRequestControlUnshownBaseVariable => {
    id: "ext-request-control-unshown-base-variable",
    assumed: "On the request page of a report, controls of reportextensions of the report's own app that change the run, bound to a variable of the base report that no control of the base shows (al-sema lower/pages.rs `ext_mirror`, al-vm pages/request.rs `unshown_mirror`). The controls of the extension with the lowest object id write the variable, each of them, and the last write wins; a control of an extension with a higher id is dead: its SetValue is dropped and its Value reads the variable. The parameters text lists the variable once, under its name, a Decimal, Date or Code formatted, a Boolean as true or false, an Option or Enum as its ordinal. A parameters text that names the variable sets it; one that names a dead control sets nothing. A SaveValues request page closed by SaveAsXml stores the variable with the base's variables. Served for a variable of type Integer, Text, Decimal, Date, Boolean, Option, Enum or Code; a variable of any other type, and controls of extensions of more than one app, keep the drop of every extension control, and their parameters text keeps the refusal. Refused: the OK close of a SaveValues request page (al-runner issue 10266).",
    tests: "No Microsoft test reaches this shape.",
    probe: "Corpus PR 1927 (aldevtools/BusinessCentral.AL.Language.Tests, open), tests/al-language/reports/extensions/ReportExtRequestPageSharedVariable.al: two extensions set the lower id :825 and :867, the higher id :839 and :882, both :853 and :897, seeded by the variable name :913 and by the higher-id control name :930, the higher id declared first :1230-1273, placed first :1312-1355, three extensions :1399-1471, one extension with two controls :983-1055, the types :1094-1137; tests/al-language-onprem/reports/layouts-saveas/ReportExtSaveValuesSharedVariable.al:219 (SaveAsXml close). Measured on a local BC of each supported major with the same values.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr1927:"RXM Mirror Probe""#, r#"corpus-pr1927:"RXS SaveValues SaveAsXml""#],
        since: "2026-12-04",
    },
}
