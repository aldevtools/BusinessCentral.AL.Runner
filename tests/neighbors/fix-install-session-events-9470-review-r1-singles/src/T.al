codeunit 53400 "IS R1 Singles Tests"
{
    Subtype = Test;

    local procedure Log(Prefix: Text): Text
    var
        L: Record "IS R1 Log";
        Seq: Text;
    begin
        L.SetCurrentKey(Id);
        if L.FindSet() then
            repeat
                if L.Kind.StartsWith(Prefix) then
                    Seq += L.Kind + ';';
            until L.Next() = 0;
        exit(Seq);
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('got %1', Actual);
    end;

    // P2's install session starts with P1's counter at its initial state: P2's own subscriber counts 1.
    [Test]
    procedure PartnerDependency_OwnSubscriber_FreshSingleInstance()
    begin
        Check(Log('p2 subscriber'), 'p2 subscriber 1;');
    end;

    // P2's install code shares the session with its subscriber: it counts 2, not on from P1's install session.
    [Test]
    procedure PartnerDependency_InstallCode_FreshSingleInstance()
    begin
        Check(Log('p2 install'), 'p2 install 2;');
    end;

    // P3's subscriber is stopped with the session state unknown: P3's install code still runs, in the language from before.
    [Test]
    procedure PartnerDependency_SubscriberStoppedUnknownState_InstallCodeRuns()
    begin
        Check(Log('p3'), 'p3 install language 1033;');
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
