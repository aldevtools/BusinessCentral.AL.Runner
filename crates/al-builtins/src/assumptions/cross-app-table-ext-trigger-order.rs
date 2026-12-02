CrossAppTableExtTriggerOrder => {
    id: "cross-app-table-ext-trigger-order",
    assumed: "The table-level insert and delete triggers (OnBeforeInsert, OnInsert, OnAfterInsert, OnBeforeDelete, OnDelete, OnAfterDelete) of table extensions in two to four known apps outside Microsoft's, none of them the table's app, one extension per app declaring the trigger, run app by app in the order BC visits the apps for the OnBeforeValidate and OnAfterValidate triggers of extensions (al-vm `ext_validate_order.rs`, `Session::ext_triggers_in_order`): an app before the apps that depend on it, apps that do not depend on each other in ascending app id, where every reading of that visit order gives the same order for the apps involved. A test is flagged only where this order differs from the ascending object id order for the triggers whose body holds a statement (where the order moves only empty bodies, main's id order runs, unflagged). Main's id order, unflagged, not covered: the Modify and Rename triggers, two or more extensions of one app among them, five or more apps, an extension in a Microsoft app or in the table's own app (no order cell of this entry has one: the tables are in XApp A or Microsoft's apps, the extensions in XApp B, C, D and the test app; the placement of `table-ext-same-dependency-app` runs in that entry's order), and apps whose order the readings do not agree on.",
    tests: "No Microsoft test. Outside report: al-runner issue 6924 (a partner suite whose tables have extensions in several apps).",
    probe: "Corpus PR 1812 (open), table-objects/extensions/xrec-insert-delete/XRecPartialDepTests.al (header \"Extensions of different apps run in the order XApp B, D, C\", cells DepSame3_*), and its base corpus PR 1802 (open), XRecMsMultiAppsTests.al (Multi3_* and Multi4_*: XApp B, D, C, then the test app, whose extension ids are lower than XApp B's; Standard Text, Warehouse Class and Special Equipment), identical on the latest minor of majors 27, 28 and 29 on a local BC.",
    awaiting: Awaiting {
        issues: &[6924, 9785],
        cases: &[r#"corpus-pr1812:"LT XRW Dep Tests""#, r#"corpus-pr1802:"LT XRM Apps Tests""#],
        since: "2026-12-01",
    },
}
