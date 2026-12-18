// One codeunit per test, so that a test main refuses does not taint the next one on main (ran-after-refused-step).

codeunit 79960 "NB T 79960"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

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

codeunit 79961 "NB T 79961"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure List_ThenClear_LastErrorKept()
    var
        P: TestPage "NB List";
    begin
        Log.Seed('error');
        P.OpenEdit();
        P.Close();
        if GetLastErrorText() <> 'NB new record raised' then
            Error('after Close %1', GetLastErrorText());
        ClearLastError();
        if GetLastErrorText() <> '' then
            Error('after ClearLastError %1', GetLastErrorText());
    end;
}

codeunit 79962 "NB T 79962"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure Card_Raise_First_Served()
    var
        P: TestPage "NB Card";
    begin
        Log.Seed('error');
        P.OpenEdit();
        if GetLastErrorText() <> 'NB new record raised' then
            Error('last error %1', GetLastErrorText());
        if P.First() then
            Error('First answered Yes');
        P.Close();
        if Log.NewRecords() <> 2 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79963 "NB T 79963"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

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

codeunit 79964 "NB T 79964"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure Card_First_Twice()
    var
        P: TestPage "NB Card";
    begin
        Log.Seed('error');
        P.OpenEdit();
        if P.First() then
            Error('First answered Yes');
        if P.First() then
            Error('second First answered Yes');
        P.Close();
        if Log.NewRecords() <> 3 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79965 "NB T 79965"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure ListSub_FilterFromOpenPageEvent_Raise()
    var
        P: TestPage "NB List Sub";
    begin
        Log.Seed('error');
        P.OpenEdit();
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79966 "NB T 79966"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure Worksheet_Raise()
    var
        P: TestPage "NB Worksheet";
    begin
        Log.Seed('error');
        P.OpenEdit();
        P.Close();
    end;
}

codeunit 79967 "NB T 79967"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure Document_Raise()
    var
        P: TestPage "NB Document";
    begin
        Log.Seed('error');
        P.OpenEdit();
        P.Close();
    end;
}

codeunit 79968 "NB T 79968"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure ListDeep_AssignThenNestedRaise()
    var
        P: TestPage "NB List Deep";
    begin
        Log.Seed('error');
        P.OpenEdit();
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79969 "NB T 79969"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure ListAssign_RecFieldThenError()
    var
        P: TestPage "NB List Assign";
    begin
        Log.Seed('error');
        P.OpenEdit();
        P.Close();
    end;
}

codeunit 79970 "NB T 79970"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    [HandlerFunctions('AcceptMessage')]
    procedure ListMessage_MessageThenError()
    var
        P: TestPage "NB List Message";
    begin
        Log.Seed('error');
        P.OpenEdit();
        P.Close();
    end;

    [MessageHandler]
    procedure AcceptMessage(Message: Text[1024])
    begin
    end;
}

codeunit 79971 "NB T 79971"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure ListFind_OnOpenPageFindFirst()
    var
        P: TestPage "NB List Find";
    begin
        Log.Seed('error');
        P.OpenEdit();
        P.Close();
    end;
}

codeunit 79972 "NB T 79972"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure ListSourceView_EmptyView_Raise()
    var
        P: TestPage "NB List SourceView";
    begin
        Log.Seed('error');
        P.OpenEdit();
        P.Close();
    end;
}

codeunit 79973 "NB T 79973"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure List_EmptyTable_Raise()
    var
        P: TestPage "NB List NoFilter";
    begin
        Row.DeleteAll();
        Log.Seed('error');
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;
}

codeunit 79974 "NB T 79974"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure Card_Next_ThenFirst()
    var
        P: TestPage "NB Card";
    begin
        Log.Seed('');
        P.OpenEdit();
        if P.Next() then
            Error('Next answered Yes');
        if P.First() then
            Error('First answered Yes');
        P.Close();
    end;
}

