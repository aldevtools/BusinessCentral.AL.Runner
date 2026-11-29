codeunit 53470 "IS R3 Tests"
{
    Subtype = Test;

    // P5's install code draws from the Random sequence its stopped subscriber moved: refused (the reader).
    [Test]
    procedure PartnerDependency_RandomReadAfterStop_InstallRow()
    var
        Log: Record "IS R3 P5 Log";
    begin
        Log.FindFirst();
        if CopyStr(Log.K, 1, 3) <> 'p5 ' then
            Error('got %1', Log.K);
    end;

    // P6's install code does not read Random after the same stop: main's answer.
    [Test]
    procedure PartnerDependency_NoRandomReadAfterStop_InstallRow()
    var
        Log: Record "IS R3 P6 Log";
    begin
        Log.Get('p6 install');
    end;

    // P7's install code reseeds before it draws after the same stop: main's answer.
    [Test]
    procedure PartnerDependency_ReseedAfterStop_InstallRow()
    var
        Log: Record "IS R3 P7 Log";
    begin
        Log.FindFirst();
        if CopyStr(Log.K, 1, 3) <> 'p7 ' then
            Error('got %1', Log.K);
    end;

    // P8's stopped subscriber left a manual binding alive: the stop is refused as a whole.
    [Test]
    procedure PartnerDependency_BindingLeftByStop_InstallRow()
    var
        Log: Record "IS R3 P8 Log";
    begin
        Log.Get('p8 install');
        if Log.Get('p8 caught') then
            Error('the binding of the stopped subscriber caught the event');
    end;

    // P9's stopped subscriber called Hyperlink, which touches everything by the runner's rules: the stop is refused as a whole.
    [Test]
    procedure PartnerDependency_HyperlinkBeforeStop_InstallRow()
    var
        Log: Record "IS R3 P9 Log";
    begin
        Log.Get('p9 install');
    end;
}
