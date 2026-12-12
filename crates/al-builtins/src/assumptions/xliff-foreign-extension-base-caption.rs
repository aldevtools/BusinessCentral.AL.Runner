XliffForeignExtensionBaseCaption => {
    id: "xliff-foreign-extension-base-caption",
    assumed: "A table of an app that ships no translation file of the language in force, whose caption only translation files of other apps could change (a table extension of such an app, none declaring a Caption or CaptionML), reads its source caption in TableCaption and RecordRef.Caption. An extension whose file of the language's family is for another culture, or cannot be read, keeps the refusal; a table whose own app ships the file reads its unit as before.",
    tests: "No Microsoft test. The MSU partner suite hits the shape on Business Central of the 27 series, minor 5 under GlobalLanguage 1031: table `General Ledger Setup` (Base Application, no translation file) extended by kraftwerk.Utilities' tableextension 5128583, whose de-DE file holds no unit for the base table's caption; RecordRef.Caption is read by Base Application's `Monitor Sensitive Field Data`.",
    probe: "corpus probe TlForeignExtensionBaseCaption (not opened): a base app with no xlf and a table with a Caption, extended by another app that ships a de-DE xlf, under GlobalLanguage 1031: TableCaption and RecordRef.Caption give the source caption; a cross-app unit for the table caption in the extension's file changes nothing; an extension file for another de-DE culture keeps the refusal.",
    awaiting: Awaiting {
        issues: &[],
        cases: &["no-open-probe:TlForeignExtensionBaseCaption"],
        since: "2026-12-11",
    },
}
