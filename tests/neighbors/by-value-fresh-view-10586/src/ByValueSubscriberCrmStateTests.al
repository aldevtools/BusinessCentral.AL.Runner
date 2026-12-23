// The record states a TableType = CRM record can also carry, handed to by-value event subscriber parameters (al-runner issue
// 10586): no view change, a filter in group 1, ChangeCompany, SetAutoCalcFields, ReadIsolation and a SubPageLink. The Conn_
// tests register the test table connection. The second company is created once and kept.
table 51275 "BVW Crm"
{
    TableType = CRM;
    ExternalName = 'bvw_crm';
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Guid)
        {
            ExternalName = 'bvw_crmid';
            ExternalType = 'Uniqueidentifier';
            ExternalAccess = Insert;
            DataClassification = SystemMetadata;
        }
        field(2; Name; Text[100])
        {
            ExternalName = 'bvw_name';
            ExternalType = 'String';
            DataClassification = SystemMetadata;
        }
        field(3; Amount; Integer)
        {
            ExternalName = 'bvw_amount';
            ExternalType = 'Integer';
            DataClassification = SystemMetadata;
        }
        field(4; Entries; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("BVW Side" where("Row Id" = field(Id)));
            Editable = false;
        }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
        key(NameKey; Name) { }
    }
}

table 51276 "BVW Side"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Row Id"; Guid) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 51277 "BVW Head"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Name; Text[100]) { }
    }

    keys
    {
        key(PK; Name) { Clustered = true; }
    }
}

codeunit 51275 "BVW Log"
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

codeunit 51276 "BVW Pub"
{
    procedure RaiseByValuePlain(var R: Record "BVW Crm" temporary)
    begin
        OnByValuePlain(R);
    end;

    procedure RaiseByValueTemp(var R: Record "BVW Crm" temporary)
    begin
        OnByValueTemp(R);
    end;

    procedure RaiseByValueStored(var R: Record "BVW Crm")
    begin
        OnByValuePlain(R);
    end;

    procedure RaiseVarPlain(var R: Record "BVW Crm" temporary)
    begin
        OnVarPlain(R);
    end;

    procedure RaiseVarTemp(var R: Record "BVW Crm" temporary)
    begin
        OnVarTemp(R);
    end;

    procedure RaiseVarStored(var R: Record "BVW Crm")
    begin
        OnVarPlain(R);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnByValuePlain(R: Record "BVW Crm")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnByValueTemp(R: Record "BVW Crm")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnVarPlain(var R: Record "BVW Crm")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnVarTemp(var R: Record "BVW Crm")
    begin
    end;
}

