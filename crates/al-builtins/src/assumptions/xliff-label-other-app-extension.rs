XliffLabelOtherAppExtension => {
    id: "xliff-label-other-app-extension",
    assumed: "A Label, global or local to a procedure, that a table, page or report extension declares on an object of another app is translated by the unit of the extension's own app that the compiler writes under the extension itself (`TableExtension <hash> - NamedType <hash>`, `PageExtension ...`, `ReportExtension ...`). Marked only where the read differs from the source text. An extension of an object of the same app keeps the unit under the extended object (corpus Translations/AL Language Coverage Tests.da-DK.xlf:246-250).",
    tests: "No Microsoft test. Passed on the 28 series, minor 5, for table, page and report extensions of Base Application objects under GlobalLanguage 1031 and 1043.",
    probe: "Corpus PR 2635 (localization/app-xliff/caption-class-language/LtCapSrcLabel.al, codeunit 97805).",
    awaiting: Awaiting {
        issues: &[11286],
        cases: &[
            r#"corpus-pr2635:"LT CapSrc Label""#,
        ],
        since: "2026-12-24",
    },
}
