TablefilterQuotedBlankKept => {
    id: "tablefilter-quoted-blank-kept",
    assumed: "Evaluate into a TableFilter field stores the quoted blank `''` on a Code and a Text field and `<>''` on a Code field as written, so Format gives `Code=''`, `Code=<>''` and `Text Field=''` back (TableFilterBlankAndQuoted.al:85-87). `''` on an Enum or an Option whose first member is ordinal 0 with name and caption \" \" is stored as `' '` (:82 Enum, :84 Option). `''` on an Enum none of whose members has a blank name or caption is rejected in any condition position under GlobalLanguage 1033: with the result used Evaluate returns false and sets the last error, as a statement it raises that error; the text is `The value \"<text>\" can't be evaluated into type TableFilter. '' is not an option. The existing options are: <member captions joined by ,>`, the code `Evaluate:InvalidFilterExpression`, and the field keeps the filter it held (:83, :179-193: an empty field, a field that holds a filter, a statement, captions that differ from the names, a second condition). Under another language it refuses (the German text differs and is not served). Every other member list (a blank member that is not the first, a blank caption other than \" \", an Option without a blank member) keeps the result it had before this entry: an Enum with a blank member keeps `''` as written, under this id. Pinned besides: these stored texts fed to the Base Application page Table Filter and FieldRef.SetFilter select the blank member, the nonempty code and the blank codes (TableFilterEnumForms.al:468, :485, :579 and :587).",
    tests: "No Microsoft test: SShadowS's real-BC reading in al-runner issue 9625; al-runner issues 7132 and 7165 (the reporter's real-BC runs of TableFilterEnumForms.al:468, :485, :579 and :587).",
    probe: "Corpus PR 1947, format-evaluate/tablefilter-neutral/TableFilterBlankAndQuoted.al (codeunit \"TFQ Blank Quoted Tests\"): local BC of each supported major as a standalone app, then the corpus case in corpus CI; the values match SShadowS's real-BC reading in al-runner issue 9625. Cells: TableFilter_QuotedBlank_EnumOptionCodeText (:72-90), TableFilter_QuotedBlank_NoBlankEnum_Reads (:145-195).",
    awaiting: Awaiting {
        issues: &[7132, 7165, 9625],
        cases: &[
            r#"corpus-pr1947:"TFQ Blank Quoted Tests"/TableFilter_QuotedBlank_EnumOptionCodeText"#,
            r#"corpus-pr1947:"TFQ Blank Quoted Tests"/TableFilter_QuotedBlank_NoBlankEnum_Reads"#,
        ],
        since: "2026-12-04",
    },
}
