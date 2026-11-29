ListNewLineExtraCodeCodedCueGroupPart => {
    id: "list-new-line-extra-code-coded-cue-group-part",
    assumed: "A List page of the page-with-code shape with other code (list-new-line-extra-code-coded, with the properties of list-new-line-extra-code-coded-page-properties) whose FactBox part shows a cuegroup, with or without a Caption, and fields with DrillDown = true, Style = Unfavorable and an OnDrillDown trigger, in or outside the cuegroup. The open, the landing, the refresh and the later steps run as on the page without them, and the cue field reads as its part sets it. The page is flagged from its open on. A drill-down the test invokes, another Style value and another property keep the earlier behavior.",
    tests: "No Microsoft test: al-runner issue 9655, its item on a FactBox with a cuegroup (the reporter's repro, 1 test, green on real Business Central 29.1).",
    probe: "Corpus pull request 1694 (open), tests/al-language/pages/currpage/ListNewLineExtraCodeCodedCueGroupPart.al, the cells :992-1044, 4 tests: the repro of the item :992, the cuegroup field with ApplicationArea only :1006, the drill-down field outside a cuegroup :1020, the cuegroup with a Caption :1034; green on a local Business Central 29.1 container, 3 runs of 3.",
    awaiting: Awaiting {
        issues: &[9655],
        files: &["tests/al-language/pages/currpage/ListNewLineExtraCodeCodedCueGroupPart.al"],
        since: "2026-11-29",
    },
}
