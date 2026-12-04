TablefilterDecimalAtLeastKept => {
    id: "tablefilter-decimal-at-least-kept",
    assumed: "Evaluate into a TableFilter field stores these filters as written: on a Decimal field `>=<digits>` (up to nine digits) and `>=` before a number in the form BC stores it with a fraction, also with a minus sign or the integer part 0 (`>=40.5`, `>=-4.5`, `>=0.5`, `>=-0.5`), and `<a>..<b>` of two whole numbers of two digits (`40..50`); on an Integer field `>=<digits>` (`>=40`, `>=1`). A Decimal whole number of one or two digits in single quotes is stored without them (`'40'` gives `40`). Measured: TableFilterBlankAndQuoted.al:101-105 and :205-207 (Decimal) and :134, :137-138 (Integer fields with a literal CaptionClass). Pinned besides: the stored `>=40` fed to the Base Application page Table Filter and FieldRef.SetFilter selects the row at 42.5 and not the one at 17.5 (TableFilterEnumForms.al:539). Every other Decimal and Integer filter keeps the result it had before this entry.",
    tests: "No Microsoft test: SShadowS's real-BC reading in al-runner issue 9625; al-runner issue 7164 (the reporter's real-BC run of TableFilterEnumForms.al:539).",
    probe: "Corpus PR 1947, format-evaluate/tablefilter-neutral/TableFilterBlankAndQuoted.al (codeunit \"TFQ Blank Quoted Tests\"): local BC of each supported major as a standalone app, then the corpus case in corpus CI; the values match SShadowS's real-BC reading in al-runner issue 9625. Cells: TableFilter_Decimal_Forms (:93-108), TableFilter_CaptionClass_Fields (:124-145), TableFilter_Decimal_AtLeast_SignAndZero (:199-209).",
    awaiting: Awaiting {
        issues: &[7164, 9625],
        cases: &[
            r#"corpus-pr1947:"TFQ Blank Quoted Tests"/TableFilter_Decimal_Forms"#,
            r#"corpus-pr1947:"TFQ Blank Quoted Tests"/TableFilter_CaptionClass_Fields"#,
            r#"corpus-pr1947:"TFQ Blank Quoted Tests"/TableFilter_Decimal_AtLeast_SignAndZero"#,
        ],
        since: "2026-12-04",
    },
}
