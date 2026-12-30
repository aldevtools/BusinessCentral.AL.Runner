// Neighbors of the second run of a codeunit for tests refused on a partner login holder (assumption
// partner-login-through-microsoft): which holders the second run serves and which stay refused.
codeunit 60950 "PL Inst"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}

codeunit 60951 "PL App Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Bumped: Codeunit "PL Lazy Bumped";
        Both: Codeunit "PL Lazy Both";
    begin
        if TableId = Database::"PL Tab" then begin
            Bumped.Bump();
            Both.Bump();
        end;
    end;
}

codeunit 60952 "PL Tests"
{
    Subtype = Test;

    [Test]
    procedure HolderAnAskFills()
    var
        Lazy: Codeunit "PL Lazy";
    begin
        if Lazy.Get() <> 'ask' then
            Error('from %1', Lazy.Get());
    end;

    [Test]
    procedure HolderAlsoChangedByAnotherAppsSetupSubscriber()
    var
        Bumped: Codeunit "PL Lazy Bumped";
    begin
        if Bumped.Get() <> '1,ASKED' then
            Error('from %1', Bumped.Get());
    end;

    [Test]
    procedure HolderAnAskFillsAlsoChangedByAnotherAppsSetupSubscriber()
    var
        Both: Codeunit "PL Lazy Both";
    begin
        if Both.Get() <> 'ask' then
            Error('from %1', Both.Get());
    end;

    [Test]
    procedure HolderThatCountsTheAsks()
    var
        Counter: Codeunit "PL Counter";
    begin
        if Counter.Count() < 0 then
            Error('count');
    end;

    [Test]
    procedure HolderWithOneEntryPerTable()
    var
        PerTable: Codeunit "PL Per Table";
    begin
        if PerTable.Count() < 0 then
            Error('count');
    end;

    [Test]
    procedure HolderAlsoChangedByAnotherAppsLoginSubscriber()
    var
        Two: Codeunit "PL Two Logins";
    begin
        if Two.Get() = '' then
            Error('empty');
    end;

    [Test]
    procedure ReadsNoHolder()
    begin
    end;

    [Test]
    procedure HolderAlsoChangedByAnotherAppsModifyEvent()
    var
        ByModify: Codeunit "PL By Modify";
    begin
        if ByModify.Get() = '' then
            Error('empty');
    end;

    [Test]
    procedure HolderAlsoChangedByAnotherAppsIntegrationEvent()
    var
        ByEvent: Codeunit "PL By Event";
    begin
        if ByEvent.Get() = '' then
            Error('empty');
    end;

    [Test]
    procedure ServedHolderThenOneAnotherAppChanged()
    var
        Lazy: Codeunit "PL Lazy";
        Two: Codeunit "PL Two Logins";
    begin
        if Lazy.Get() + Two.Get() = '' then
            Error('empty');
    end;

    [Test]
    procedure ServedHolderThenOneThatStaysRefused()
    var
        Lazy: Codeunit "PL Lazy";
        Both: Codeunit "PL Lazy Both";
    begin
        if Lazy.Get() + Both.Get() = '' then
            Error('empty');
    end;

    [Test]
    procedure ServedHolderThenThePartnerTable()
    var
        Lazy: Codeunit "PL Lazy";
        T: Record "PL Tab";
    begin
        if (Lazy.Get() = '') or T.IsEmpty() then
            Error('empty');
    end;
}
