codeunit 50510 "NB By Id Tests"
{
    Subtype = Test;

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

    // The Skip flags of the attribute are true: the condition does not read them; BC calls the subscriber as for false.
    [Test]
    procedure AutMs_SkipFlagsTrue_Insert()
    var
        T: Record "NB Ms Row" temporary;
        L: Codeunit "NB Pub Log";
    begin
        L.Clear();
        T.Code := 'NB1';
        T.Insert(true);
        if not L.Has('AutSkip') then
            Error('the subscriber with the Skip flags was not called');
    end;

    // Refused as on main: another event of the Microsoft table (OnBeforeModifyEvent).
    [Test]
    procedure AutMs_OtherEvent_BeforeModify()
    var
        T: Record "NB Ms Other Row" temporary;
    begin
        T.Code := 'NB1';
        T.Insert(false);
        T.Modify(true);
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