codeunit 51277 "BVW Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVW Pub", 'OnByValuePlain', '', false, false)]
    local procedure HByValuePlain(R: Record "BVW Crm")
    var
        Group1: Text;
        Group2: Text;
        Group4: Text;
        Company: Text;
        Number: Integer;
    begin
        Log.Put(StrSubstNo('temp=%1 grp=%2 f={%3}', R.IsTemporary(), R.FilterGroup(), R.GetFilters()));
        R.FilterGroup(1);
        Group1 := R.GetFilters();
        R.FilterGroup(2);
        Group2 := R.GetFilters();
        R.FilterGroup(4);
        Group4 := R.GetFilters();
        R.FilterGroup(0);
        Company := R.CurrentCompany();
        if Company = CompanyName() then
            Company := 'session';
        Log.Put(StrSubstNo(' g1={%1} g2={%2} g4={%3} key=%4 asc=%5', Group1, Group2, Group4, R.CurrentKey(), R.Ascending()));
        Log.Put(StrSubstNo(' view=%1 co=%2 iso=%3', R.GetView(false), Company, R.ReadIsolation()));
        if TryCount(R, Number) then
            Log.Put(StrSubstNo(' count=%1', Number))
        else
            Log.Put(' count=error: ' + GetLastErrorText());
        ReadEntries(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVW Pub", 'OnByValueTemp', '', false, false)]
    local procedure HByValueTemp(R: Record "BVW Crm" temporary)
    var
        Group1: Text;
        Group2: Text;
        Group4: Text;
        Company: Text;
        Number: Integer;
    begin
        Log.Put(StrSubstNo('temp=%1 grp=%2 f={%3}', R.IsTemporary(), R.FilterGroup(), R.GetFilters()));
        R.FilterGroup(1);
        Group1 := R.GetFilters();
        R.FilterGroup(2);
        Group2 := R.GetFilters();
        R.FilterGroup(4);
        Group4 := R.GetFilters();
        R.FilterGroup(0);
        Company := R.CurrentCompany();
        if Company = CompanyName() then
            Company := 'session';
        Log.Put(StrSubstNo(' g1={%1} g2={%2} g4={%3} key=%4 asc=%5', Group1, Group2, Group4, R.CurrentKey(), R.Ascending()));
        Log.Put(StrSubstNo(' view=%1 co=%2 iso=%3', R.GetView(false), Company, R.ReadIsolation()));
        if TryCount(R, Number) then
            Log.Put(StrSubstNo(' count=%1', Number))
        else
            Log.Put(' count=error: ' + GetLastErrorText());
        ReadEntries(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVW Pub", 'OnVarPlain', '', false, false)]
    local procedure HVarPlain(R: Record "BVW Crm")
    var
        Group1: Text;
        Group2: Text;
        Group4: Text;
        Company: Text;
        Number: Integer;
    begin
        Log.Put(StrSubstNo('temp=%1 grp=%2 f={%3}', R.IsTemporary(), R.FilterGroup(), R.GetFilters()));
        R.FilterGroup(1);
        Group1 := R.GetFilters();
        R.FilterGroup(2);
        Group2 := R.GetFilters();
        R.FilterGroup(4);
        Group4 := R.GetFilters();
        R.FilterGroup(0);
        Company := R.CurrentCompany();
        if Company = CompanyName() then
            Company := 'session';
        Log.Put(StrSubstNo(' g1={%1} g2={%2} g4={%3} key=%4 asc=%5', Group1, Group2, Group4, R.CurrentKey(), R.Ascending()));
        Log.Put(StrSubstNo(' view=%1 co=%2 iso=%3', R.GetView(false), Company, R.ReadIsolation()));
        if TryCount(R, Number) then
            Log.Put(StrSubstNo(' count=%1', Number))
        else
            Log.Put(' count=error: ' + GetLastErrorText());
        ReadEntries(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVW Pub", 'OnVarTemp', '', false, false)]
    local procedure HVarTemp(R: Record "BVW Crm" temporary)
    var
        Group1: Text;
        Group2: Text;
        Group4: Text;
        Company: Text;
        Number: Integer;
    begin
        Log.Put(StrSubstNo('temp=%1 grp=%2 f={%3}', R.IsTemporary(), R.FilterGroup(), R.GetFilters()));
        R.FilterGroup(1);
        Group1 := R.GetFilters();
        R.FilterGroup(2);
        Group2 := R.GetFilters();
        R.FilterGroup(4);
        Group4 := R.GetFilters();
        R.FilterGroup(0);
        Company := R.CurrentCompany();
        if Company = CompanyName() then
            Company := 'session';
        Log.Put(StrSubstNo(' g1={%1} g2={%2} g4={%3} key=%4 asc=%5', Group1, Group2, Group4, R.CurrentKey(), R.Ascending()));
        Log.Put(StrSubstNo(' view=%1 co=%2 iso=%3', R.GetView(false), Company, R.ReadIsolation()));
        if TryCount(R, Number) then
            Log.Put(StrSubstNo(' count=%1', Number))
        else
            Log.Put(' count=error: ' + GetLastErrorText());
        ReadEntries(R);
    end;

    // Whether a read of the parameter calculates the FlowField, as SetAutoCalcFields would.
    local procedure ReadEntries(var R: Record "BVW Crm")
    var
        RowId: Guid;
    begin
        Evaluate(RowId, '{00000000-0000-0000-0000-000000000001}');
        if not R.Get(RowId) then begin
            R.Init();
            R.Id := RowId;
            R.Insert();
        end;
        R.Get(RowId);
        Log.Put(StrSubstNo(' entries=%1', R.Entries));
    end;

    [TryFunction]
    local procedure TryCount(var R: Record "BVW Crm"; var Number: Integer)
    begin
        Number := R.Count();
    end;

    var
        Log: Codeunit "BVW Log";
}

page 51275 "BVW Card"
{
    PageType = Card;
    SourceTable = "BVW Head";

    layout
    {
        area(Content)
        {
            field(Name; Rec.Name) { ApplicationArea = All; }
            part(Stored; "BVW Stored Part")
            {
                ApplicationArea = All;
                SubPageLink = Name = field(Name);
            }
            part(Temp; "BVW Temp Part")
            {
                ApplicationArea = All;
                SubPageLink = Name = field(Name);
            }
        }
    }
}

page 51276 "BVW Stored Part"
{
    PageType = ListPart;
    SourceTable = "BVW Crm";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Amount; Rec.Amount) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(RaiseByValueStored)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Pub: Codeunit "BVW Pub";
                begin
                    Pub.RaiseByValueStored(Rec);
                end;
            }
            action(RaiseVarStored)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Pub: Codeunit "BVW Pub";
                begin
                    Pub.RaiseVarStored(Rec);
                end;
            }
        }
    }
}

