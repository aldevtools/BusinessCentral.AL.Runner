HttpMockedStatusRefused => {
    id: "http-mocked-status-refused",
    assumed: "Setting TestHttpResponseMessage.HttpStatusCode at run time accepts only the codes 100 to 103, 200 to 208, 226, 400 to 417, 421 to 424, 426, 428, 429, 431, 451, 500 to 508, 510 and 511. Any other Integer raises InvalidValue and leaves the response as it was: a code from 300 to 399 with the redirect text, every other code with the text for a code that is not valid. Measured for every Integer from -1000 to 5000 and for ten single values outside, the lowest and the highest Integer among them. The texts are measured under the GlobalLanguage ids 1033, 2057 and 3081 (English), 1031 (German) and 1030 (Danish), and follow GlobalLanguage inside a report too, not CurrReport.Language; under any other language reading the text is refused. Pinned (no assumption): the raise and the code for 299, 418, 599, 0, 999, 1000 and -1 (corpus:\"LT AY Http Handler\"/PY_ReasonPhrase_2, corpus:\"LT AY Http Handler\"/PY_ReasonPhrase_3) and for 301, 302 and 304 (corpus:\"LT AY Http Handler\"/PY_ReasonPhrase_1), with the English text for the first seven (under 2057 and 3081 they keep the same text, unmarked); on the newest major alone, under 1033, also 99 and 600, and the text of 301 and 304 (corpus:\"LT DA Http Handler Odd\"/Handler_StatusCodes). Where only the text is not pinned, only a reader of the text is marked. A BigInteger, Decimal or Option value is refused as before.",
    tests: "No Microsoft test. al-runner issue 11355: a mocked status of 399 is accepted here and raises an error on real BC.",
    probe: "Corpus PR 2818, LTHtTTestMessages.Codeunit.al (TestResponse_SetStatus_*) and AyHttpHandler.al (Handler_SetStatus_EveryCodeFromMinus1To1000, Handler_SetRefusedStatus_CallerSeesTheFullText): local BC, then the corpus CI on every supported major.",
    awaiting: Awaiting {
        issues: &[11355],
        cases: &[
            r#"corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_EveryCodeFromMinus1To1000"#,
            r#"corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_CodesOutsideMinus1To1000"#,
            r#"corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_FullTexts"#,
            r#"corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCode_KeepsTheResponse"#,
            r#"corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_CallFormExpressionVariantAndArrayElement"#,
            r#"corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_OtherLanguages"#,
            r#"corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_InsideAReport"#,
            r#"corpus-pr2818:"LT AY Http Handler"/Handler_SetStatus_EveryCodeFromMinus1To1000"#,
            r#"corpus-pr2818:"LT AY Http Handler"/Handler_SetRefusedStatus_CallerSeesTheFullText"#,
        ],
        since: "2026-12-25",
    },
}
