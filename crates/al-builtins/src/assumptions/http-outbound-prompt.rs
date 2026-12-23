HttpOutboundPrompt => {
    id: "http-outbound-prompt",
    assumed: "A request that no [HttpClientHandler] answers, under no TestHttpRequestPolicy property, sent by a test method with a [StrMenuHandler], to 127.0.0.1 port 1, localhost port 1 or a host under .invalid, asks the prompt 'Allow Always,Allow Once,Block Always,Block Once' with an instruction that names the calling extension. Block Once and Block Always answer false with status 400, the block reason and IsBlockedByEnvironment, and no last error; with the result unused the reason is raised with code HttpRequest. Allow Once and Allow Always fail as the request does with no prompt, except that 127.0.0.1 port 1 gives HttpRequest:HttpRequest with ConnectionError. No corpus case measures that error: its only evidence is an outside reporter's run on Windows (al-runner issue 10323); the BC on Linux cells give HttpRequest:Security there. An answer that names none of the four options is not measured, and the request then goes out as with no prompt. After Allow Always or Block Always the same target asks nothing more in the same test method, and under TransactionModel AutoRollback the answer is gone in the next test. GetLastErrorText(true) of these errors, and of a failed request to these targets with no prompt, equals GetLastErrorText().",
    tests: "An outside reporter's five tests of a failed HttpClient.Send under the prompt (al-runner issue 10323).",
    probe: "BusinessCentral.AL.Language.Tests PR 1958 (merged, not in the pinned corpus): tests/al-language/http/client/HttpSendFailurePrompt.al. Not measured: the error of 127.0.0.1 and localhost on BC online, localhost after Allow on Windows.",
    awaiting: Awaiting {
        issues: &[10323],
        cases: &[r#"corpus-pr1958:"LT Http Send Prompt""#],
        since: "2026-12-23",
    },
}
