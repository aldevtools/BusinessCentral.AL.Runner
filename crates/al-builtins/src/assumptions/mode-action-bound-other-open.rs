ModeActionBoundOtherOpen => {
    id: "mode-action-bound-other-open",
    assumed: "A built-in View or Edit action of the list of corpus:\"RLS Reopen After Switch\", taken from the TestPage variable on an earlier open (al-vm pages/builtin_mode_action.rs `bound_mode_action`), in the shapes its pinned tests leave out: Enabled of an Edit whose earlier page closed in view mode answers Yes on a page in view mode; Invoke of a View whose earlier page closed in edit mode raises 'Server page is not open.' on a page in view mode; with the page on another row than its first Enabled of either answers the same; and Enabled of either answers the same with the page on no stored row, the new line after the last row or a list without rows, opened with OpenEdit or OpenView, and with a page opened with OpenNew that left its new line. Enabled of either answers the same, too, with a value typed on the reopened page and not saved, with the reopened page's mode switched by the other action, and after an earlier page that closed on another row than its first. Invoke of either raises that error in those states (another row, a typed value, a switched mode, an earlier page that closed on another row) only after an earlier page that closed in edit mode, on a page opened with OpenEdit or OpenView that stands on a stored row; every other Invoke refuses.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2890, tests/al-language/testpage/lifecycle/ReopenAfterListModeSwitch.al: View_ReadModes_Close_OpenView_Modes, ViewEdit_Close_OpenView_InvokeView, ViewEdit_Close_OpenEdit_SecondRow_InvokeBoth. Not in it: Enabled on no stored row and off the new line of OpenNew, and both calls with a typed value, after a switch by the other action, and after an earlier page that closed on another row.",
    awaiting: Awaiting {
        issues: &[8501],
        cases: &[r#"corpus-pr2890:"RLS Reopen After Switch"/View_ReadModes_Close_OpenView_Modes"#, r#"corpus-pr2890:"RLS Reopen After Switch"/ViewEdit_Close_OpenView_InvokeView"#, r#"corpus-pr2890:"RLS Reopen After Switch"/ViewEdit_Close_OpenEdit_SecondRow_InvokeBoth"#, r#"no-open-probe:ReopenAfterListModeSwitch"#],
        since: "2026-12-26",
    },
}
