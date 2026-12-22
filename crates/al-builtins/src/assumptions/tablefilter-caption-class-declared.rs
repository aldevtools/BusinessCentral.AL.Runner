TablefilterCaptionClassDeclared => {
    id: "tablefilter-caption-class-declared",
    assumed: "Evaluate into a TableFilter field finds a field with a literal CaptionClass by its name and stores it by its declared caption (the Caption property, else the English CaptionML, else its name), the text the virtual Field table gives as \"Field Caption\"; any other text that names no field (also the caption the CaptionClass resolves to) is an unknown field. Measured: CaptionClass areas 3, XYZ and 99 by field name store the Caption (`Nominal Price=>=40`, `Area Cap=>=1`, `Num Cap=>=1`), the Caption itself finds the field, the resolved caption `Displayed Price` makes Evaluate return false, and the Field table's \"Field Caption\" is the Caption (TableFilterBlankAndQuoted.al:134-139). Pinned besides: TableFilterEnumForms.al:539 and :551. A caption from CaptionML of such a field is not measured.",
    tests: "No Microsoft test: SShadowS's real-BC reading in al-runner issue 9625; al-runner issue 7164 (the reporter's real-BC runs of TableFilterEnumForms.al:539 and :551).",
    probe: "Corpus PR 1947, format-evaluate/tablefilter-neutral/TableFilterBlankAndQuoted.al (codeunit \"TFQ Blank Quoted Tests\"): local BC of each supported major as a standalone app, then the corpus case in corpus CI; the values match SShadowS's real-BC reading in al-runner issue 9625. Cells: TableFilter_CaptionClass_Fields (:124-145).",
    awaiting: Awaiting {
        issues: &[7164, 9625],
        cases: &[
            r#"corpus-pr1947:"TFQ Blank Quoted Tests"/TableFilter_CaptionClass_Fields"#,
        ],
        since: "2026-12-04",
    },
}