codeunit 79975 "NB T 79975"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure Card_Filter_ThenFirst()
    var
        P: TestPage "NB Card";
    begin
        Log.Seed('');
        P.OpenEdit();
        P.Filter.SetFilter(Id, '1');
        if not P.First() then
            Error('First answered No');
        P.Close();
    end;
}

codeunit 79976 "NB T 79976"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure ListAgcr_AfterGetCurrRecordRaises()
    var
        P: TestPage "NB List Agcr";
    begin
        Log.Seed('error');
        P.OpenEdit();
        P.Close();
    end;
}

codeunit 79977 "NB T 79977"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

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
}

codeunit 79978 "NB T 79978"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure ListEvent_SubscriberRaises()
    var
        P: TestPage "NB List Event";
    begin
        Log.Seed('error');
        P.OpenEdit();
        P.Close();
    end;
}

codeunit 79979 "NB T 79979"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure ListExt_PageExtensionRaises()
    var
        P: TestPage "NB List Ext Base";
    begin
        Log.Seed('error');
        P.OpenEdit();
        P.Close();
    end;
}

codeunit 79980 "NB T 79980"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure List_OtherErrorCode_Get()
    var
        P: TestPage "NB List Wide";
    begin
        Log.Seed('get');
        P.OpenEdit();
        P.Close();
    end;
}

codeunit 79981 "NB T 79981"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure List_WriteThenRaise()
    var
        P: TestPage "NB List Wide";
    begin
        Log.Seed('write');
        P.OpenEdit();
        P.Close();
    end;
}

codeunit 79982 "NB T 79982"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure ListTestField_TestFieldThenError()
    var
        P: TestPage "NB List TestField";
    begin
        Log.Seed('error');
        P.OpenEdit();
        P.Close();
    end;
}

codeunit 79983 "NB T 79983"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure CardPart_Raise()
    var
        P: TestPage "NB Card Part";
    begin
        Log.Seed('error');
        P.OpenEdit();
        P.Close();
    end;
}

codeunit 79984 "NB T 79984"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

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

codeunit 79985 "NB T 79985"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure List_FilterEmptiesAfterOpen_Raise()
    var
        P: TestPage "NB List Rows";
    begin
        Log.Seed('error');
        P.OpenEdit();
        P.Filter.SetFilter(Id, '100..200');
        P.First();
        P.Close();
    end;
}

codeunit 79986 "NB T 79986"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure List_Held_ThenValueRead()
    var
        P: TestPage "NB List";
    begin
        Log.Seed('error');
        P.OpenEdit();
        if P.Id.Value() <> '' then
            Error('Id %1', P.Id.Value());
        P.Close();
    end;
}

codeunit 79987 "NB T 79987"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure List_Held_ThenSetValue()
    var
        P: TestPage "NB List";
    begin
        Log.Seed('error');
        P.OpenEdit();
        P.Id.SetValue(5);
        P.Close();
    end;
}

codeunit 79988 "NB T 79988"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure List_Held_ThenNext()
    var
        P: TestPage "NB List";
    begin
        Log.Seed('error');
        P.OpenEdit();
        if P.Next() then
            Error('Next answered Yes');
        P.Close();
    end;
}

codeunit 79989 "NB T 79989"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure List_Held_ThenLast()
    var
        P: TestPage "NB List";
    begin
        Log.Seed('error');
        P.OpenEdit();
        if P.Last() then
            Error('Last answered Yes');
        P.Close();
    end;
}

codeunit 79990 "NB T 79990"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure ListAction_Held_ThenInvoke()
    var
        P: TestPage "NB List Action";
    begin
        Log.Seed('error');
        P.OpenEdit();
        P.Act.Invoke();
        P.Close();
        if Log.Actions() <> 1 then
            Error('actions %1', Log.Actions());
    end;
}

codeunit 79991 "NB T 79991"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";
        Row: Record "NB Row";

    [Test]
    procedure Card_Held_ThenValueRead()
    var
        P: TestPage "NB Card";
    begin
        Log.Seed('error');
        P.OpenEdit();
        if P.Id.Value() <> '' then
            Error('Id %1', P.Id.Value());
        P.Close();
    end;
}
