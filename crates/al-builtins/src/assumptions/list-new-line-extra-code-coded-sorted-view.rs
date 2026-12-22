ListNewLineExtraCodeCodedSortedView => {
    id: "list-new-line-extra-code-coded-sorted-view",
    assumed: "A List page of the page-with-code shape with other code (list-new-line-extra-code-coded) that also declares a SourceTableView which only sorts, ascending: on one field that a two-field key has second and no key begins with (an ad hoc sort order), or on the two fields of a key (a secondary key, or the primary key written out). Opened by a Page.RunModal statement on a record in the primary key, ascending, filtered to one empty group, so that Rec is in the view's key or ad hoc order: the open, the landing, its refresh and the later steps run as on the page in the primary key. A view with a WHERE part, a descending order, another number of fields, a key named in part, a field in no key or first in a key, and a record handed in another key or descending keep the earlier behavior. A TableRelation on the landing control (list-new-line-extra-code-coded-landing-relation) or on the later control over a table field with code (list-new-line-extra-code-coded-later-relation-code) is taken with the sorted view; on the later control over a table field without code it keeps the earlier behavior with a sorted view.",
    tests: "No Microsoft test: al-runner issue 9603 (the reporter's repro, 1 test, green on real Business Central 29.1).",
    probe: "Corpus pull request 1679 (open), tests/al-language/pages/currpage/ListNewLineExtraCodeCodedSortedView.al, the cells :976-1044, 5 tests: sorting on a field no key begins with :976 (the repro of 9603), the whole secondary key :1004, the primary key written out :1032; the same sorting descending :990 and the secondary key descending :1018 are measured too and keep the earlier behavior; green on a local Business Central 29.1 container, 3 runs of 3. With a related control: the same pull request, ListNewLineExtraCodeCodedSortedViewRelation.al, the cells of the merged relation probes with the sorted view of :976 added, 12 tests: the landing control with a TableRelation :573-647, the later control with a TableRelation over a table field with code :1175-1252; green on a local Business Central 29.1 container, 3 runs of 3.",
    awaiting: Awaiting {
        issues: &[9603],
        cases: &[
            r#"corpus-pr1679:"LT NZ2 Tests""#,
            r#"corpus-pr1679:"LT NX6 Tests""#,
            r#"corpus-pr1679:"LT NX7 Tests""#,
        ],
        since: "2026-11-29",
    },
}
