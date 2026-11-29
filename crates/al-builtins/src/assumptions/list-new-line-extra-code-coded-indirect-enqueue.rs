ListNewLineExtraCodeCodedIndirectEnqueue => {
    id: "list-new-line-extra-code-coded-indirect-enqueue",
    assumed: "A List page of the page-with-code shape with other code (list-new-line-extra-code-coded, with the properties of list-new-line-extra-code-coded-page-properties) whose third FactBox enqueues its page background task from OnAfterGetCurrRecord through a procedure of the part, local or not, called without arguments, which calls CurrPage.EnqueueBackgroundTask itself. The open, the landing, the refresh, the task and the later steps run as when the trigger enqueues the task itself. The page is flagged from its open on. A procedure that enqueues through another call, one with arguments, and one of another object keep the earlier behavior.",
    tests: "No Microsoft test: al-runner issue 9655, its item on a FactBox that enqueues its task through a local procedure (the reporter's repro, 1 test, green on real Business Central 29.1).",
    probe: "Corpus pull request 1695 (open), tests/al-language/pages/currpage/ListNewLineExtraCodeCodedIndirectEnqueue.al, the cells :588-612, 2 tests: a local procedure, the repro of the item :588, and a procedure that is not local :602; green on a local Business Central 29.1 container, 3 runs of 3.",
    awaiting: Awaiting {
        issues: &[9655],
        files: &["tests/al-language/pages/currpage/ListNewLineExtraCodeCodedIndirectEnqueue.al"],
        since: "2026-11-29",
    },
}
