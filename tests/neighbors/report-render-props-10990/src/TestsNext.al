codeunit 97696 "NBR Next Tests"
{
    Subtype = Test;

    var
        Util: Codeunit "NBR Util";

    [Test]
    procedure TrigOnlySecond_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.RunLog(Report::"NBR TrigSecond") <> 'Pre,ExtPre,ExtPre,Row,Row,Post,' then
            Error('log %1', Util.RunLog(Report::"NBR TrigSecond"));
    end;

    [Test]
    procedure TrigOnlySecond_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.Rows(Report::"NBR TrigSecond") <> 0 then
            Error('rows %1', Util.Rows(Report::"NBR TrigSecond"));
    end;

    [Test]
    procedure ExtRenderingSection_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.RunLog(Report::"NBR ExtRendering") <> 'Pre,ExtPre,Row,Row,Post,' then
            Error('log %1', Util.RunLog(Report::"NBR ExtRendering"));
    end;

    [Test]
    procedure ExtRenderingSection_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.Rows(Report::"NBR ExtRendering") <> 0 then
            Error('rows %1', Util.Rows(Report::"NBR ExtRendering"));
    end;

    [Test]
    procedure OtherAppExtRdlcTrig_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.RunLog(Report::"NBR Other App Run Base") <> 'ExtPre,' then
            Error('log %1', Util.RunLog(Report::"NBR Other App Run Base"));
    end;

    [Test]
    procedure OtherAppExtRdlcTrig_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.Rows(Report::"NBR Other App Run Base") <> 0 then
            Error('rows %1', Util.Rows(Report::"NBR Other App Run Base"));
    end;
}

codeunit 97697 "NBR Image Tests"
{
    Subtype = Test;

    var
        Util: Codeunit "NBR Util";

    [Test]
    procedure ExtImgImageNoProperty_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.RunLog(Report::"NBR ExtImg Image Off") <> 'Pre,Row,Row,Post,' then
            Error('log %1', Util.RunLog(Report::"NBR ExtImg Image Off"));
    end;

    [Test]
    procedure ExtImgImageProperty_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.RunLog(Report::"NBR ExtImg Image On") <> 'Pre,Row,Row,Post,' then
            Error('log %1', Util.RunLog(Report::"NBR ExtImg Image On"));
    end;
}
