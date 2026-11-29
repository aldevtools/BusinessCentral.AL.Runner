codeunit 53470 "IS R3 Tests"
{
    Subtype = Test;

    // P9's stopped subscriber called Hyperlink, whose implementation writes no session state: main's answer. This test
    // cannot tell a stop at Hyperlink from the stop at GlobalLanguage(-5) after it: both give main's run. The baseline
    // note names the site of the stop (GlobalLanguage), and the Rust test
    // a_stop_after_a_builtin_that_writes_no_session_state_keeps_mains_install_run (al-testrun) runs the same shape.
    [Test]
    procedure PartnerDependency_HyperlinkBeforeStop_InstallRow()
    var
        Log: Record "IS R3 P9 Log";
    begin
        Log.Get('p9 install');
    end;
}
