HttpMockedStatusRefused => {
    id: "http-mocked-status-refused",
    assumed: "Setting TestHttpResponseMessage.HttpStatusCode at run time accepts only the codes 100 to 103, 200 to 208, 226, 400 to 417, 421 to 424, 426, 428, 429, 431, 451, 500 to 508, 510 and 511. Any other Integer raises InvalidValue and leaves the response as it was: a code from 300 to 399 with the redirect text, every other code with the text for a code that is not valid. Measured for every Integer from -1000 to 5000 and for ten single values outside, the lowest and the highest Integer among them. Of the 248 ids of table Windows Language 204 show the English texts and 44 a translation. Served are English under those 204, German (1031, 3079), Danish (1030) and French (1036, 2060, 4108); under the other translated ids reading the text is refused. The language is the one GlobalLanguage(n) set in the running call or in one it runs under, inside a report too (not CurrReport.Language); after the call that set it has returned or failed, and in the next test, the texts are in the old language again, although GlobalLanguage() keeps the new value. The worker of a page background task starts in the language GlobalLanguage() answers in the test. In a session of StartSession the text of a code main accepted is refused. Pinned (no assumption): the raise and the code for 299, 418, 599, 0, 999, 1000 and -1 (corpus:\"LT AY Http Handler\"/PY_ReasonPhrase_2, corpus:\"LT AY Http Handler\"/PY_ReasonPhrase_3) and for 301, 302 and 304 (corpus:\"LT AY Http Handler\"/PY_ReasonPhrase_1), with the English text for the first seven (under every other id with the English texts they keep the same text, unmarked); on the newest major alone, under 1033, also 99 and 600, and the text of 301 and 304 (corpus:\"LT DA Http Handler Odd\"/Handler_StatusCodes). Where only the text is not pinned, only a reader of the text is marked, a page that copies the text among them. A BigInteger, Decimal or Option value is refused as before.",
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
            r#"corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_InsideABackgroundTask"#,
            r#"corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_InsideAReport"#,
            r#"corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_LanguageSetInACalledProcedure"#,
            r#"corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_LanguageSetByTheTestBefore"#,
            r#"corpus-pr2818:"LT AY Http Handler"/Handler_SetStatus_EveryCodeFromMinus1To1000"#,
            r#"corpus-pr2818:"LT AY Http Handler"/Handler_SetRefusedStatus_CallerSeesTheFullText"#,
        ],
        since: "2026-12-25",
    },
}
