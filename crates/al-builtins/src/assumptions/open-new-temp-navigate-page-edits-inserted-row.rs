OpenNewTempNavigatePageEditsInsertedRow => {
    id: "open-new-temp-navigate-page-edits-inserted-row",
    assumed: "TestPage.OpenNew() of a NavigatePage over a temporary source whose only own trigger is OnOpenPage, which inserted the one row of the temporary table (`Rec.Init(); Rec.Insert();`), shows that row as OpenEdit would also when the page or its table has what the pinned pages of OpenNewTempOnOpenPageRow.al (al-vm pages/open/temp_navigate_new.rs `pinned_page`) do not have: a page property among Caption, Permissions, `Extensible = false`, `Editable = true`, ApplicationArea and UsageCategory, or a table with field triggers or an OnDelete trigger (no TableType, no OnInsert, OnModify or OnRename, no extension, no subscriber). Rec unfiltered on the stored row, which holds the values of Init(). Every other page keeps the new row of OpenNew.",
    tests: "Email - SMTP Connector, SMTP Account Auth Tests: TestAccountNameValidation, TestOAuth2FlowWithoutCustomOAuth and the other tests that open page SMTP Account Wizard with OpenNew and SetValue (22 of 47), which pass on BC. The shape without those properties and triggers is pinned by tests/al-language/pages/opennew-findrecord/OpenNewTempOnOpenPageRow.al (:167 NavTemp_OpenNew_SetValue_Close).",
    probe: "OpenNewTempOnOpenPageRow.al's page 64863 with the page properties Caption, Permissions, `Extensible = false`, `Editable = true`, ApplicationArea and UsageCategory, and over a table with an OnValidate trigger on the field set and an OnDelete trigger: OpenNew, the value shown, SetValue, Close, the rows of the database table.",
    awaiting: Awaiting {
        issues: &[7811],
        files: &["tests/al-language/pages/opennew-findrecord/OpenNewTempOnOpenPageRowProps.al"],
        since: "2026-11-29",
    },
}
