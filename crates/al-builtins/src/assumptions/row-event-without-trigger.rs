RowEventWithoutTrigger => {
    id: "row-event-without-trigger",
    assumed: "A page with a source table that does not declare OnAfterGetRecord, and whose OnAfterGetRecordEvent has at least one subscriber, reads its rows as if it declared an empty OnAfterGetRecord. The event is raised after each such read, after the OnAfterGetRecord of a page extension that has one. Served for the page types Card (also a page without the PageType property), List, Document, ListPlus, StandardDialog, NavigatePage, Worksheet, ListPart and CardPart, when every subscriber of the event is compiled and its codeunit does not declare EventSubscriberInstance = Manual. Refused when the page opens, as before: a Manual subscriber codeunit, a subscriber this program has no code for, and every other page type (RoleCenter, HeadlinePart, ConfirmationDialog, API). Refused as before too, although measured: a page other than a Card that also has a subscriber of OnAfterGetCurrRecordEvent and declares neither OnAfterGetRecord nor OnAfterGetCurrRecord, because the runner raises the second event at other rows than Business Central there (issue 12123). OnAfterGetCurrRecordEvent on a page without its trigger is not part of this entry. The empty trigger is seen by the reading of rows and by these checks: the open of a page that runs code, a control's OnValidate that reads xRec, a CaptionClass on a card with no code on the row, a lookup whose handler only closes, and GoToKey that misses on a page with parts. Three other checks still see the page as without triggers, because no test reaches them with such a page: a page extension that binds Visible of a column to its own variable, the two part pages read before the SetValue of a control that an extension changes, and the parts that a host inserts through code.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2848 (open), tests/al-language/events/page-events/GetRecordEventListTests.al, GetRecordEventCardTests.al, GetRecordEventOtherTypesTests.al and GetRecordEventPartsTests.al: the tests with _GNone_ (no trigger) and with _GEmpty_ (an empty trigger) in the name assert the same values, and the tests with _GExt_ (the trigger only in a page extension) assert what those with _GLog_ (the page's own trigger) do. Corpus PR 2922 (open), tests/al-language/pages/parts/SelectionFilterNoRowRound1.al: the filtered and the hidden part. Both were observed on the 28 series with a standalone app. The tests BothNone_ of GetRecordEventListTests.al are the refused List with subscribers of both events; the tests BothNone_ of GetRecordEventCardTests.al are the served Card. Not measured: a Manual subscriber codeunit, and the page types this entry refuses.",
    awaiting: Awaiting {
        issues: &[12123, 11926],
        cases: &[
            r#"corpus-pr2848:"PGE List Tests"/GNone_View"#,
            r#"corpus-pr2848:"PGE List Tests"/GNone_Edit"#,
            r#"corpus-pr2848:"PGE Card Tests""#,
            r#"corpus-pr2848:"PGE Other Tests""#,
            r#"corpus-pr2848:"PGE Part Tests""#,
            r#"corpus-pr2922:"LT R1B AHSub Tests""#,
            r#"corpus-pr2922:"LT R1B HHSub Tests""#,
            r#"corpus-pr2922:"LT R1B GHSub Tests""#,
            r#"corpus-pr2922:"LT R1B APSub Tests""#,
            r#"corpus-pr2922:"LT R1B GPSub Tests""#,
        ],
        since: "2026-12-27",
    },
}