page 51277 "BVW Temp Part"
{
    PageType = ListPart;
    SourceTable = "BVW Crm";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Amount; Rec.Amount) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(RaiseByValuePlain)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Pub: Codeunit "BVW Pub";
                begin
                    Pub.RaiseByValuePlain(Rec);
                end;
            }
            action(RaiseByValueTemp)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Pub: Codeunit "BVW Pub";
                begin
                    Pub.RaiseByValueTemp(Rec);
                end;
            }
            action(RaiseVarPlain)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Pub: Codeunit "BVW Pub";
                begin
                    Pub.RaiseVarPlain(Rec);
                end;
            }
            action(RaiseVarTemp)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Pub: Codeunit "BVW Pub";
                begin
                    Pub.RaiseVarTemp(Rec);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        AddRow('{00000000-0000-0000-0000-000000000001}', 'C', 30);
        AddRow('{00000000-0000-0000-0000-000000000002}', 'B', 20);
        AddRow('{00000000-0000-0000-0000-000000000003}', 'A', 10);
    end;

    local procedure AddRow(Id: Text; Name: Text[100]; Amount: Integer)
    begin
        Rec.Init();
        Evaluate(Rec.Id, Id);
        Rec.Name := Name;
        Rec.Amount := Amount;
        Rec.Insert();
    end;
}

