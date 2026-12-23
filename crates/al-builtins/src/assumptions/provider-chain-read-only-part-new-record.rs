ProviderChainReadOnlyPartNewRecord => {
    id: "provider-chain-read-only-part-new-record",
    assumed: "A read-only ListPart of a Provider chain on a Card, Document or ListPlus whose stored row has no lines for it runs OnNewRecord and then OnAfterGetCurrRecord once on the blank record, the constant link values in place: as the host moves to that row or opens on it, on a page the test opened or one Page.Run or RunModal handed to a handler. A read-only CardPart that is a Provider in the FactBoxes area of a Card, Document or ListPlus, opened for edit, runs OnNewRecord and OnAfterGetCurrRecord at the same points, on a page the test opened or one handed to a handler by Page.Run or RunModal; also a part without OnNewRecord.",
    tests: "No Microsoft test.",
    probe: "Corpus pull request 2515 (merged, not pinned yet), objects/page/properties/provider/ObjPlpProviderTests.Codeunit.al: the trigger trace of both parts after GoToKey to a header without lines, OpenEdit and OpenView. Open corpus pull request 2546, ObjPlrProviderTests.Codeunit.al beside it: Document and ListPlus hosts, pages handed to a handler, parts a page extension added and a row stored later.",
    awaiting: Awaiting {
        issues: &[7748],
        cases: &[r#"corpus-pr2515:"OBJ PLP Provider Tests""#, r#"corpus-pr2546:"OBJ PLR Provider Tests""#],
        since: "2026-12-22",
    },
}
