XmlportRootOnceZeroRows => {
    id: "xmlport-root-once-zero-rows",
    assumed: "XmlPort export (the port of `zero_once_table_root`: Format = Xml, FormatEvaluate = Legacy, a root table element with MaxOccurs = Once and MinOccurs = Zero, field and text element children without triggers, OnAfterGetRecord its only trigger or no trigger) with no OnAfterGetRecord, with three or more rows, with Skip, Break or Quit requested in the OnAfterGetRecord of the first row, or with an OnPostXmlPort: OnAfterGetRecord runs once, for the first row, whatever the number of rows. A Skip, Break or Quit requested there leaves the export as the XML declaration alone, the Export returns Yes and raises no error, and a Quit also runs no OnPostXmlPort; a Skip or Break requested for a later row never happens, because the trigger does not run for a later row. The record OnPostXmlPort reads is the last row read: blank for no row, the first row for one row or after a Break, otherwise the second row, read ahead (also with no OnAfterGetRecord). Anything else about the root keeps its answer.",
    tests: "No Microsoft test. An outside report (al-runner issue 6924): an export of one customer or one deletion record through a root table element with MaxOccurs = Once and MinOccurs = Zero.",
    probe: "Corpus PR 2016 (commit 162bc6799), tests/al-language/xmlports/shapes-properties/XpRootTableOnceZeroRows.al, measured identical on BC 27.5, 28.5 and 29.0: ROR_NoTrigger_ZeroToThreeRows :325-341 (no trigger, `post:` for no row, `post:C1`, `post:C2`, `post:C2`), :355-371 (logging trigger: `agr:C1|post:C2` for two and three rows), ROR_EmptyTrigger_ThreeRows :550, ROR_Skip_FirstRow :384-395, ROR_Break_FirstRow :438-449, ROR_Quit_FirstRow :492-503, and the cases at the second and third row :407-425, :461-479, :515-533 (the trigger does not fire there).",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2016:"XP ROR Tests""#],
        since: "2026-12-07",
    },
}