codeunit 51278 "BVW Fixture"
{
    var
        Log: Codeunit "BVW Log";

    procedure Seed(var R: Record "BVW Crm" temporary)
    begin
        AddRow(R, '{00000000-0000-0000-0000-000000000001}', 'C', 30);
        AddRow(R, '{00000000-0000-0000-0000-000000000002}', 'B', 20);
        AddRow(R, '{00000000-0000-0000-0000-000000000003}', 'A', 10);
    end;

    procedure AddRow(var R: Record "BVW Crm" temporary; Id: Text; Name: Text[100]; Amount: Integer)
    begin
        R.Init();
        Evaluate(R.Id, Id);
        R.Name := Name;
        R.Amount := Amount;
        R.Insert();
    end;

    procedure SeedSide()
    var
        Side: Record "BVW Side";
        EntryNo: Integer;
    begin
        Side.DeleteAll();
        for EntryNo := 1 to 2 do begin
            Side."Entry No." := EntryNo;
            Evaluate(Side."Row Id", '{00000000-0000-0000-0000-000000000001}');
            Side.Insert();
        end;
        Commit();
    end;

    procedure Connect()
    begin
        if HasTableConnection(TableConnectionType::CRM, 'BVW') then
            UnregisterTableConnection(TableConnectionType::CRM, 'BVW');
        RegisterTableConnection(TableConnectionType::CRM, 'BVW', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'BVW');
    end;

    procedure SeedStored()
    var
        R: Record "BVW Crm";
    begin
        R.DeleteAll();
        AddStored('{00000000-0000-0000-0000-000000000001}', 'C', 30);
        AddStored('{00000000-0000-0000-0000-000000000002}', 'B', 20);
        AddStored('{00000000-0000-0000-0000-000000000003}', 'A', 10);
    end;

    procedure AddStored(Id: Text; Name: Text[100]; Amount: Integer)
    var
        R: Record "BVW Crm";
    begin
        R.Init();
        Evaluate(R.Id, Id);
        R.Name := Name;
        R.Amount := Amount;
        R.Insert();
    end;

    procedure OpenOtherCompany()
    var
        Company: Record Company;
    begin
        // Created once and never deleted: a delete per test drops the session on the server.
        if Company.Get('BVW OTHER') then
            exit;
        Company.Name := 'BVW OTHER';
        Company.Insert();
        Commit();
    end;


    procedure OpenCard(var Card: TestPage "BVW Card")
    var
        Head: Record "BVW Head";
    begin
        Head.DeleteAll();
        Head.Name := 'A';
        Head.Insert();
        Card.OpenView();
    end;

    procedure CheckError(Expected: Text)
    begin
        if GetLastErrorText() <> Expected then
            Error('OBS|ERR:%1|', GetLastErrorText());
    end;

    procedure Check(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Log.Take();
        if Actual <> Expected then
            Error('OBS|%1|', Actual);
    end;
}

codeunit 51279 "BVW Fresh Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Pub: Codeunit "BVW Pub";
        Log: Codeunit "BVW Log";
        Fixture: Codeunit "BVW Fixture";

    [Test]
    procedure TempRec_ByValuePub_TempSub_Fresh()
    var
        R: Record "BVW Crm" temporary;
    begin
        Log.Take();
        Fixture.SeedSide();
        Fixture.Seed(R);
        R.FindFirst();
        Pub.RaiseByValueTemp(R);
        Fixture.Check('temp=Yes grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=0 entries=0');
    end;

    [Test]
    procedure Conn_TempRec_ByValuePub_PlainSub_Fresh()
    var
        R: Record "BVW Crm" temporary;
    begin
        Log.Take();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.Seed(R);
        R.FindFirst();
        Pub.RaiseByValuePlain(R);
        Fixture.Check('temp=No grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=0 entries=0');
    end;

    [Test]
    procedure Conn_StoredRec_ByValuePub_PlainSub_Fresh()
    var
        R: Record "BVW Crm";
    begin
        Log.Take();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.SeedStored();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Find();
        Pub.RaiseByValueStored(R);
        Fixture.Check('temp=No grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=3 entries=0');
    end;

    [Test]
    procedure TempRec_VarPub_TempSub_Fresh()
    var
        R: Record "BVW Crm" temporary;
    begin
        Log.Take();
        Fixture.SeedSide();
        Fixture.Seed(R);
        R.FindFirst();
        Pub.RaiseVarTemp(R);
        Fixture.Check('temp=Yes grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=0 entries=0');
    end;

    [Test]
    procedure Conn_TempRec_VarPub_PlainSub_Fresh()
    var
        R: Record "BVW Crm" temporary;
    begin
        Log.Take();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.Seed(R);
        R.FindFirst();
        Pub.RaiseVarPlain(R);
        Fixture.Check('temp=No grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=0 entries=0');
    end;

    [Test]
    procedure Conn_StoredRec_VarPub_PlainSub_Fresh()
    var
        R: Record "BVW Crm";
    begin
        Log.Take();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.SeedStored();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Find();
        Pub.RaiseVarStored(R);
        Fixture.Check('temp=No grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=3 entries=0');
    end;
}

