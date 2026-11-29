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
        if Log.K <> 'p3 install language 1033 key No' then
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

    // A row P3's subscriber committed before the stop is set back too: main's answer.
    [Test]
    procedure PartnerDependency_SubscriberStopped_CommittedRowKeepsMainsAnswer()
    var
        Seen: Record "IS R1 P3 Seen";
    begin
        if Seen.Get('COMMITTED') then
            Error('the row the stopped subscriber committed is there');
    end;

    // An isolated storage key P3's subscriber set and committed before the stop is set back too: P3's install code does
    // not see it, main's answer.
    [Test]
    procedure PartnerDependency_SubscriberStopped_IsolatedStorageKeepsMainsAnswer()
    var
        Log: Record "IS R1 P3 Log";
    begin
        Log.FindFirst();
        if StrPos(Log.K, ' key No') = 0 then
            Error('got %1', Log.K);
    end;

    // P4's subscriber can change the Random sequence, which a stop does not set back: P4's install session keeps main's
    // run, without the Company Triggers. Its install code runs; its subscriber does not.
    [Test]
    procedure PartnerDependency_SubscriberWithStateNotSetBack_KeepsMainsRun()
    var
        Seen: Record "IS R1 P4 Seen";
    begin
        Seen.Get('INSTALL');
        if Seen.Get('SUB') then
            Error('the subscriber ran');
    end;
}
