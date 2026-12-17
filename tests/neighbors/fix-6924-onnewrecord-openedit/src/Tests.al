// A read-only list after OpenNew stands on the view's first row (corpus PR 2359, ListRO_OpenNew_ThenFirst, _ThenNext, _ThenField,
// _ThenGoToRecord, _ThenOpenNewAgain), then the shapes that keep main's answer. A test that main refuses and the head serves is in a
// codeunit of its own, last, so that it does not taint the tests after it on main (ran-after-refused-step).
codeunit 79920 "NB Open Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";

    [Test]
    procedure ListRO_OpenNew_Raise_Served()
    var
        P: TestPage "NB List RO";
    begin
        Log.Seed('error');
        P.OpenNew();
        P.Close();
        if Log.NewRecords() <> 0 then
            Error('runs %1', Log.NewRecords());
    end;

    [Test]
    procedure ListRO_OpenNew_ThenFirst()
    var
        P: TestPage "NB List RO";
    begin
        Log.Seed('');
        P.OpenNew();
        if not P.First() then
            Error('First answered No');
        if P.Id.Value() <> '1' then
            Error('Id %1', P.Id.Value());
        P.Close();
        if Log.NewRecords() <> 0 then
            Error('runs %1', Log.NewRecords());
    end;

    [Test]
    procedure ListRO_OpenNew_ThenNext()
    var
        P: TestPage "NB List RO";
    begin
        Log.Seed('');
        P.OpenNew();
        if not P.Next() then
            Error('Next answered No');
        if P.Id.Value() <> '2' then
            Error('Id %1', P.Id.Value());
        P.Close();
    end;

    [Test]
    procedure ListRO_OpenNew_ThenField()
    var
        P: TestPage "NB List RO";
    begin
        Log.Seed('');
        P.OpenNew();
        if P.Id.Value() <> '1' then
            Error('Id %1', P.Id.Value());
        P.Close();
    end;

    [Test]
    procedure ListRO_OpenNew_ThenGoToRecord()
    var
        P: TestPage "NB List RO";
        Row: Record "NB Row";
    begin
        Log.Seed('');
        P.OpenNew();
        Row.Get(2);
        if not P.GoToRecord(Row) then
            Error('GoToRecord answered No');
        if P.Id.Value() <> '2' then
            Error('Id %1', P.Id.Value());
        P.Close();
    end;

    [Test]
    procedure ListRO_OpenNew_ThenOpenNewAgain()
    var
        P: TestPage "NB List RO";
    begin
        Log.Seed('');
        P.OpenNew();
        asserterror P.OpenNew();
        if GetLastErrorText() <> 'The TestPage is already open.' then
            Error('error %1', GetLastErrorText());
        P.Close();
    end;

    [Test]
    procedure Document_OpenEdit_Raise()
    var
        P: TestPage "NB Document";
    begin
        Log.Seed('error');
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure List_OtherErrorCode_Raise()
    var
        P: TestPage "NB List";
    begin
        Log.Seed('get');
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure List_WriteThenRaise()
    var
        P: TestPage "NB List";
    begin
        Log.Seed('write');
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure ListExt_PageExtensionRaises()
    var
        P: TestPage "NB List Ext Base";
    begin
        Log.Seed('error');
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure ListEvent_SubscriberRaises()
    var
        P: TestPage "NB List Event";
    begin
        Log.Seed('error');
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure ListAgcr_AfterGetCurrRecordRaises()
    var
        P: TestPage "NB List Agcr";
    begin
        Log.Seed('error');
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure List_EmptyTable_Raise()
    var
        Row: Record "NB Row";
        P: TestPage "NB List NoFilter";
    begin
        Log.Seed('error');
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure CardAgcr_Quiet_First()
    var
        P: TestPage "NB Card Agcr";
    begin
        Log.Seed('');
        P.OpenEdit();
        P.First();
        P.Close();
    end;

    [Test]
    procedure CardRO_OpenNew_Quiet()
    var
        P: TestPage "NB Card RO";
    begin
        Log.Seed('');
        P.OpenNew();
        P.Close();
    end;

    [Test]
    procedure ListRONoInsert_OpenNew_Quiet()
    var
        P: TestPage "NB List RO NoInsert";
    begin
        Log.Seed('');
        P.OpenNew();
        P.Close();
    end;

    [Test]
    procedure List_OpenView_Raise()
    var
        P: TestPage "NB List";
    begin
        Log.Seed('error');
        P.OpenView();
        P.Close();
    end;
}

codeunit 79921 "NB Open Refused List"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";

    [Test]
    procedure List_Raise_Served()
    var
        P: TestPage "NB List";
    begin
        Log.Seed('error');
        P.OpenEdit();
        if GetLastErrorText() <> 'NB new record raised' then
            Error('last error %1', GetLastErrorText());
        if P.First() then
            Error('First answered Yes');
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79922 "NB Open Refused Card"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";

    [Test]
    procedure Card_Quiet_First_Served()
    var
        P: TestPage "NB Card";
    begin
        Log.Seed('');
        P.OpenEdit();
        if P.First() then
            Error('First answered Yes');
        P.Close();
        if Log.NewRecords() <> 2 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79923 "NB Open Refused Last"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";

    [Test]
    procedure ListRO_OpenNew_ThenLast()
    var
        P: TestPage "NB List RO";
    begin
        Log.Seed('');
        P.OpenNew();
        if not P.Last() then
            Error('Last answered No');
        P.Close();
    end;
}