codeunit 51280 "BVW Group1 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Pub: Codeunit "BVW Pub";
        Log: Codeunit "BVW Log";
        Fixture: Codeunit "BVW Fixture";

    [Test]
    procedure TempRec_ByValuePub_TempSub_Group1()
    var
        R: Record "BVW Crm" temporary;
    begin
        Log.Take();
        Fixture.SeedSide();
        Fixture.Seed(R);
        R.FindFirst();
        R.FilterGroup(1);
        R.SetRange(Amount, 10, 20);
        R.FilterGroup(0);
        Pub.RaiseByValueTemp(R);
        R.FilterGroup(1);
        R.SetRange(Amount);
        R.FilterGroup(0);
        Fixture.Check('temp=Yes grp=0 f={} g1={Amount: 10..20} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=0 entries=0');
    end;

    [Test]
    procedure Conn_TempRec_ByValuePub_PlainSub_Group1()
    var
        R: Record "BVW Crm" temporary;
    begin
        Log.Take();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.Seed(R);
        R.FindFirst();
        R.FilterGroup(1);
        R.SetRange(Amount, 10, 20);
        R.FilterGroup(0);
        Pub.RaiseByValuePlain(R);
        R.FilterGroup(1);
        R.SetRange(Amount);
        R.FilterGroup(0);
        Fixture.Check('temp=No grp=0 f={} g1={Amount: 10..20} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=0 entries=0');
    end;

    [Test]
    procedure Conn_StoredRec_ByValuePub_PlainSub_Group1()
    var
        R: Record "BVW Crm";
    begin
        Log.Take();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.SeedStored();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Find();
        R.FilterGroup(1);
        R.SetRange(Amount, 10, 20);
        R.FilterGroup(0);
        Pub.RaiseByValueStored(R);
        R.FilterGroup(1);
        R.SetRange(Amount);
        R.FilterGroup(0);
        Fixture.Check('temp=No grp=0 f={} g1={Amount: 10..20} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=2 entries=0');
    end;

    [Test]
    procedure TempRec_VarPub_TempSub_Group1()
    var
        R: Record "BVW Crm" temporary;
    begin
        Log.Take();
        Fixture.SeedSide();
        Fixture.Seed(R);
        R.FindFirst();
        R.FilterGroup(1);
        R.SetRange(Amount, 10, 20);
        R.FilterGroup(0);
        Pub.RaiseVarTemp(R);
        R.FilterGroup(1);
        R.SetRange(Amount);
        R.FilterGroup(0);
        Fixture.Check('temp=Yes grp=0 f={} g1={Amount: 10..20} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=0 entries=0');
    end;

    [Test]
    procedure Conn_TempRec_VarPub_PlainSub_Group1()
    var
        R: Record "BVW Crm" temporary;
    begin
        Log.Take();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.Seed(R);
        R.FindFirst();
        R.FilterGroup(1);
        R.SetRange(Amount, 10, 20);
        R.FilterGroup(0);
        Pub.RaiseVarPlain(R);
        R.FilterGroup(1);
        R.SetRange(Amount);
        R.FilterGroup(0);
        Fixture.Check('temp=No grp=0 f={} g1={Amount: 10..20} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=0 entries=0');
    end;

    [Test]
    procedure Conn_StoredRec_VarPub_PlainSub_Group1()
    var
        R: Record "BVW Crm";
    begin
        Log.Take();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.SeedStored();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Find();
        R.FilterGroup(1);
        R.SetRange(Amount, 10, 20);
        R.FilterGroup(0);
        Pub.RaiseVarStored(R);
        R.FilterGroup(1);
        R.SetRange(Amount);
        R.FilterGroup(0);
        Fixture.Check('temp=No grp=0 f={} g1={Amount: 10..20} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=2 entries=0');
    end;
}

codeunit 51281 "BVW AutoCalc Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Pub: Codeunit "BVW Pub";
        Log: Codeunit "BVW Log";
        Fixture: Codeunit "BVW Fixture";

    [Test]
    procedure TempRec_ByValuePub_TempSub_AutoCalc()
    var
        R: Record "BVW Crm" temporary;
    begin
        Log.Take();
        Fixture.SeedSide();
        Fixture.Seed(R);
        R.FindFirst();
        R.SetAutoCalcFields(Entries);
        Pub.RaiseByValueTemp(R);
        Fixture.Check('temp=Yes grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=0 entries=0');
    end;

    [Test]
    procedure Conn_TempRec_ByValuePub_PlainSub_AutoCalc()
    var
        R: Record "BVW Crm" temporary;
    begin
        Log.Take();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.Seed(R);
        R.FindFirst();
        R.SetAutoCalcFields(Entries);
        Pub.RaiseByValuePlain(R);
        Fixture.Check('temp=No grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=0 entries=0');
    end;

    [Test]
    procedure Conn_StoredRec_ByValuePub_PlainSub_AutoCalc()
    var
        R: Record "BVW Crm";
    begin
        Log.Take();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.SeedStored();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Find();
        R.SetAutoCalcFields(Entries);
        Pub.RaiseByValueStored(R);
        Fixture.Check('temp=No grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=3 entries=0');
    end;

    [Test]
    procedure TempRec_VarPub_TempSub_AutoCalc()
    var
        R: Record "BVW Crm" temporary;
    begin
        Log.Take();
        Fixture.SeedSide();
        Fixture.Seed(R);
        R.FindFirst();
        R.SetAutoCalcFields(Entries);
        Pub.RaiseVarTemp(R);
        Fixture.Check('temp=Yes grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=0 entries=0');
    end;

    [Test]
    procedure Conn_TempRec_VarPub_PlainSub_AutoCalc()
    var
        R: Record "BVW Crm" temporary;
    begin
        Log.Take();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.Seed(R);
        R.FindFirst();
        R.SetAutoCalcFields(Entries);
        Pub.RaiseVarPlain(R);
        Fixture.Check('temp=No grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=0 entries=0');
    end;

    [Test]
    procedure Conn_StoredRec_VarPub_PlainSub_AutoCalc()
    var
        R: Record "BVW Crm";
    begin
        Log.Take();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.SeedStored();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Find();
        R.SetAutoCalcFields(Entries);
        Pub.RaiseVarStored(R);
        Fixture.Check('temp=No grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=3 entries=0');
    end;
}

