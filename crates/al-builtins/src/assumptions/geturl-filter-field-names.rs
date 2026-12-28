GetUrlFilterFieldNames => {
    id: "geturl-filter-field-names",
    assumed: "The filter= part of GetUrl with a Record or RecordRef and UseFilters true: a filtered Code, Text or Integer field of the table is named by its name whatever its Caption, CaptionML, translated caption or the current language is, and a quote in the name is doubled. Only the filters of the current filter group show. Served: a current group 0 with filters in groups 0 and 2, or in group 4 alone, where no filter in group 0 gives neither filter= nor bookmark=; and a current group 2 with a filter in group 2 and the others only in group 0, on fields that have no filter in group 2. Every other state refuses. A run is flagged when a shown field's caption differs from its name, its name has a quote, or the record has a filter or its current group outside 0.",
    tests: "An outside reporter's repro fails on a field whose caption differs from its name (al-runner issue 12253, with values of the 27 and 29 series; 21 tests of their app); no Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2973, tests/al-language/datatypes/system/geturl/GetUrlFilterFieldNames.al, codeunit 96750: GUF_OtherCaption_WritesName, GUF_PeriodCaption_WritesName, GUF_ThreeFilters_WriteNames, GUF_CaseOnlyCaption_WritesName, GUF_CaptionML_German_WritesName, GUF_OwnCaption_German_WritesName, GUF_CustomerNo_German_WritesName, GUF_QuoteInName_IsDoubled, GUF_Group2Filter_CurrentGroup0_NotShown, GUF_Group4Filter_CurrentGroup0_NotShown, GUF_Groups0And2_CurrentGroup0_ShowsGroup0, GUF_Groups0And2_SameField_ShowsGroup0, GUF_CurrentGroup2_ShowsGroup2Only, GUF_CurrentGroup2_NoGroup0Filter_Shown, GUF_RecordRef_WritesName.",
    awaiting: Awaiting {
        issues: &[12253],
        cases: &[r#"corpus-pr2973:"GUF Filter Field Names""#],
        since: "2026-12-27",
    },
}
