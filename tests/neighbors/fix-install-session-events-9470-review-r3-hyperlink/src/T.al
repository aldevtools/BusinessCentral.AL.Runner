codeunit 53470 "IS R3 Tests"
{
    Subtype = Test;

    // P9's stopped subscriber called Hyperlink, whose implementation writes no session state: main's answer.
    [Test]
    procedure PartnerDependency_HyperlinkBeforeStop_InstallRow()
    var
        Log: Record "IS R3 P9 Log";
    begin
        Log.Get('p9 install');
    end;
}
