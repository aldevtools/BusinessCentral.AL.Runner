HttpOutboundPrompt => {
    id: "http-outbound-prompt",
    assumed: "A request that no [HttpClientHandler] answers (none bound, or the bound one returns true), under no TestHttpRequestPolicy property or AllowAllOutboundRequests, made by a test method outside a handler and a page background task, to a target that fails before any connection (an internal address or a host under .invalid), reads the \"NAV App Setting\" row of the sending app first. A row with 'Allow HttpClient Requests' true lets the request out with no prompt and false blocks it, with or without a [StrMenuHandler]. With no row and a bound [StrMenuHandler] it asks the prompt 'Allow Always,Allow Once,Block Always,Block Once' with the default 1 and an instruction that names the sending app. 1 is Allow Always, 2 Allow Once, 3 Block Always, any other number Block Once. An Always answer inserts the row in the current transaction, so rollback, Commit and later tests follow the store. A blocked request answers false with status 400, the block reason, IsBlockedByEnvironment and no last error; with the result unused the reason is raised with code HttpRequest. An allowed request fails as with no prompt. For 127.0.0.1, localhost and [::1] an allowed request is served only for https://127.0.0.1:1 answered Allow Once on the versions where the reporter measured ConnectionError. Elsewhere on those three the runner keeps the request's earlier answer. It also keeps it with no row and no [StrMenuHandler], and for an Always answer inside a TryFunction (BC there gave a lock timeout, or wrote the row). GetLastErrorText(true) of a failed or blocked request after a prompt or a stored row equals GetLastErrorText().",
    tests: "An outside reporter's five tests of a failed HttpClient.Send under the prompt (al-runner issue 10323).",
    probe: "BusinessCentral.AL.Language.Tests PR 2565 (open): tests/al-language/http/client/HttpOutboundPromptScope.al; PR 1958 (merged, not in the pinned corpus): HttpSendFailurePrompt.al. No corpus case measures the ConnectionError. Not measured: the loopback error on BC online, Windows beyond the reporter's run.",
    awaiting: Awaiting {
        issues: &[10323],
        cases: &[
            r#"corpus-pr1958:"LT Http Send Prompt""#,
            r#"corpus-pr2565:"LT Http Prompt Scope""#,
        ],
        since: "2026-12-23",
    },
}