codeunit 51282 "BVW Isolation Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Pub: Codeunit "BVW Pub";
        Log: Codeunit "BVW Log";
        Fixture: Codeunit "BVW Fixture";

    [Test]
    procedure TempRec_ByValuePub_TempSub_Isolation()
    var
        R: Record "BVW Crm" temporary;
    begin
        Log.Take();
        Fixture.SeedSide();
        Fixture.Seed(R);
        R.FindFirst();
        R.ReadIsolation := IsolationLevel::UpdLock;
        Pub.RaiseByValueTemp(R);
        Fixture.Check('temp=Yes grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=0 entries=0');
    end;

    [Test]
    procedure Conn_TempRec_ByValuePub_PlainSub_Isolation()
    var
        R: Record "BVW Crm" temporary;
    begin
        Log.Take();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.Seed(R);
        R.FindFirst();
        R.ReadIsolation := IsolationLevel::UpdLock;
        Pub.RaiseByValuePlain(R);
        Fixture.Check('temp=No grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=0 entries=0');
    end;

    [Test]
    procedure Conn_StoredRec_ByValuePub_PlainSub_Isolation()
    var
        R: Record "BVW Crm";
    begin
        Log.Take();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.SeedStored();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Find();
        R.ReadIsolation := IsolationLevel::UpdLock;
        Pub.RaiseByValueStored(R);
        Fixture.Check('temp=No grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=3 entries=0');
    end;

    [Test]
    procedure TempRec_VarPub_TempSub_Isolation()
    var
        R: Record "BVW Crm" temporary;
    begin
        Log.Take();
        Fixture.SeedSide();
        Fixture.Seed(R);
        R.FindFirst();
        R.ReadIsolation := IsolationLevel::UpdLock;
        Pub.RaiseVarTemp(R);
        Fixture.Check('temp=Yes grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=0 entries=0');
    end;

    [Test]
    procedure Conn_TempRec_VarPub_PlainSub_Isolation()
    var
        R: Record "BVW Crm" temporary;
    begin
        Log.Take();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.Seed(R);
        R.FindFirst();
        R.ReadIsolation := IsolationLevel::UpdLock;
        Pub.RaiseVarPlain(R);
        Fixture.Check('temp=No grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=0 entries=0');
    end;

    [Test]
    procedure Conn_StoredRec_VarPub_PlainSub_Isolation()
    var
        R: Record "BVW Crm";
    begin
        Log.Take();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.SeedStored();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Find();
        R.ReadIsolation := IsolationLevel::UpdLock;
        Pub.RaiseVarStored(R);
        Fixture.Check('temp=No grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=3 entries=0');
    end;
}

