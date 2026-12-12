XliffOwnAppExtensionCaption => {
    id: "xliff-own-app-extension-caption",
    assumed: "A table whose extensions all belong to its own app and none declares a Caption or CaptionML reads its caption from the owning app's `Table <table> - Property Caption` unit (BC 27.5 de-DE: table `No. Series` reads `Nummernserie`). The source caption stays when the app's file has no unit. An extension from another app, or one declaring a Caption or CaptionML, keeps the refusal.",
    tests: "No Microsoft test. Measured on BC 27.5 under GlobalLanguage 1031: RecordRef.Open(308).Caption gives `Nummernserie` for table `No. Series` (Business Foundation), extended by that app's own legacy tableextension 308 which declares no Caption; the unit `Table 1351594800 - Property 2879900210` of Business Foundation's de-DE xlf has target `Nummernserie`.",
    probe: "corpus probe TlCaptionExtendedTable (not opened): a base app that ships a de-DE xlf with a table caption unit and extends its own table with a tableextension that declares no Caption, under GlobalLanguage 1031: TableCaption and RecordRef.Caption give the German target; an extension from another app, or one declaring a Caption or CaptionML, keeps the refusal.",
    awaiting: Awaiting {
        issues: &[],
        cases: &["no-open-probe:TlCaptionExtendedTable"],
        since: "2026-12-09",
    },
}
