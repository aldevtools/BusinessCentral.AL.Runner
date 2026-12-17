codeunit 79920 "NB Open Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB Log";

    local procedure Seed(RaiseMode: Text)
    var
        Row: Record "NB Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        Log.Start(RaiseMode);
        ClearLastError();
    end;

    // The shapes the head serves (corpus PR 2359).
    [Test]
    procedure List_Raise_Served()
    var
        P: TestPage "NB List";
    begin
        Seed('error');
        P.OpenEdit();
        if GetLastErrorText() <> 'NB new record raised' then
            Error('last error %1', GetLastErrorText());
        if P.First() then
            Error('First answered Yes');
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;

    [Test]
    procedure Card_Quiet_First_Served()
    var
        P: TestPage "NB Card";
    begin
        Seed('');
        P.OpenEdit();
        if P.First() then
            Error('First answered Yes');
        P.Close();
        if Log.NewRecords() <> 2 then
            Error('runs %1', Log.NewRecords());
    end;

    [Test]
    procedure ListRO_OpenNew_Raise_Served()
    var
        P: TestPage "NB List RO";
    begin
        Seed('error');
        P.OpenNew();
        P.Close();
        if Log.NewRecords() <> 0 then
            Error('runs %1', Log.NewRecords());
    end;

    // After the open of a read-only list with OpenNew only Close is measured: the head refuses First.
    [Test]
    procedure ListRO_OpenNew_ThenFirst()
    var
        P: TestPage "NB List RO";
    begin
        Seed('');
        P.OpenNew();
        P.First();
        P.Close();
    end;

    // Shapes that keep main's answer: the error is refused on both.
    [Test]
    procedure Document_OpenEdit_Raise()
    var
        P: TestPage "NB Document";
    begin
        Seed('error');
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure List_OtherErrorCode_Raise()
    var
        P: TestPage "NB List";
    begin
        Seed('get');
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure List_WriteThenRaise()
    var
        P: TestPage "NB List";
    begin
        Seed('write');
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure ListExt_PageExtensionRaises()
    var
        P: TestPage "NB List Ext Base";
    begin
        Seed('error');
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure ListEvent_SubscriberRaises()
    var
        P: TestPage "NB List Event";
    begin
        Seed('error');
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure ListAgcr_AfterGetCurrRecordRaises()
    var
        P: TestPage "NB List Agcr";
    begin
        Seed('error');
        P.OpenEdit();
        P.Close();
    end;

    [Test]
    procedure List_EmptyTable_Raise()
    var
        Row: Record "NB Row";
        P: TestPage "NB List NoFilter";
    begin
        Seed('error');
        Row.DeleteAll();
        P.OpenEdit();
        P.Close();
    end;

    // Shapes the head leaves as main has them: no change of outcome.
    [Test]
    procedure CardAgcr_Quiet_First()
    var
        P: TestPage "NB Card Agcr";
    begin
        Seed('');
        P.OpenEdit();
        P.First();
        P.Close();
    end;

    [Test]
    procedure CardRO_OpenNew_Quiet()
    var
        P: TestPage "NB Card RO";
    begin
        Seed('');
        P.OpenNew();
        P.Close();
    end;

    [Test]
    procedure ListRONoInsert_OpenNew_Quiet()
    var
        P: TestPage "NB List RO NoInsert";
    begin
        Seed('');
        P.OpenNew();
        P.Close();
    end;

    [Test]
    procedure List_OpenView_Raise()
    var
        P: TestPage "NB List";
    begin
        Seed('error');
        P.OpenView();
        P.Close();
    end;
}
