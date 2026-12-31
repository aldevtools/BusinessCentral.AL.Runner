// Neighbors of the second run of a codeunit for tests refused on a partner login holder (assumption
// partner-login-through-microsoft): which holders the second run serves and which stay refused.
codeunit 60970 "PL Inst"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}

codeunit 60971 "PL App Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Bumped: Codeunit "PL Lazy Bumped";
        Both: Codeunit "PL Lazy Both";
        LateAsk: Codeunit "PL Late Ask";
    begin
        if TableId = Database::"PL Tab" then begin
            Bumped.Bump();
            Both.Bump();
        end;
        // Asked only where the login is raised through the platform's code: in the second run.
        if TableId = Database::"Sys Log" then
            LateAsk.Add('asked');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        ByCompanyOpen: Codeunit "PL By Company Open";
    begin
        ByCompanyOpen.Add('open');
    end;
}

codeunit 60972 "PL Tests"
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
        // Without the Base Application BC asks 2000000073 and 9008 before the login (corpus PR 3102, "LFS T First
        // Session".T01_TablesAskedBeforeTheLogin). One ask of 2000000073, one of 154 (the stand-in's own write), 100 from
        // the login.
        if Counter.Count() <> 102 then
            Error('count %1', Counter.Count());
    end;

    [Test]
    procedure HolderWithOneEntryPerTable()
    var
        PerTable: Codeunit "PL Per Table";
    begin
        // One entry for 154 and one from the login. None for 472: BC does not ask it without the Base Application.
        if PerTable.Count() <> 2 then
            Error('count %1', PerTable.Count());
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
    procedure HolderChangedInAnAskOnlyTheRaisedLoginMakes()
    var
        LateAsk: Codeunit "PL Late Ask";
    begin
        if LateAsk.Get() = '' then
            Error('empty');
    end;

    [Test]
    procedure HolderChangedByAnotherAppsCompanyOpenCompleted()
    var
        ByCompleted: Codeunit "PL By Completed";
    begin
        if ByCompleted.Get() = '' then
            Error('empty');
    end;

    [Test]
    procedure HolderChangedByAnAppUnderTestsCompanyOpen()
    var
        ByCompanyOpen: Codeunit "PL By Company Open";
    begin
        if ByCompanyOpen.Get() = '' then
            Error('empty');
    end;

    [Test]
    procedure HolderChangedByAnUnrelatedAppThatRunsAnId()
    var
        ById: Codeunit "PL By Id";
    begin
        if ById.Get() = '' then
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

    [Test]
    procedure HolderWhoseFilterAnotherAppChanged()
    var
        Holder: Codeunit "PL By Filter";
    begin
        if Holder.Get() = '' then
            Error('empty');
    end;

    [Test]
    procedure HolderWhoseCurrentKeyAnotherAppChanged()
    var
        Holder: Codeunit "PL By Key";
    begin
        if Holder.Get() = '' then
            Error('empty');
    end;

    [Test]
    procedure HolderWhoseSortOrderAnotherAppChanged()
    var
        Holder: Codeunit "PL By Order";
    begin
        if Holder.Get() = '' then
            Error('empty');
    end;

    [Test]
    procedure HolderWhoseMarkAnotherAppChanged()
    var
        Holder: Codeunit "PL By Mark";
    begin
        if Holder.Get() = '' then
            Error('empty');
    end;

    [Test]
    procedure HolderWhoseArrayFilterAnotherAppChanged()
    var
        Holder: Codeunit "PL By Array";
    begin
        if Holder.Get() = '' then
            Error('empty');
    end;

    [Test]
    procedure HolderWhoseMemberFilterAnotherAppChanged()
    var
        Holder: Codeunit "PL By Member";
    begin
        if Holder.Get() = '' then
            Error('empty');
    end;

    [Test]
    procedure HolderAnotherAppOnlyReads()
    var
        Holder: Codeunit "PL Only Read";
    begin
        if Holder.Get() <> 'A' then
            Error('from %1', Holder.Get());
    end;

    [Test]
    procedure HolderAnotherAppFirstSetsAKeyOf()
    var
        Holder: Codeunit "PL First By Key";
    begin
        if Holder.Get() = '' then
            Error('empty');
    end;

    [Test]
    procedure HolderAnotherAppFirstSetsASortOrderOf()
    var
        Holder: Codeunit "PL First By Order";
    begin
        if Holder.Get() = '' then
            Error('empty');
    end;

    [Test]
    procedure HolderAnotherAppFirstSetsATableGlobalOf()
    var
        Holder: Codeunit "PL First By Table Global";
    begin
        if Holder.Get() = '' then
            Error('empty');
    end;

    [Test]
    procedure HolderAnotherAppFirstReads()
    var
        Holder: Codeunit "PL First Read";
    begin
        if Holder.Get() <> 'A' then
            Error('from %1', Holder.Get());
    end;

    [Test]
    procedure HolderWithAGotRowWhileAnotherAppInsertsElsewhere()
    var
        Holder: Codeunit "PL Got";
    begin
        if Holder.Get() <> 'GOT' then
            Error('from %1', Holder.Get());
    end;
}
