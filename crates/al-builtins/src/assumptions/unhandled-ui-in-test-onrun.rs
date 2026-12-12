UnhandledUiInTestOnrun => {
    id: "unhandled-ui-in-test-onrun",
    assumed: "On every major, for a test codeunit that runs on the bc-linux websocket runner (not on the TestRunnerHub, not under BcContainerHelper): a Message, Confirm or StrMenu raised while the codeunit's OnRun runs, inside a Codeunit.Run whose result the caller uses (`Ok := Try.Run()`), and for which no handler can be bound (no test method runs). The Run returns false, GetLastErrorText is \"Unhandled UI: Message <text>\", \"Unhandled UI: Confirm <question>\" or \"Unhandled UI: StrMenu <options>\" (the options only, no instruction; the text of a test method's unhandled dialog, errors/TestUnhandledUiAndDialogDefaults.al:68-107) and GetLastErrorCode is MissingUIHandler, the code after the dialog does not run, and the variable the Confirm would have set keeps its value (the answer reads No). Not covered, main's refusal: a dialog that no Codeunit.Run result captures (the local reading of the probe file is that such a test codeunit gets no result and is missing from the suite), every other dialog kind, and a dialog outside a test codeunit's OnRun.",
    tests: "No Microsoft test. The corpus cells LT DO Msg G1_MessageInDiscovery and LT DO Confirm H1_ConfirmInDiscovery assert only that the OnRun reached its end and logged one row, not the error text, the code or the answer.",
    probe: "Corpus PR 2115 (branch probe-unhandled-ui-test-onrun, codeunits/run-onrun/UnhandledUiOnRun.al, measured on the latest minor of majors 27, 28 and 29): the cells OnRun_Msg_Guarded, OnRun_ConfirmTrue_Guarded, OnRun_ConfirmFalse_Guarded, OnRun_StrMenu_Guarded and OnRun_MsgThenError_Guarded. First read in corpus PR 1783 (DiscoveryOnRun.al, header lines 62-65).",
    awaiting: Awaiting {
        issues: &[],
        cases: &[
            r#"corpus-pr2115:"LT UU OR Msg""#,
            r#"corpus-pr2115:"LT UU OR ConfirmTrue""#,
            r#"corpus-pr2115:"LT UU OR ConfirmFalse""#,
            r#"corpus-pr2115:"LT UU OR StrMenu""#,
            r#"corpus-pr2115:"LT UU OR MsgThenError""#,
        ],
        since: "2026-12-10",
    },
}
