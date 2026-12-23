// TableType = CRM records handed to by-value event subscriber parameters (al-runner issue 10586). Each cell reads the view
// and Count; a Count that raises gives its error text. The Conn_ tests register the test table connection, the other tests
// register none.
table 51270 "BVC Crm"
{
    TableType = CRM;
    ExternalName = 'bvc_crm';
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Guid)
        {
            ExternalName = 'bvc_crmid';
            ExternalType = 'Uniqueidentifier';
            ExternalAccess = Insert;
            DataClassification = SystemMetadata;
        }
        field(2; Name; Text[100])
        {
            ExternalName = 'bvc_name';
            ExternalType = 'String';
            DataClassification = SystemMetadata;
        }
        field(3; Amount; Integer)
        {
            ExternalName = 'bvc_amount';
            ExternalType = 'Integer';
            DataClassification = SystemMetadata;
        }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
        key(NameKey; Name) { }
    }
}

codeunit 51271 "BVC Log"
{
    SingleInstance = true;

    var
        Seen: Text;

    procedure Put(Value: Text)
    begin
        Seen += Value;
    end;

    procedure Take() Value: Text
    begin
        Value := Seen;
        Seen := '';
    end;
}

codeunit 51272 "BVC Pub"
{
    procedure RaiseByValuePlain(var R: Record "BVC Crm" temporary)
    begin
        OnByValuePlain(R);
    end;

    procedure RaiseByValueTemp(var R: Record "BVC Crm" temporary)
    begin
        OnByValueTemp(R);
    end;

    procedure RaiseByValueStored(var R: Record "BVC Crm")
    begin
        OnByValuePlain(R);
    end;

    procedure RaiseVarPlain(var R: Record "BVC Crm" temporary)
    begin
        OnVarPlain(R);
    end;

    procedure RaiseVarTemp(var R: Record "BVC Crm" temporary)
    begin
        OnVarTemp(R);
    end;

    procedure RaiseVarStored(var R: Record "BVC Crm")
    begin
        OnVarPlain(R);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnByValuePlain(R: Record "BVC Crm")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnByValueTemp(R: Record "BVC Crm")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnVarPlain(var R: Record "BVC Crm")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnVarTemp(var R: Record "BVC Crm")
    begin
    end;

}

codeunit 51273 "BVC Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Pub", 'OnByValuePlain', '', false, false)]
    local procedure HByValuePlain(R: Record "BVC Crm")
    var
        Group2: Text;
        Number: Integer;
    begin
        Log.Put(StrSubstNo('temp=%1', R.IsTemporary()));
        Log.Put(StrSubstNo(' grp=%1', R.FilterGroup()));
        Log.Put(StrSubstNo(' f={%1}', R.GetFilters()));
        R.FilterGroup(2);
        Group2 := R.GetFilters();
        R.FilterGroup(0);
        Log.Put(StrSubstNo(' g2={%1} key=%2 asc=%3 mo=%4', Group2, R.CurrentKey(), R.Ascending(), R.MarkedOnly()));
        Log.Put(StrSubstNo(' view=%1 loaded=%2', R.GetView(false), R.AreFieldsLoaded(Amount)));
        if TryCount(R, Number) then
            Log.Put(StrSubstNo(' count=%1', Number))
        else
            Log.Put(' count=error: ' + GetLastErrorText());
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Pub", 'OnByValueTemp', '', false, false)]
    local procedure HByValueTemp(R: Record "BVC Crm" temporary)
    var
        Group2: Text;
        Number: Integer;
    begin
        Log.Put(StrSubstNo('temp=%1', R.IsTemporary()));
        Log.Put(StrSubstNo(' grp=%1', R.FilterGroup()));
        Log.Put(StrSubstNo(' f={%1}', R.GetFilters()));
        R.FilterGroup(2);
        Group2 := R.GetFilters();
        R.FilterGroup(0);
        Log.Put(StrSubstNo(' g2={%1} key=%2 asc=%3 mo=%4', Group2, R.CurrentKey(), R.Ascending(), R.MarkedOnly()));
        Log.Put(StrSubstNo(' view=%1 loaded=%2', R.GetView(false), R.AreFieldsLoaded(Amount)));
        if TryCount(R, Number) then
            Log.Put(StrSubstNo(' count=%1', Number))
        else
            Log.Put(' count=error: ' + GetLastErrorText());
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Pub", 'OnVarPlain', '', false, false)]
    local procedure HVarPlain(R: Record "BVC Crm")
    var
        Group2: Text;
        Number: Integer;
    begin
        Log.Put(StrSubstNo('temp=%1', R.IsTemporary()));
        Log.Put(StrSubstNo(' grp=%1', R.FilterGroup()));
        Log.Put(StrSubstNo(' f={%1}', R.GetFilters()));
        R.FilterGroup(2);
        Group2 := R.GetFilters();
        R.FilterGroup(0);
        Log.Put(StrSubstNo(' g2={%1} key=%2 asc=%3 mo=%4', Group2, R.CurrentKey(), R.Ascending(), R.MarkedOnly()));
        Log.Put(StrSubstNo(' view=%1 loaded=%2', R.GetView(false), R.AreFieldsLoaded(Amount)));
        if TryCount(R, Number) then
            Log.Put(StrSubstNo(' count=%1', Number))
        else
            Log.Put(' count=error: ' + GetLastErrorText());
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVC Pub", 'OnVarTemp', '', false, false)]
    local procedure HVarTemp(R: Record "BVC Crm" temporary)
    var
        Group2: Text;
        Number: Integer;
    begin
        Log.Put(StrSubstNo('temp=%1', R.IsTemporary()));
        Log.Put(StrSubstNo(' grp=%1', R.FilterGroup()));
        Log.Put(StrSubstNo(' f={%1}', R.GetFilters()));
        R.FilterGroup(2);
        Group2 := R.GetFilters();
        R.FilterGroup(0);
        Log.Put(StrSubstNo(' g2={%1} key=%2 asc=%3 mo=%4', Group2, R.CurrentKey(), R.Ascending(), R.MarkedOnly()));
        Log.Put(StrSubstNo(' view=%1 loaded=%2', R.GetView(false), R.AreFieldsLoaded(Amount)));
        if TryCount(R, Number) then
            Log.Put(StrSubstNo(' count=%1', Number))
        else
            Log.Put(' count=error: ' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryCount(var R: Record "BVC Crm"; var Number: Integer)
    begin
        Number := R.Count();
    end;

    var
        Log: Codeunit "BVC Log";
}