codeunit 51283 "BVW PageLink Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Pub: Codeunit "BVW Pub";
        Log: Codeunit "BVW Log";
        Fixture: Codeunit "BVW Fixture";

    [Test]
    procedure TempRec_ByValuePub_TempSub_PageLink()
    var
        Card: TestPage "BVW Card";
    begin
        Log.Take();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.SeedStored();
        Fixture.OpenCard(Card);
        Card.Temp.RaiseByValueTemp.Invoke();
        Fixture.Check('temp=Yes grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=0 entries=0');
    end;

    [Test]
    procedure Conn_TempRec_ByValuePub_PlainSub_PageLink()
    var
        Card: TestPage "BVW Card";
    begin
        Log.Take();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.SeedStored();
        Fixture.OpenCard(Card);
        Card.Temp.RaiseByValuePlain.Invoke();
        Fixture.Check('temp=No grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=3 entries=0');
    end;

    [Test]
    procedure Conn_StoredRec_ByValuePub_PlainSub_PageLink()
    var
        Card: TestPage "BVW Card";
    begin
        Log.Take();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.SeedStored();
        Fixture.OpenCard(Card);
        Card.Stored.RaiseByValueStored.Invoke();
        Fixture.Check('temp=No grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=3 entries=0');
    end;

    [Test]
    procedure TempRec_VarPub_TempSub_PageLink()
    var
        Card: TestPage "BVW Card";
    begin
        Log.Take();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.SeedStored();
        Fixture.OpenCard(Card);
        Card.Temp.RaiseVarTemp.Invoke();
        Fixture.Check('temp=Yes grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=0 entries=0');
    end;

    [Test]
    procedure Conn_TempRec_VarPub_PlainSub_PageLink()
    var
        Card: TestPage "BVW Card";
    begin
        Log.Take();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.SeedStored();
        Fixture.OpenCard(Card);
        Card.Temp.RaiseVarPlain.Invoke();
        Fixture.Check('temp=No grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=3 entries=0');
    end;

    [Test]
    procedure Conn_StoredRec_VarPub_PlainSub_PageLink()
    var
        Card: TestPage "BVW Card";
    begin
        Log.Take();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.SeedStored();
        Fixture.OpenCard(Card);
        Card.Stored.RaiseVarStored.Invoke();
        Fixture.Check('temp=No grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=3 entries=0');
    end;
}

codeunit 51284 "BVW Company Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Pub: Codeunit "BVW Pub";
        Log: Codeunit "BVW Log";
        Fixture: Codeunit "BVW Fixture";

    [Test]
    procedure TempRec_ByValuePub_TempSub_Company()
    var
        R: Record "BVW Crm" temporary;
    begin
        Log.Take();
        Fixture.OpenOtherCompany();
        Fixture.SeedSide();
        Fixture.Seed(R);
        R.FindFirst();
        R.ChangeCompany('BVW OTHER');
        Pub.RaiseByValueTemp(R);
        Fixture.Check('temp=Yes grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=0 entries=0');
    end;

    [Test]
    procedure Conn_TempRec_ByValuePub_PlainSub_Company()
    var
        R: Record "BVW Crm" temporary;
    begin
        Log.Take();
        Fixture.OpenOtherCompany();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.Seed(R);
        R.FindFirst();
        R.ChangeCompany('BVW OTHER');
        Pub.RaiseByValuePlain(R);
        Fixture.Check('temp=No grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=0 entries=0');
    end;

    [Test]
    procedure Conn_StoredRec_ByValuePub_PlainSub_Company()
    var
        R: Record "BVW Crm";
    begin
        Log.Take();
        Fixture.OpenOtherCompany();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.SeedStored();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Find();
        R.ChangeCompany('BVW OTHER');
        Pub.RaiseByValueStored(R);
        Fixture.Check('temp=No grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=3 entries=0');
    end;

    [Test]
    procedure TempRec_VarPub_TempSub_Company()
    var
        R: Record "BVW Crm" temporary;
    begin
        Log.Take();
        Fixture.OpenOtherCompany();
        Fixture.SeedSide();
        Fixture.Seed(R);
        R.FindFirst();
        R.ChangeCompany('BVW OTHER');
        Pub.RaiseVarTemp(R);
        Fixture.Check('temp=Yes grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=0 entries=0');
    end;

    [Test]
    procedure Conn_TempRec_VarPub_PlainSub_Company()
    var
        R: Record "BVW Crm" temporary;
    begin
        Log.Take();
        Fixture.OpenOtherCompany();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.Seed(R);
        R.FindFirst();
        R.ChangeCompany('BVW OTHER');
        Pub.RaiseVarPlain(R);
        Fixture.Check('temp=No grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=0 entries=0');
    end;

    [Test]
    procedure Conn_StoredRec_VarPub_PlainSub_Company()
    var
        R: Record "BVW Crm";
    begin
        Log.Take();
        Fixture.OpenOtherCompany();
        Fixture.Connect();
        Fixture.SeedSide();
        Fixture.SeedStored();
        Evaluate(R.Id, '{00000000-0000-0000-0000-000000000001}');
        R.Find();
        R.ChangeCompany('BVW OTHER');
        Pub.RaiseVarStored(R);
        Fixture.Check('temp=No grp=0 f={} g1={} g2={} g4={} key=Id asc=Yes view=VERSION(1) SORTING(Field1) co=session iso=Default count=3 entries=0');
    end;
}

