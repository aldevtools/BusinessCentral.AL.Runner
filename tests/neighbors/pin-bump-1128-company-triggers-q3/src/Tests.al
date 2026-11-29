codeunit 50081 "NB CT Tests"
{
    Subtype = Test;

    [Test]
    procedure OtherApp_SubscriberWrite_ReadByTest()
    var
        R: Record "NB CT Dep Open";
    begin
        if not R.Get('OPEN') then
            Error('no row');
    end;

    [Test]
    procedure OtherApp_SubscriberWrite_ReadByInstallRoutine()
    var
        L: Record "NB CT Install Log";
    begin
        L.Get('INST');
        if not L.Seen then
            Error('not seen');
    end;

    [Test]
    procedure TwoApps_OneEvent_SharedTable_ReaderWrite()
    var
        L: Record "NB CT Open Log";
    begin
        if not L.Get('OPEN') then
            Error('no row');
    end;

    [Test]
    procedure TwoApps_OneEvent_SharedTable_Read()
    var
        S: Record "NB CT Dep Shared";
    begin
        if not S.Get('DEP') then
            Error('no row');
    end;

    [Test]
    procedure OneApp_TwoSubscribers_SharedTable()
    var
        L: Record "NB CT Same App Log";
    begin
        L.Get('B');
        if not L.Seen then
            Error('not seen');
    end;

    [Test]
    procedure TwoApps_TwoEvents_OpenReadsCompleted()
    var
        L: Record "NB CT Open Completed Log";
    begin
        if not L.Get('OPEN') then
            Error('no row');
    end;

    [Test]
    procedure TouchesNoneOfIt()
    var
        O: Record "NB CT Other";
    begin
        O.K := 'X';
        O.Insert();
    end;
}
