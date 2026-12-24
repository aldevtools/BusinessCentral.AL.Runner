HttpOutboundPrompt => {
    id: "http-outbound-prompt",
    assumed: "A request that goes out for real: no [HttpClientHandler] is bound under no TestHttpRequestPolicy property or AllowAllOutboundRequests, or the bound one returns true under no property, AllowAllOutboundRequests or AllowOutboundFromHandler. Made by a test method outside a handler and a page background task, to a target that fails before any connection (an internal address or a host under .invalid), it reads the \"NAV App Setting\" row of the sending app first. A row with 'Allow HttpClient Requests' false blocks it and true lets it out, with no prompt, with or without a [StrMenuHandler], also inside a TryFunction. With no row, a bound [StrMenuHandler] and outside a TryFunction it asks the prompt 'Allow Always,Allow Once,Block Always,Block Once' with the default 1 and an instruction that names the sending app. 1 is Allow Always, 2 Allow Once, 3 Block Always, any other number Block Once. An Always answer inserts the row in the current transaction, so rollback, Commit and later tests follow the store. A blocked request answers false with status 400, the block reason, IsBlockedByEnvironment and no last error; with the result unused the reason is raised with code HttpRequest. An allowed request to a target that is not 127.x, localhost or [::1] fails as with no prompt. An allowed request to https://127.0.0.1:1 fails with ConnectionError on the versions where the reporter measured it after Allow Once; Allow Always and a true row allow the same request. Whether the runner serves the prompt is decided before the [StrMenuHandler] runs: every other request to 127.x, localhost or [::1] that no false row blocks, a request with no row inside a TryFunction (an Always answer there gave a lock timeout in one run and wrote the row in another), and a request with no row and no [StrMenuHandler] keep their earlier answer, and the [StrMenuHandler] is not called. GetLastErrorText(true) of a failed or blocked request after a prompt or a stored row equals GetLastErrorText().",
    tests: "An outside reporter's five tests of a failed HttpClient.Send under the prompt (al-runner issue 10323).",
    probe: "BusinessCentral.AL.Language.Tests PR 2565 (merged, not in the pinned corpus): tests/al-language/http/client/HttpOutboundPromptScope.al; PR 2650 (open): HttpOutboundPromptRow.al in the same folder, held from PR CI; PR 1958 (merged, not in the pinned corpus): HttpSendFailurePrompt.al. No corpus case measures the ConnectionError. Not measured: the loopback error on BC online, Windows beyond the reporter's run.",
    awaiting: Awaiting {
        issues: &[10323],
        cases: &[
            r#"corpus-pr1958:"LT Http Send Prompt""#,
            r#"corpus-pr2565:"LT Http Prompt Scope""#,
            r#"corpus-pr2650:"LT Http Prompt FromHandler""#,
            r#"corpus-pr2650:"LT Http Prompt BlockPolicy""#,
            r#"corpus-pr2650:"LT Http Prompt AllowAll Row""#,
            r#"corpus-pr2650:"LT Http Prompt Row Seq""#,
        ],
        since: "2026-12-23",
    },
}
