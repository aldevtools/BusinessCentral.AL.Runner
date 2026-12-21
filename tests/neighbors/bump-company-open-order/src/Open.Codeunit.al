// The Company Triggers subscribers of one app under test and of its dependency app, in the order the test session opens the
// company. The change of the order is for apps under test that depend on one another; one app under test with a dependency
// app (here) keeps the order by codeunit id. The corpus cells are corpus-pr2092:"LT SBC Codeunit Tests"/
// SystemInitialization_Login_Sequence and SystemInitialization_Login_SameAfterTests.
codeunit 50420 "NB COO Open Second"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure Open()
    var
        Log: Codeunit "NB COO Log";
    begin
        Log.Add('open-420');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Completed()
    var
        Log: Codeunit "NB COO Log";
    begin
        Log.Add('completed-420');
    end;
}

codeunit 50410 "NB COO Open First"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure Open()
    var
        Log: Codeunit "NB COO Log";
    begin
        Log.Add('open-410');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Completed()
    var
        Log: Codeunit "NB COO Log";
    begin
        Log.Add('completed-410');
    end;
}

codeunit 50430 "NB COO Open Tests"
{
    Subtype = Test;

    // Two subscribers of the one app under test: ascending codeunit id, whatever their declaration order.
    [Test]
    procedure OneApp_TwoSubscribers_AscendingCodeunitId()
    var
        Log: Codeunit "NB COO Log";
        Seen: Text;
    begin
        Seen := Log.Take();
        if not Seen.Contains('open-410;open-420;') then
            Error('log: %1', Seen);
    end;

    // The completed event of the same two subscribers.
    [Test]
    procedure OneApp_TwoSubscribers_CompletedAscendingCodeunitId()
    var
        Log: Codeunit "NB COO Log";
        Seen: Text;
    begin
        Seen := Log.Take();
        if not Seen.Contains('completed-410;completed-420;') then
            Error('log: %1', Seen);
    end;

    // The dependency app's subscribers: the dependency app is not an app under test, its place is main's.
    [Test]
    procedure DependencyApp_OpenSubscriber_KeepsItsPlace()
    var
        Log: Codeunit "NB COO Log";
        Seen: Text;
    begin
        Seen := Log.Take();
        if Seen.Contains('dep-open') then
            Error('log: %1', Seen);
    end;
}
