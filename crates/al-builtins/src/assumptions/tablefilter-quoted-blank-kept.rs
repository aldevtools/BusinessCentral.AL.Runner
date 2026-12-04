TablefilterQuotedBlankKept => {
    id: "tablefilter-quoted-blank-kept",
    assumed: "Evaluate into a TableFilter field stores the quoted blank `''` on a Code and a Text field and `<>''` on a Code field as written, so Format gives `Code=''`, `Code=<>''` and `Text Field=''` back (TableFilterBlankAndQuoted.al:85-87). `''` on an Enum or an Option whose first member is ordinal 0 with name and caption \" \" is stored as `' '` (:82 Enum, :84 Option). `''` on an Enum none of whose members has a blank name or caption makes Evaluate return false (:83, on an empty field); Evaluate as a statement there refuses (its error text is not measured). Every other member list (a blank member that is not the first, a blank caption other than \" \", an Option without a blank member) keeps the result it had before this entry: an Enum with a blank member keeps `''` as written, under this id. Pinned besides: these stored texts fed to the Base Application page Table Filter and FieldRef.SetFilter select the blank member, the nonempty code and the blank codes (TableFilterEnumForms.al:468, :485, :579 and :587).",
    tests: "No Microsoft test: SShadowS's real-BC reading in al-runner issue 9625; al-runner issues 7132 and 7165 (the reporter's real-BC runs of TableFilterEnumForms.al:468, :485, :579 and :587).",
    probe: "Corpus PR 1947, format-evaluate/tablefilter-neutral/TableFilterBlankAndQuoted.al (codeunit \"TFQ Blank Quoted Tests\"): local BC of each supported major as a standalone app, then the corpus case in corpus CI; the values match SShadowS's real-BC reading in al-runner issue 9625. Cells: TableFilter_QuotedBlank_EnumOptionCodeText (:72-90).",
    awaiting: Awaiting {
        issues: &[7132, 7165, 9625],
        cases: &[
            r#"corpus-pr1947:"TFQ Blank Quoted Tests"/TableFilter_QuotedBlank_EnumOptionCodeText"#,
        ],
        since: "2026-12-04",
    },
}
