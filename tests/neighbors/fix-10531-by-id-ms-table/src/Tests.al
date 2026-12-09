codeunit 50510 "NB By Id Tests"
{
    Subtype = Test;

    // The name form in both apps on OnAfterModifyEvent: main's answer, unchanged. First in the file: a test that runs after a refused
    // test is flagged on main (`ran-after-refused-step`).
    [Test]
    procedure AutAndDep_AfterModify_ByName_Unchanged()
    var
        T: Record "NB Ms Name Row" temporary;
        L: Codeunit "NB Pub Log";
    begin
        T.Code := 'NB1';
        T.Insert(false);
        L.Clear();
        T.Modify(true);
        if L.Text() <> 'DepNameModify;AutNameModify;' then
            Error('order: %1', L.Text());
    end;

    // Served: a bare-id subscriber to a table of Microsoft's (50550), in the app under test and in a dependency app.
    [Test]
    procedure AutMs_FiveEvents_Served()
    var
        T: Record "NB Ms Row" temporary;
        L: Codeunit "NB Pub Log";
    begin
        L.Clear();
        T.Code := 'NB1';
        T.Insert(true);
        T.Validate(Description, 'd');
        T.Modify(true);
        T.Delete(true);
        if not (L.Has('AutBeforeInsert') and L.Has('AutAfterInsert') and L.Has('AutValidate') and L.Has('AutModify') and L.Has('AutDelete')) then
            Error('the app under test did not receive all five events');
        if not L.Has('DepMs') then
            Error('the dependency app did not receive OnAfterInsertEvent');
    end;

    [Test]
    procedure DepMs_Insert_Served()
    var
        T: Record "NB Ms Row" temporary;
        L: Codeunit "NB Pub Log";
    begin
        L.Clear();
        T.Code := 'NB1';
        T.Insert(false);
        if not L.Has('DepMs') then
            Error('the dependency app did not receive OnAfterInsertEvent');
    end;

    [Test]
    procedure DepOwnTable_Insert_Served()
    var
        R: Record "NB Dep Row" temporary;
        L: Codeunit "NB Pub Log";
    begin
        L.Clear();
        R.Id := 1;
        R.Insert(true);
        if not L.Has('DepOwn') then
            Error('the dependency app did not receive OnAfterInsertEvent of its own table');
    end;

    // Stored records (SbiMsTableTests.al:593, :612): the same events as for a temporary record.
    [Test]
    procedure AutMs_Stored_FiveEvents()
    var
        T: Record "NB Ms Row";
        L: Codeunit "NB Pub Log";
    begin
        T.DeleteAll(false);
        L.Clear();
        T.Code := 'NB1';
        T.Insert(false);
        T.Validate(Description, 'd');
        T.Modify(false);
        T.Delete(false);
        if not (L.Has('AutBeforeInsert') and L.Has('AutAfterInsert') and L.Has('AutValidate') and L.Has('AutModify') and L.Has('AutDelete')) then
            Error('the app under test did not receive all five events');
        if not L.Has('DepMs') then
            Error('the dependency app did not receive OnAfterInsertEvent');
    end;

    [Test]
    procedure DepMs_Stored_Insert()
    var
        T: Record "NB Ms Row";
        L: Codeunit "NB Pub Log";
    begin
        T.DeleteAll(false);
        L.Clear();
        T.Code := 'NB1';
        T.Insert(true);
        T.Delete(false);
        if not L.Has('DepMs') then
            Error('the dependency app did not receive OnAfterInsertEvent');
    end;

    [Test]
    procedure DepOwnTable_Stored_Insert()
    var
        R: Record "NB Dep Row";
        L: Codeunit "NB Pub Log";
    begin
        R.DeleteAll(false);
        L.Clear();
        R.Id := 1;
        R.Insert(false);
        R.Delete(false);
        if not L.Has('DepOwn') then
            Error('the dependency app did not receive OnAfterInsertEvent of its own table');
    end;

    // One event, both apps (SbiMsTableTests.al:739, :758): the dependency app's subscribers first, then the app under test's,
    // Before then After; the app under test's codeunits 50500 and 50501 are below the dependency's (50531), 50560 above.
    [Test]
    procedure AutAndDep_SameEvent_Order()
    var
        T: Record "NB Ms Row" temporary;
        L: Codeunit "NB Pub Log";
    begin
        L.Clear();
        T.Code := 'NB1';
        T.Insert(true);
        if L.Text() <> 'DepBeforeInsert;AutBeforeInsert;DepMs;AutAfterInsert;AutHigh;' then
            Error('order: %1', L.Text());
    end;

    [Test]
    procedure AutAndDep_SameEvent_Order_Stored()
    var
        T: Record "NB Ms Row";
        L: Codeunit "NB Pub Log";
    begin
        T.DeleteAll(false);
        L.Clear();
        T.Code := 'NB1';
        T.Insert(true);
        if L.Text() <> 'DepBeforeInsert;AutBeforeInsert;DepMs;AutAfterInsert;AutHigh;' then
            Error('order: %1', L.Text());
        T.Delete(false);
    end;

    // OnBeforeModifyEvent with the Skip flags true, true in both apps (SbiMsTableTests.al:797, :809).
    [Test]
    procedure AutAndDep_BeforeModify_SkipFlagsTrue_Order()
    var
        T: Record "NB Ms Modify Row" temporary;
        L: Codeunit "NB Pub Log";
    begin
        T.Code := 'NB1';
        T.Insert(false);
        L.Clear();
        T.Modify(true);
        if L.Text() <> 'DepBeforeModify;AutBeforeModify;' then
            Error('order: %1', L.Text());
    end;

    // OnAfterModifyEvent in both apps by id (SbiMsTableTests.al:970, :1007): the dependency app first.
    [Test]
    procedure AutAndDep_AfterModify_Order_ById()
    var
        T: Record "NB Ms Order Row" temporary;
        L: Codeunit "NB Pub Log";
    begin
        T.Code := 'NB1';
        T.Insert(false);
        L.Clear();
        T.Modify(true);
        if L.Text() <> 'DepOrderModify;AutOrderModify;' then
            Error('order: %1', L.Text());
    end;

    // Served: Skip flags true, true on OnAfterInsertEvent (SbiMsTableTests.al:849, :866).
    [Test]
    procedure AutMs_SkipFlagsTrue_Insert()
    var
        T: Record "NB Ms Skip Row" temporary;
        L: Codeunit "NB Pub Log";
    begin
        L.Clear();
        T.Code := 'NB1';
        T.Insert(true);
        if L.Text() <> 'AutSkip;' then
            Error('log: %1', L.Text());
    end;

    // Served: OnBeforeDeleteEvent with Skip flags true, true, both apps (SbiMsTableTests.al:849, :866).
    [Test]
    procedure AutAndDep_BeforeDelete_SkipFlagsTrue_Order()
    var
        T: Record "NB Ms Del Row" temporary;
        L: Codeunit "NB Pub Log";
    begin
        T.Code := 'NB1';
        T.Insert(false);
        L.Clear();
        T.Delete(true);
        if L.Text() <> 'DepBeforeDelete;AutBeforeDelete;' then
            Error('order: %1', L.Text());
    end;

    // Served: mixed Skip flags on OnBeforeModifyEvent, both apps (SbiMsTableTests.al:902, :914).
    [Test]
    procedure AutAndDep_BeforeModify_SkipFlagsMixed_Order()
    var
        T: Record "NB Ms MixMod Row" temporary;
        L: Codeunit "NB Pub Log";
    begin
        T.Code := 'NB1';
        T.Insert(false);
        L.Clear();
        T.Modify(true);
        if L.Text() <> 'DepMixModify;AutMixModify;' then
            Error('order: %1', L.Text());
    end;

    // Refused: the Skip flags differ (true, false) on OnAfterInsertEvent; mixed flags are measured on OnBeforeModifyEvent only.
    [Test]
    procedure AutMs_SkipFlagsMixed_Insert()
    var
        T: Record "NB Ms Mixed Row" temporary;
    begin
        T.Code := 'NB1';
        T.Insert(true);
    end;

    // Refused as on main: OnBeforeDeleteEvent with the Skip flags false, false; its only cells have true, true (SbiMsTableTests.al:849, :866).
    [Test]
    procedure AutMs_OtherEvent_BeforeDelete()
    var
        T: Record "NB Ms Other Row" temporary;
    begin
        T.Code := 'NB1';
        T.Insert(false);
        T.Delete(true);
    end;

    // Refused as on main: a manual subscriber while bound.
    [Test]
    procedure AutMs_ManualBound_Delete()
    var
        T: Record "NB Ms Row" temporary;
        M: Codeunit "NB Aut Ms Manual";
    begin
        T.Code := 'NB1';
        T.Insert(false);
        BindSubscription(M);
        T.Delete(true);
        UnbindSubscription(M);
    end;

    // A manual subscriber that is not bound: the same answer as on main.
    [Test]
    procedure AutMs_ManualUnbound_Delete()
    var
        T: Record "NB Ms Row" temporary;
        L: Codeunit "NB Pub Log";
    begin
        L.Clear();
        T.Code := 'NB1';
        T.Insert(false);
        T.Delete(true);
        if L.Has('AutManual') then
            Error('an unbound manual subscriber was called');
    end;

    // Refused as on main: the app under test's subscriber to a table of a partner dependency app.
    [Test]
    procedure AutPartnerTable_Modify()
    var
        R: Record "NB Pub Row" temporary;
    begin
        R.Id := 1;
        R.Insert(false);
        R.Modify(true);
    end;

    // Refused as on main: a dependency app's subscriber to a table of another partner dependency app.
    [Test]
    procedure DepPartnerTable_Delete()
    var
        R: Record "NB Pub Row" temporary;
    begin
        R.Id := 1;
        R.Insert(false);
        R.Delete(true);
    end;

    // Refused as on main: a dependency app's subscriber to a codeunit event of another partner dependency app.
    [Test]
    procedure DepPartnerCodeunit_Event()
    var
        P: Codeunit "NB Pub Events";
    begin
        P.Raise();
    end;
}
