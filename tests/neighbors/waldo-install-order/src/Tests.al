codeunit 72090 "WIO Tests"
{
    Subtype = Test;

    // Eight apps note their installs in "WIO Log" (ADR-082): a dependency chain Base <- C1 <- C2 and five partner apps
    // P1 to P5 that depend on Base only (no dependency path between them), each with a subscriber to the one event
    // "WIO Hub".OnStep that every install raises. This app lists its dependencies as P5, P4, P3, P2, P1, C2, Base.
    // Main refuses the run (the order proof stops at three interacting apps); head installs each app once.

    local procedure SeqOf(App: Text): Integer
    var
        Log: Record "WIO Log";
    begin
        Log.SetRange(Kind, 'INSTALL');
        Log.SetRange(Who, App);
        if Log.FindFirst() then
            exit(Log."Entry No.");
        Error('%1 did not install', App);
    end;

    local procedure Installs(App: Text): Integer
    var
        Log: Record "WIO Log";
    begin
        Log.SetRange(Kind, 'INSTALL');
        Log.SetRange(Who, App);
        exit(Log.Count());
    end;

    local procedure SubRan(App: Text; During: Text): Boolean
    var
        Log: Record "WIO Log";
    begin
        Log.SetRange(Kind, 'SUB');
        Log.SetRange(Who, App);
        Log.SetRange(During, During);
        exit(not Log.IsEmpty());
    end;

    local procedure Partners(): List of [Text]
    var
        L: List of [Text];
    begin
        L.AddRange('P1', 'P2', 'P3', 'P4', 'P5');
        exit(L);
    end;

    [Test]
    procedure ChainInstallsInDependencyOrder()
    begin
        if not ((SeqOf('BASE') < SeqOf('C1')) and (SeqOf('C1') < SeqOf('C2'))) then
            Error('BASE %1, C1 %2, C2 %3', SeqOf('BASE'), SeqOf('C1'), SeqOf('C2'));
    end;

    [Test]
    procedure ChainSubscriberOfAnEarlierAppRunsInALaterInstall()
    begin
        if not SubRan('C1', 'C2') then
            Error('the subscriber of C1 did not run in the install of C2');
        if SubRan('C2', 'C1') then
            Error('the subscriber of C2 ran in the install of C1');
    end;

    [Test]
    procedure IndependentAppsInstallOnceEach()
    var
        P: Text;
    begin
        foreach P in Partners() do
            if Installs(P) <> 1 then
                Error('%1 installed %2 times', P, Installs(P));
    end;

    [Test]
    procedure IndependentSubscriberRunsExactlyWhenItsAppInstalledFirst()
    var
        P: Text;
        Q: Text;
    begin
        foreach P in Partners() do
            foreach Q in Partners() do
                if SubRan(P, Q) <> (SeqOf(P) <= SeqOf(Q)) then
                    Error('subscriber of %1 in the install of %2: %3', P, Q, SubRan(P, Q));
    end;

    // The partner apps install in the run's list order: dependency apps by app name (compile_cache.rs dependency_order:
    // P1 to P5), not in this app's app.json order, which lists P5 first (ADR-082 decisions 1 and 2). The stability variant
    // order.installs=reverse flips it.
    [Test]
    procedure IndependentAppsInstallInTheListOrder()
    begin
        if not ((SeqOf('P1') < SeqOf('P2')) and (SeqOf('P2') < SeqOf('P3')) and (SeqOf('P3') < SeqOf('P4'))
            and (SeqOf('P4') < SeqOf('P5')))
        then
            Error('P1 %1, P2 %2, P3 %3, P4 %4, P5 %5', SeqOf('P1'), SeqOf('P2'), SeqOf('P3'), SeqOf('P4'), SeqOf('P5'));
    end;

    [Test]
    procedure SevenSubscribersRunOnTheOneEventInTheTestSession()
    var
        Hub: Codeunit "WIO Hub";
        Log: Record "WIO Log";
    begin
        Hub.Step('TEST');
        Log.SetRange(Kind, 'SUB');
        Log.SetRange(During, 'TEST');
        if Log.Count() <> 7 then
            Error('%1 subscribers ran', Log.Count());
    end;

    [Test]
    procedure EveryAppInstalledBeforeTheFirstTest()
    var
        Log: Record "WIO Log";
    begin
        Log.SetRange(Kind, 'INSTALL');
        Log.SetFilter(Who, '<>TEST');
        if Log.Count() <> 8 then
            Error('%1 installs', Log.Count());
    end;
}
