codeunit 53440 "IS R1 Stopped Tests"
{
    Subtype = Test;

    // P3's subscriber is stopped with the session state unknown: P3's install code still runs, in the language from before.
    [Test]
    procedure PartnerDependency_SubscriberStoppedUnknownState_InstallCodeRuns()
    var
        Log: Record "IS R1 P3 Log";
    begin
        Log.FindFirst();
        if Log.K <> 'p3 install language 1033' then
            Error('got %1', Log.K);
    end;

    // What P3's stopped subscriber wrote is rolled back: main's answer (the subscriber never ran there on main).
    [Test]
    procedure PartnerDependency_SubscriberStopped_ItsTableKeepsMainsAnswer()
    var
        Seen: Record "IS R1 P3 Seen";
    begin
        if Seen.Get('SUB') then
            Error('the stopped subscriber''s row is there');
    end;
}
