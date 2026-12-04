ReportPreviewOpenEditLayoutFormatError => {
    id: "report-preview-openedit-layout-format-error",
    assumed: "On the majors where al_version::report_preview_open_edit_raises answers true, a TestPage's OpenEdit of a ReportPreview page with a source table, one group with one field, no trigger, no extension and no subscriber raises \"The identifier 'ReportLayoutFormat' could not be found.\" before the page shows. Its error code is not measured: the code readers refuse. On the other majors the page opens.",
    tests: "No Microsoft test. Corpus PR https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/1538 (merged at 703ba05e, not yet pinned), testpage/GetFieldByControlId.al:2643-2659 ReportPreview_GetFieldMissingId on page 97741 \"LT GFI Report Preview\" (:2338), measured on every supported major by the corpus CI.",
    probe: "Pin corpus PR 1538 with the next corpus bump; then turn al_version::report_preview_open_edit_raises into a gate with GetFieldByControlId.al:2648 as its evidence and delete this entry. Not measured, main's result kept: OpenView, OpenNew, Trap with Page.Run, an OpenEdit of a ReportPreview page with a trigger, without a source table, extended, subscribed or as a part.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr1538:"LT GFI Kinds Tests"/ReportPreview_GetFieldMissingId"#],
        since: "2026-12-03",
    },
}
