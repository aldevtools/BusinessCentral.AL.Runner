ProviderChainReadOnlyPartNewRecord => {
    id: "provider-chain-read-only-part-new-record",
    assumed: "A read-only ListPart of a Provider chain on a Card, Document or ListPlus whose stored row has no lines for it runs OnNewRecord and then OnAfterGetCurrRecord once on the blank record, the constant link values in place: as the host moves to that row or opens on it, on a page the test opened or one Page.Run or RunModal handed to a handler.",
    tests: "No Microsoft test.",
    probe: "Open corpus pull request 2515, objects/page/properties/provider/ObjPlpProviderTests.Codeunit.al: the trigger trace of both parts after GoToKey to a header without lines, OpenEdit and OpenView.",
    awaiting: Awaiting {
        issues: &[7748],
        cases: &[r#"corpus-pr2515:"OBJ PLP Provider Tests""#],
        since: "2026-12-22",
    },
}
