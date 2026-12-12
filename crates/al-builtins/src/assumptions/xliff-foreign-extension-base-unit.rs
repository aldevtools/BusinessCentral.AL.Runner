XliffForeignExtensionBaseUnit => {
    id: "xliff-foreign-extension-base-unit",
    assumed: "A table of an app that ships a translation file of the language in force, extended by another app's tableextension that declares no Caption or CaptionML and whose translation files hold no unit for the table's caption, reads its caption from the owning app's file, as a table no extension extends does. A foreign extension that declares a caption, whose file of the language's family holds a unit for the table's caption, that could not be read, or whose files are not read keeps the refusal.",
    tests: "No Microsoft test. Measured on Business Central of the 27 series, minor 6 under GlobalLanguage 1031 (Culture Probe codeunit 51100 P41BaseCaptionForeignExtension): table `General Ledger Setup` (Base Application, de-DE file, unit `Table General Ledger Setup - Property Caption`) extended by the probe app's tableextension that declares no Caption reads `Finanzbuchhaltung Einrichtung` in `TableCaption` and `RecordRef.Caption`. The MSU partner suite hits the same shape through kraftwerk.Utilities' tableextension 5128583.",
    probe: "corpus probe TlForeignExtensionBaseUnit (not opened): an app with a de-DE xlf and a table with a Caption, extended by another app whose de-DE xlf holds no unit for the table's caption, under GlobalLanguage 1031: TableCaption and RecordRef.Caption give the owning app's unit; a foreign unit for the table caption, a caption-less extension whose file of the language holds that unit, and a declared caption keep the refusal.",
    awaiting: Awaiting {
        issues: &[],
        cases: &["no-open-probe:TlForeignExtensionBaseUnit"],
        since: "2026-12-11",
    },
}
