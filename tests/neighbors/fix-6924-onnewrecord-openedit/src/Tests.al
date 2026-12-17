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
        Row: Record "NB Row";
    begin
        Log.Seed('');
        P.OpenNew();
        if not P.Last() then
            Error('Last answered No');
        if P.Id.Value() <> '2' then
            Error('Id %1', P.Id.Value());
        P.Close();
    end;
}

codeunit 79924 "NB Open Refused Previous"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";

    [Test]
    procedure ListRO_OpenNew_ThenPrevious()
    var
        P: TestPage "NB List RO";
        Row: Record "NB Row";
    begin
        Log.Seed('');
        P.OpenNew();
        if P.Previous() then
            Error('Previous answered Yes');
        if P.Id.Value() <> '1' then
            Error('Id %1', P.Id.Value());
        P.Close();
    end;
}

codeunit 79925 "NB Open Refused LastPrevious"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";

    [Test]
    procedure ListRO_OpenNew_ThenLastPrevious()
    var
        P: TestPage "NB List RO";
        Row: Record "NB Row";
    begin
        Log.Seed('');
        P.OpenNew();
        if not P.Last() then
            Error('Last answered No');
        if not P.Previous() then
            Error('Previous answered No');
        if P.Id.Value() <> '1' then
            Error('Id %1', P.Id.Value());
        P.Close();
    end;
}

codeunit 79926 "NB Open Refused SetValue"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";

    [Test]
    procedure ListRO_OpenNew_ThenSetValue()
    var
        P: TestPage "NB List RO";
        Row: Record "NB Row";
    begin
        Log.Seed('');
        P.OpenNew();
        P.Name.SetValue('Changed');
        if P.Name.Value() <> 'Changed' then
            Error('Name %1', P.Name.Value());
        P.Close();
    end;
}

codeunit 79927 "NB Open Refused Action"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";

    [Test]
    procedure ListRO_OpenNew_ThenAction()
    var
        P: TestPage "NB List RO";
        Row: Record "NB Row";
    begin
        Log.Seed('');
        P.OpenNew();
        P.Act.Invoke();
        if Log.Actions() <> 1 then
            Error('actions %1', Log.Actions());
        P.Close();
    end;
}

codeunit 79928 "NB Open Refused Filter"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";

    [Test]
    procedure ListRO_OpenNew_ThenFilter()
    var
        P: TestPage "NB List RO";
        Row: Record "NB Row";
    begin
        Log.Seed('');
        P.OpenNew();
        P.Filter.SetFilter(Id, '2');
        if not P.First() then
            Error('First answered No');
        if P.Id.Value() <> '2' then
            Error('Id %1', P.Id.Value());
        P.Close();
    end;
}

codeunit 79929 "NB Open Refused GetFilter"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";

    [Test]
    procedure ListRO_OpenNew_ThenGetFilter()
    var
        P: TestPage "NB List RO";
        Row: Record "NB Row";
    begin
        Log.Seed('');
        P.OpenNew();
        if P.Filter.GetFilter(Id) <> '' then
            Error('filter %1', P.Filter.GetFilter(Id));
        P.Close();
    end;
}

codeunit 79930 "NB Open Refused KeySetValue"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";

    [Test]
    procedure ListRO_OpenNew_ThenKeySetValue()
    var
        P: TestPage "NB List RO";
        Row: Record "NB Row";
    begin
        Log.Seed('');
        P.OpenNew();
        P.Id.SetValue(5);
        P.Close();
    end;
}

codeunit 79931 "NB Open Refused Caption"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";

    [Test]
    procedure ListRO_OpenNew_ThenCaption()
    var
        P: TestPage "NB List RO";
        Row: Record "NB Row";
    begin
        Log.Seed('');
        P.OpenNew();
        if P.Caption() = 'x' then
            Error('caption');
        P.Close();
    end;
}

codeunit 79932 "NB Open Other Code"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";

    [Test]
    procedure ListROValidate_OpenNew_ThenFirst()
    var
        P: TestPage "NB List RO Validate";
        Row: Record "NB Row";
    begin
        Log.Seed('');
        P.OpenNew();
        if not P.First() then
            Error('First answered No');
        P.Close();
    end;

    [Test]
    procedure ListROBare_OpenNew_ThenFirst()
    var
        P: TestPage "NB List RO Bare";
        Row: Record "NB Row";
    begin
        Log.Seed('');
        P.OpenNew();
        if not P.First() then
            Error('First answered No');
        P.Close();
    end;
}

codeunit 79933 "NB Open NoRows"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";

    [Test]
    procedure ListRO_OpenNew_NoRows_ThenPrevious()
    var
        P: TestPage "NB List RO";
    begin
        Log.Seed('');
        Log.HideRows();
        P.OpenNew();
        if P.Previous() then
            Error('Previous answered Yes');
        P.Close();
    end;

    [Test]
    procedure ListRO_OpenNew_NoRows_ThenAction()
    var
        P: TestPage "NB List RO";
    begin
        Log.Seed('');
        Log.HideRows();
        P.OpenNew();
        P.Act.Invoke();
        if Log.Actions() <> 1 then
            Error('actions %1', Log.Actions());
        P.Close();
    end;

    [Test]
    procedure ListRO_OpenNew_NoRows_ThenFilter()
    var
        P: TestPage "NB List RO";
    begin
        Log.Seed('');
        Log.HideRows();
        P.OpenNew();
        P.Filter.SetFilter(Id, '2');
        if not P.First() then
            Error('First answered No');
        if P.Id.Value() <> '2' then
            Error('Id %1', P.Id.Value());
        P.Close();
    end;

    [Test]
    procedure ListRO_OpenNew_NoRows_ThenLast()
    var
        P: TestPage "NB List RO";
    begin
        Log.Seed('');
        Log.HideRows();
        P.OpenNew();
        if P.Last() then
            Error('Last answered Yes');
        P.Close();
    end;

    [Test]
    procedure ListRO_OpenNew_NoRows_ThenSetValue()
    var
        P: TestPage "NB List RO";
    begin
        Log.Seed('');
        Log.HideRows();
        P.OpenNew();
        asserterror P.Name.SetValue('Changed');
        if GetLastErrorText() <> 'The row does not exist on the TestPage.' then
            Error('error %1', GetLastErrorText());
        P.Close();
    end;
}
