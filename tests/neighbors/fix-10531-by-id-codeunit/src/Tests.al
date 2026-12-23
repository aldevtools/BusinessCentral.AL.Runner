codeunit 50660 "NB Cu Tests"
{
    Subtype = Test;

    // The name form on the same codeunit, on the events that stay refused by id: first in the file, as main answers it (a test after a
    // refused one runs flagged on main).
    [Test]
    procedure Name_OnlyNameSubscribers_Unchanged()
    var
        P: Codeunit "NB Cu Pub";
    begin
        if P.Raise('name') <> 'OtherDepByName;AutName;' then
            Error('name form: %1', P.Raise('name'));
    end;

    [Test]
    procedure Name_MicrosoftStandIn_Unchanged()
    var
        P: Codeunit "NB Cu Ms Pub";
    begin
        if P.Raise() <> 'AutMsName;' then
            Error('name form: %1', P.Raise());
    end;

    // Served (corpus PR 2092 SbiCodeunitTests.al:46): the dependency app's own subscribers by id and by name, then the app under test's.
    [Test]
    procedure PartnerCodeunit_Integration_OwnAndAut_Served()
    var
        P: Codeunit "NB Cu Pub";
        Got: Text;
    begin
        Got := P.Raise('integration');
        if Got <> 'PubById;PubByName;AutById;AutSkipTrue;' then
            Error('order: %1', Got);
    end;

    // Served (:72): IncludeSender, Skip flags true, true of the dependency's own subscriber.
    [Test]
    procedure PartnerCodeunit_IncludeSender_Served()
    var
        P: Codeunit "NB Cu Pub";
        Got: Text;
    begin
        Got := P.Raise('sender');
        if not Got.StartsWith('PubSkipTrue;') then
            Error('sender: %1', Got);
    end;

    // Served (:85): a manual subscriber by id runs only while bound.
    [Test]
    procedure PartnerCodeunit_Manual_BoundOnly_Served()
    var
        P: Codeunit "NB Cu Pub";
        M: Codeunit "NB Cu Aut Manual";
        Before: Text;
        Bound: Text;
    begin
        Before := P.Raise('integration');
        BindSubscription(M);
        Bound := P.Raise('integration');
        UnbindSubscription(M);
        if Before.Contains('AutManual;') or not Bound.Contains('AutManual;') then
            Error('manual: %1 / %2', Before, Bound);
    end;

    // Served (:59): a BusinessEvent (IncludeSender false) with an equal-flags subscriber of the app under test.
    [Test]
    procedure PartnerCodeunit_BusinessEvent_Served()
    var
        P: Codeunit "NB Cu Pub";
        Got: Text;
    begin
        Got := P.Raise('business served');
        if Got <> 'AutBusinessServed;' then
            Error('business: %1', Got);
    end;

    // Main's answer for the shapes the probe did not measure: they refuse before and after (a refused test, last in the file).
    // One event per fact: only the second dependency's subscriber to the first one's codeunit is unmeasured here.
    [Test]
    procedure PartnerCodeunit_OtherDependencySubscriber_Refused()
    var
        P: Codeunit "NB Cu Pub";
    begin
        P.Raise('business');
    end;

    // Only the mixed Skip flags (true, false) of the app under test's subscriber are unmeasured here.
    [Test]
    procedure PartnerCodeunit_MixedSkipFlags_Refused()
    var
        P: Codeunit "NB Cu Pub";
    begin
        P.Raise('mixed');
    end;

    [Test]
    procedure PartnerCodeunit_BusinessEventWithSender_Refused()
    var
        P: Codeunit "NB Cu Pub";
    begin
        P.Raise('business sender');
    end;

    [Test]
    procedure PartnerCodeunit_GlobalVarAccess_Refused()
    var
        P: Codeunit "NB Cu Pub";
    begin
        P.Raise('global');
    end;

    [Test]
    procedure PartnerCodeunit_Isolated_Refused()
    var
        P: Codeunit "NB Cu Pub";
    begin
        P.Raise('isolated');
    end;

    [Test]
    procedure MicrosoftCodeunit_OwnEvent_Refused()
    var
        P: Codeunit "NB Cu Ms Pub";
    begin
        P.Raise();
    end;
}