codeunit 51274 "BVC Crm By Value Tests"
{
    Subtype = Test;

    var
        Pub: Codeunit "BVC Pub";
        Log: Codeunit "BVC Log";

    local procedure Seed(var R: Record "BVC Crm" temporary)
    begin
        AddRow(R, '{00000000-0000-0000-0000-000000000001}', 'C', 30);
        AddRow(R, '{00000000-0000-0000-0000-000000000002}', 'B', 20);
        AddRow(R, '{00000000-0000-0000-0000-000000000003}', 'A', 10);
    end;

    local procedure AddRow(var R: Record "BVC Crm" temporary; Id: Text; Name: Text[100]; Amount: Integer)
    begin
        R.Init();
        Evaluate(R.Id, Id);
        R.Name := Name;
        R.Amount := Amount;
        R.Insert();
    end;

    local procedure Connect()
    begin
        if HasTableConnection(TableConnectionType::CRM, 'BVC') then
            UnregisterTableConnection(TableConnectionType::CRM, 'BVC');
        RegisterTableConnection(TableConnectionType::CRM, 'BVC', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'BVC');
    end;

    local procedure SeedStored()
    var
        R: Record "BVC Crm";
    begin
        R.DeleteAll();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Name := 'C';
        R.Amount := 30;
        R.Insert();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000002}');
        R.Name := 'B';
        R.Amount := 20;
        R.Insert();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000003}');
        R.Name := 'A';
        R.Amount := 10;
        R.Insert();
    end;

    local procedure CheckError(Expected: Text)
    begin
        if GetLastErrorText() <> Expected then
            Error('OBS|ERR:%1|', GetLastErrorText());
    end;

    local procedure Check(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Log.Take();
        if Actual <> Expected then
            Error('OBS|%1|', Actual);
    end;

    [Test]
    procedure TempRec_ByValuePub_TempSub_Group0()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Seed(R);
        R.FindFirst();
        R.SetRange(Amount, 10, 20);
        Pub.RaiseByValueTemp(R);
        Check('temp=Yes grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_TempRec_ByValuePub_PlainSub_Group0()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Connect();
        Seed(R);
        R.FindFirst();
        R.SetRange(Amount, 10, 20);
        Pub.RaiseByValuePlain(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_StoredRec_ByValuePub_PlainSub_Group0()
    var
        R: Record "BVC Crm";
    begin
        Log.Take();
        Connect();
        SeedStored();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Find();
        R.SetRange(Amount, 10, 20);
        Pub.RaiseByValueStored(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=3');
    end;

    [Test]
    procedure TempRec_VarPub_TempSub_Group0()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Seed(R);
        R.FindFirst();
        R.SetRange(Amount, 10, 20);
        Pub.RaiseVarTemp(R);
        Check('temp=Yes grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_TempRec_VarPub_PlainSub_Group0()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Connect();
        Seed(R);
        R.FindFirst();
        R.SetRange(Amount, 10, 20);
        Pub.RaiseVarPlain(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_StoredRec_VarPub_PlainSub_Group0()
    var
        R: Record "BVC Crm";
    begin
        Log.Take();
        Connect();
        SeedStored();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Find();
        R.SetRange(Amount, 10, 20);
        Pub.RaiseVarStored(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=3');
    end;

    [Test]
    procedure TempRec_ByValuePub_TempSub_Group2()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Seed(R);
        R.FindFirst();
        R.FilterGroup(2);
        R.SetRange(Amount, 10, 20);
        R.FilterGroup(0);
        Pub.RaiseByValueTemp(R);
        Check('temp=Yes grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_TempRec_ByValuePub_PlainSub_Group2()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Connect();
        Seed(R);
        R.FindFirst();
        R.FilterGroup(2);
        R.SetRange(Amount, 10, 20);
        R.FilterGroup(0);
        Pub.RaiseByValuePlain(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_StoredRec_ByValuePub_PlainSub_Group2()
    var
        R: Record "BVC Crm";
    begin
        Log.Take();
        Connect();
        SeedStored();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Find();
        R.FilterGroup(2);
        R.SetRange(Amount, 10, 20);
        R.FilterGroup(0);
        Pub.RaiseByValueStored(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=3');
    end;

    [Test]
    procedure TempRec_VarPub_TempSub_Group2()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Seed(R);
        R.FindFirst();
        R.FilterGroup(2);
        R.SetRange(Amount, 10, 20);
        R.FilterGroup(0);
        Pub.RaiseVarTemp(R);
        Check('temp=Yes grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_TempRec_VarPub_PlainSub_Group2()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Connect();
        Seed(R);
        R.FindFirst();
        R.FilterGroup(2);
        R.SetRange(Amount, 10, 20);
        R.FilterGroup(0);
        Pub.RaiseVarPlain(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_StoredRec_VarPub_PlainSub_Group2()
    var
        R: Record "BVC Crm";
    begin
        Log.Take();
        Connect();
        SeedStored();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Find();
        R.FilterGroup(2);
        R.SetRange(Amount, 10, 20);
        R.FilterGroup(0);
        Pub.RaiseVarStored(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=3');
    end;

    [Test]
    procedure TempRec_ByValuePub_TempSub_CurrentKey()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Seed(R);
        R.FindFirst();
        R.SetCurrentKey(Name);
        Pub.RaiseByValueTemp(R);
        Check('temp=Yes grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_TempRec_ByValuePub_PlainSub_CurrentKey()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Connect();
        Seed(R);
        R.FindFirst();
        R.SetCurrentKey(Name);
        Pub.RaiseByValuePlain(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_StoredRec_ByValuePub_PlainSub_CurrentKey()
    var
        R: Record "BVC Crm";
    begin
        Log.Take();
        Connect();
        SeedStored();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Find();
        R.SetCurrentKey(Name);
        Pub.RaiseByValueStored(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=3');
    end;

    [Test]
    procedure TempRec_VarPub_TempSub_CurrentKey()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Seed(R);
        R.FindFirst();
        R.SetCurrentKey(Name);
        Pub.RaiseVarTemp(R);
        Check('temp=Yes grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_TempRec_VarPub_PlainSub_CurrentKey()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Connect();
        Seed(R);
        R.FindFirst();
        R.SetCurrentKey(Name);
        Pub.RaiseVarPlain(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_StoredRec_VarPub_PlainSub_CurrentKey()
    var
        R: Record "BVC Crm";
    begin
        Log.Take();
        Connect();
        SeedStored();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Find();
        R.SetCurrentKey(Name);
        Pub.RaiseVarStored(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=3');
    end;

    [Test]
    procedure TempRec_ByValuePub_TempSub_Descending()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Seed(R);
        R.FindFirst();
        R.Ascending(false);
        Pub.RaiseByValueTemp(R);
        Check('temp=Yes grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_TempRec_ByValuePub_PlainSub_Descending()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Connect();
        Seed(R);
        R.FindFirst();
        R.Ascending(false);
        Pub.RaiseByValuePlain(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_StoredRec_ByValuePub_PlainSub_Descending()
    var
        R: Record "BVC Crm";
    begin
        Log.Take();
        Connect();
        SeedStored();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Find();
        R.Ascending(false);
        Pub.RaiseByValueStored(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=3');
    end;

    [Test]
    procedure TempRec_VarPub_TempSub_Descending()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Seed(R);
        R.FindFirst();
        R.Ascending(false);
        Pub.RaiseVarTemp(R);
        Check('temp=Yes grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_TempRec_VarPub_PlainSub_Descending()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Connect();
        Seed(R);
        R.FindFirst();
        R.Ascending(false);
        Pub.RaiseVarPlain(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_StoredRec_VarPub_PlainSub_Descending()
    var
        R: Record "BVC Crm";
    begin
        Log.Take();
        Connect();
        SeedStored();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Find();
        R.Ascending(false);
        Pub.RaiseVarStored(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=3');
    end;

    [Test]
    procedure TempRec_ByValuePub_TempSub_Mark()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Seed(R);
        R.FindFirst();
        R.Mark(true);
        R.MarkedOnly(true);
        Pub.RaiseByValueTemp(R);
        Check('temp=Yes grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_TempRec_ByValuePub_PlainSub_Mark()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Connect();
        Seed(R);
        R.FindFirst();
        R.Mark(true);
        R.MarkedOnly(true);
        Pub.RaiseByValuePlain(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_StoredRec_ByValuePub_PlainSub_Mark()
    var
        R: Record "BVC Crm";
    begin
        Log.Take();
        Connect();
        SeedStored();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Find();
        R.Mark(true);
        R.MarkedOnly(true);
        Pub.RaiseByValueStored(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=3');
    end;

    [Test]
    procedure TempRec_VarPub_TempSub_Mark()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Seed(R);
        R.FindFirst();
        R.Mark(true);
        R.MarkedOnly(true);
        Pub.RaiseVarTemp(R);
        Check('temp=Yes grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_TempRec_VarPub_PlainSub_Mark()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Connect();
        Seed(R);
        R.FindFirst();
        R.Mark(true);
        R.MarkedOnly(true);
        Pub.RaiseVarPlain(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_StoredRec_VarPub_PlainSub_Mark()
    var
        R: Record "BVC Crm";
    begin
        Log.Take();
        Connect();
        SeedStored();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Find();
        R.Mark(true);
        R.MarkedOnly(true);
        Pub.RaiseVarStored(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=3');
    end;

    [Test]
    procedure TempRec_ByValuePub_TempSub_LoadFields()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Seed(R);
        R.FindFirst();
        R.SetLoadFields(Name);
        Pub.RaiseByValueTemp(R);
        Check('temp=Yes grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_TempRec_ByValuePub_PlainSub_LoadFields()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Connect();
        Seed(R);
        R.FindFirst();
        R.SetLoadFields(Name);
        Pub.RaiseByValuePlain(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_StoredRec_ByValuePub_PlainSub_LoadFields()
    var
        R: Record "BVC Crm";
    begin
        Log.Take();
        Connect();
        SeedStored();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Find();
        R.SetLoadFields(Name);
        Pub.RaiseByValueStored(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=3');
    end;

    [Test]
    procedure TempRec_VarPub_TempSub_LoadFields()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Seed(R);
        R.FindFirst();
        R.SetLoadFields(Name);
        Pub.RaiseVarTemp(R);
        Check('temp=Yes grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_TempRec_VarPub_PlainSub_LoadFields()
    var
        R: Record "BVC Crm" temporary;
    begin
        Log.Take();
        Connect();
        Seed(R);
        R.FindFirst();
        R.SetLoadFields(Name);
        Pub.RaiseVarPlain(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=0');
    end;

    [Test]
    procedure Conn_StoredRec_VarPub_PlainSub_LoadFields()
    var
        R: Record "BVC Crm";
    begin
        Log.Take();
        Connect();
        SeedStored();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Find();
        R.SetLoadFields(Name);
        Pub.RaiseVarStored(R);
        Check('temp=No grp=0 f={} g2={} key=Id asc=Yes mo=No view=VERSION(1) SORTING(Field1) loaded=Yes count=3');
    end;
}
