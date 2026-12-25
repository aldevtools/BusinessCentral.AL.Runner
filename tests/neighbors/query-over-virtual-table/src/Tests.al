table 78700 "QVT Own"
{
    fields { field(1; Id; Integer) { } field(2; Name; Code[10]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

query 78701 "QVT Virtual"
{
    elements { dataitem(D; Integer) { DataItemTableFilter = Number = filter(1 .. 3); column(No; Number) { } column(Twice; Number) { } } }
}

query 78702 "QVT Field"
{
    elements { dataitem(D; Field) { column(TableNo; TableNo) { } column(No; "No.") { } } }
}

query 78703 "QVT Stored"
{
    elements { dataitem(D; "Active Session") { column(SessionId; "Session ID") { } } }
}

query 78704 "QVT Own Trigger"
{
    elements { dataitem(D; "QVT Own") { column(Id; Id) { } column(Name; Name) { } } }

    trigger OnBeforeOpen()
    begin
        CurrQuery.SetRange(Id, 2);
    end;
}

query 78705 "QVT Own Plain"
{
    elements { dataitem(D; "QVT Own") { column(Id; Id) { } column(Name; Name) { } } }
}

query 78706 "QVT Own Fails"
{
    elements { dataitem(D; "QVT Own") { column(Id; Id) { } column(Name; Name) { } } }

    trigger OnBeforeOpen()
    begin
        Error('boom');
    end;
}

query 78707 "QVT Virtual Fails"
{
    elements { dataitem(D; Integer) { DataItemTableFilter = Number = filter(1 .. 3); column(No; Number) { } } }

    trigger OnBeforeOpen()
    begin
        Error('boom');
    end;
}

query 78708 "QVT Joined"
{
    elements
    {
        dataitem(D; "QVT Own")
        {
            column(Id; Id) { }
            dataitem(I; Integer)
            {
                DataItemLink = Number = D.Id;
                DataItemTableFilter = Number = filter(1 .. 3);
                column(No; Number) { }
            }
        }
    }
}

codeunit 78709 "QVT Switch"
{
    SingleInstance = true;

    var
        Filters: Boolean;
        Fails: Boolean;
        Seen: Text;

    procedure Put(Value: Text)
    begin
        Seen := Value;
    end;

    procedure Get(): Text
    begin
        exit(Seen);
    end;

    procedure Set(NewFilters: Boolean; NewFails: Boolean)
    begin
        Filters := NewFilters;
        Fails := NewFails;
    end;

    procedure Filtering(): Boolean
    begin
        exit(Filters);
    end;

    procedure Failing(): Boolean
    begin
        exit(Fails);
    end;
}

table 78711 "QVT Log"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

query 78711 "QVT Switch Query"
{
    elements { dataitem(D; "QVT Own") { column(Id; Id) { } column(Name; Name) { } } }

    trigger OnBeforeOpen()
    var
        Switch: Codeunit "QVT Switch";
    begin
        if Switch.Filtering() then
            CurrQuery.SetRange(Id, 2, 3);
        if Switch.Failing() then
            Error('boom');
    end;
}

query 78712 "QVT Field Count"
{
    elements { dataitem(D; Field) { column(TableNo; TableNo) { } column(Cnt) { Method = Count; } } }
}

query 78713 "QVT Writes"
{
    elements { dataitem(D; "QVT Own") { column(Id; Id) { } } }

    trigger OnBeforeOpen()
    var
        Log: Record "QVT Log";
    begin
        Log.Id := 1;
        Log.Insert();
        Error('boom');
    end;
}

query 78714 "QVT Top Trigger"
{
    elements { dataitem(D; "QVT Own") { column(Id; Id) { } } }

    trigger OnBeforeOpen()
    begin
        CurrQuery.TopNumberOfRows(1);
    end;
}

query 78715 "QVT All Objects"
{
    elements { dataitem(D; AllObj) { column(Id; "Object ID") { } } }
}

codeunit 78710 "QVT Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Virtual: Label 'A query cannot be based on a virtual table. Please contact your system administrator.', Locked = true;

    local procedure Start()
    var
        Own: Record "QVT Own";
    begin
        Own.DeleteAll();
        Own.Id := 1;
        Own.Name := 'ONE';
        Own.Insert();
        Own.Id := 2;
        Own.Name := 'TWO';
        Own.Insert();
        Commit();
        ClearLastError();
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('actual [%1] expected [%2]', Actual, Expected);
    end;

    [Test]
    procedure Open_Integer()
    var
        Q: Query "QVT Virtual";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        asserterror Q.Open();
        Check(GetLastErrorText(), Virtual);
    end;

    [Test]
    procedure Open_Field()
    var
        Q: Query "QVT Field";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        asserterror Q.Open();
        Check(GetLastErrorText(), Virtual);
    end;

    [Test]
    procedure Open_Joined()
    var
        Q: Query "QVT Joined";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        asserterror Q.Open();
        Check(GetLastErrorText(), Virtual);
    end;

    [Test]
    procedure Open_Integer_ResultUsed()
    var
        Q: Query "QVT Virtual";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        asserterror if Q.Open() then;
        Check(GetLastErrorText(), Virtual);
    end;

    [Test]
    procedure Open_StoredPlatformTable()
    var
        Q: Query "QVT Stored";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        Q.Open();
    end;

    [Test]
    procedure Open_AllObj()
    var
        Q: Query "QVT All Objects";
    begin
        Start();
        asserterror Q.Open();
        Check(GetLastErrorText(), Virtual);
    end;

    [Test]
    procedure Open_OwnTable()
    var
        Q: Query "QVT Own Plain";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        Q.Open();
        Q.Read();
        Check(Format(Q.Id), '1');
    end;

    [Test]
    procedure Save_Virtual_Xml_Used()
    var
        Q: Query "QVT Virtual";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        Check(Format(Q.SaveAsXml(Out)), Format(false));
        Check(GetLastErrorText(), Virtual);
    end;

    [Test]
    procedure Save_Virtual_Xml_Dropped()
    var
        Q: Query "QVT Virtual";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        asserterror Q.SaveAsXml(Out);
        Check(GetLastErrorText(), Virtual);
    end;

    [Test]
    procedure Save_Virtual_Csv_Used()
    var
        Q: Query "QVT Virtual";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        Check(Format(Q.SaveAsCsv(Out)), Format(false));
        Check(GetLastErrorText(), Virtual);
    end;

    [Test]
    procedure Save_Virtual_Csv_Dropped()
    var
        Q: Query "QVT Virtual";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        asserterror Q.SaveAsCsv(Out);
        Check(GetLastErrorText(), Virtual);
    end;

    [Test]
    procedure Save_Virtual_Json_Used()
    var
        Q: Query "QVT Virtual";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        Check(Format(Q.SaveAsJson(Out)), Format(false));
        Check(GetLastErrorText(), Virtual);
    end;

    [Test]
    procedure Save_Virtual_Json_Dropped()
    var
        Q: Query "QVT Virtual";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        asserterror Q.SaveAsJson(Out);
        Check(GetLastErrorText(), Virtual);
    end;

    [Test]
    procedure Save_Virtual_StaticXml_Used()
    var
        Q: Query "QVT Virtual";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        Check(Format(Query.SaveAsXml(Query::"QVT Virtual", Out)), Format(false));
        Check(GetLastErrorText(), Virtual);
    end;

    [Test]
    procedure Save_Virtual_StaticXml_Dropped()
    var
        Q: Query "QVT Virtual";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        asserterror Query.SaveAsXml(Query::"QVT Virtual", Out);
        Check(GetLastErrorText(), Virtual);
    end;

    [Test]
    procedure Save_Virtual_StaticCsv_Used()
    var
        Q: Query "QVT Virtual";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        Check(Format(Query.SaveAsCsv(Query::"QVT Virtual", Out)), Format(false));
        Check(GetLastErrorText(), Virtual);
    end;

    [Test]
    procedure Save_Virtual_StaticCsv_Dropped()
    var
        Q: Query "QVT Virtual";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        asserterror Query.SaveAsCsv(Query::"QVT Virtual", Out);
        Check(GetLastErrorText(), Virtual);
    end;

    [Test]
    procedure Save_Virtual_Csv_HeaderOnly()
    var
        Q: Query "QVT Virtual";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        if Q.SaveAsCsv(Out) then;
        TempBlob.Content.CreateInStream(Ins);
        Ins.ReadText(Line);
        Check(Line, 'No,Twice');
        Check(Format(TempBlob.Content.Length), '10');
    end;

    [Test]
    procedure Save_Virtual_Json_Bracket()
    var
        Q: Query "QVT Virtual";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        if Q.SaveAsJson(Out) then;
        Check(Format(TempBlob.Content.Length), '1');
    end;

    [Test]
    procedure Save_Virtual_Csv_Format0()
    var
        Q: Query "QVT Virtual";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        Check(Format(Q.SaveAsCsv(Out, 0, '')), Format(false));
    end;

    [Test]
    procedure Save_OwnTrigger_Csv()
    var
        Q: Query "QVT Own Trigger";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        Q.SaveAsCsv(Out);
        TempBlob.Content.CreateInStream(Ins);
        Ins.ReadText(Line);
        Ins.ReadText(Line);
        Check(Line, '2,TWO');
    end;

    [Test]
    procedure Save_OwnTrigger_StaticCsv()
    var
        Q: Query "QVT Own Trigger";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        Query.SaveAsCsv(Query::"QVT Own Trigger", Out);
        TempBlob.Content.CreateInStream(Ins);
        Ins.ReadText(Line);
        Ins.ReadText(Line);
        Check(Line, '2,TWO');
    end;

    [Test]
    procedure Save_OwnPlain_Csv()
    var
        Q: Query "QVT Own Plain";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        Q.SaveAsCsv(Out);
        Check(Format(TempBlob.Content.Length), '23');
    end;

    [Test]
    procedure Save_OwnFails_Dropped()
    var
        Q: Query "QVT Own Fails";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        asserterror Q.SaveAsCsv(Out);
        Check(GetLastErrorText(), 'boom');
    end;

    [Test]
    procedure Save_OwnFails_Used()
    var
        Q: Query "QVT Own Fails";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        Check(Format(Q.SaveAsCsv(Out)), Format(false));
        Check(GetLastErrorText(), 'boom');
        Check(Format(TempBlob.Content.Length), '9');
    end;

    [Test]
    procedure Save_VirtualFails_Dropped()
    var
        Q: Query "QVT Virtual Fails";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        asserterror Q.SaveAsCsv(Out);
        Check(GetLastErrorText(), 'boom');
    end;

    [Test]
    procedure OpenSave_Plain_ReadAnswersNo()
    var
        Q: Query "QVT Own Plain";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        Q.Open();
        Check(Format(Q.Read()), Format(true));
        Q.SaveAsCsv(Out);
        Check(Format(Q.Read()), Format(false));
    end;

    [Test]
    procedure OpenSave_Plain_ColumnHasNoRow()
    var
        Q: Query "QVT Own Plain";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        Q.Open();
        Q.Read();
        Q.SaveAsCsv(Out);
        asserterror Error(Format(Q.Id));
        Check(GetLastErrorText(), 'You have not yet retrieved a data row for this query. The value for column ''Id'' can only be accessed after a row is retrieved with a call to the READ function.');
    end;

    [Test]
    procedure OpenSave_Trigger_ReadRaisesChanged()
    var
        Q: Query "QVT Own Trigger";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        Q.Open();
        Q.Read();
        Q.SaveAsCsv(Out);
        asserterror Q.Read();
        Check(CopyStr(GetLastErrorText(), 1, 60), CopyStr('The READ function is called on a query after query metadata has been changed', 1, 60));
    end;

    [Test]
    procedure OpenSave_StaticSave_KeepsOpenRows()
    var
        Q: Query "QVT Own Plain";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        Q.Open();
        Q.Read();
        Query.SaveAsCsv(Query::"QVT Own Plain", Out);
        Check(Format(Q.Read()), Format(true));
        Check(Format(Q.Id), '2');
    end;

    [Test]
    procedure OpenSave_Plain_OpenAgainReads()
    var
        Q: Query "QVT Own Plain";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        Q.Open();
        Q.Read();
        Q.SaveAsCsv(Out);
        Q.Open();
        Q.Read();
        Check(Format(Q.Id), '1');
    end;

    [Test]
    procedure Save_Field_Xml_Dropped()
    var
        Q: Query "QVT Field";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Ins: InStream;
        Line: Text;
    begin
        Start();
        TempBlob.Content.CreateOutStream(Out);
        asserterror Q.SaveAsXml(Out);
        Check(GetLastErrorText(), Virtual);
    end;
}

codeunit 78715 "QVT State Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Virtual: Label 'A query cannot be based on a virtual table. Please contact your system administrator.', Locked = true;

    local procedure Start()
    var
        Own: Record "QVT Own";
    begin
        Own.DeleteAll();
        Own.Id := 1;
        Own.Name := 'ONE';
        Own.Insert();
        Own.Id := 2;
        Own.Name := 'TWO';
        Own.Insert();
        Commit();
        ClearLastError();
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('actual [%1] expected [%2]', Actual, Expected);
    end;

    local procedure CheckChanged()
    begin
        Check(CopyStr(GetLastErrorText(), 1, 73), 'The READ function is called on a query after query metadata has been chan');
    end;

    local procedure CheckNoRow()
    begin
        if StrPos(GetLastErrorText(), 'not yet retrieved') = 0 then
            Error('actual [%1]', GetLastErrorText());
    end;

    [Test]
    procedure Change_Close_Open_Read()
    var
        Q: Query "QVT Switch Query";
        Switch: Codeunit "QVT Switch";
        TempBlob: Record "Tenant Media" temporary;
        Log: Record "QVT Log";
        Own: Record "QVT Own";
        Out: OutStream;
        Value: Integer;
        Result: Boolean;
    begin
        Start();
        Own.Id := 3;
        Own.Name := 'THREE';
        Own.Insert();
        Log.DeleteAll();
        Commit();
        Switch.Set(false, false);
        TempBlob.Content.CreateOutStream(Out);
        Q.Open();
        Q.Read();
        Q.SetRange(Id, 3);
        Q.Close();
        Q.Open();
        Check(Format(Q.Read()), Format(true));
        Check(Format(Q.Id), '3');
    end;

    [Test]
    procedure Change_Clear_Read()
    var
        Q: Query "QVT Switch Query";
        Switch: Codeunit "QVT Switch";
        TempBlob: Record "Tenant Media" temporary;
        Log: Record "QVT Log";
        Own: Record "QVT Own";
        Out: OutStream;
        Value: Integer;
        Result: Boolean;
    begin
        Start();
        Own.Id := 3;
        Own.Name := 'THREE';
        Own.Insert();
        Log.DeleteAll();
        Commit();
        Switch.Set(false, false);
        TempBlob.Content.CreateOutStream(Out);
        Q.Open();
        Q.Read();
        Q.SetRange(Id, 3);
        Clear(Q);
        Result := Q.Read();
        Check(Format(Result), Format(false));
    end;

    [Test]
    procedure Change_NeverOpened_Read()
    var
        Q: Query "QVT Switch Query";
        Switch: Codeunit "QVT Switch";
        TempBlob: Record "Tenant Media" temporary;
        Log: Record "QVT Log";
        Own: Record "QVT Own";
        Out: OutStream;
        Value: Integer;
        Result: Boolean;
    begin
        Start();
        Own.Id := 3;
        Own.Name := 'THREE';
        Own.Insert();
        Log.DeleteAll();
        Commit();
        Switch.Set(false, false);
        TempBlob.Content.CreateOutStream(Out);
        Q.SetRange(Id, 3);
        Result := Q.Read();
        Check(Format(Result), Format(false));
    end;

    [Test]
    procedure Change_AfterClose_Read()
    var
        Q: Query "QVT Switch Query";
        Switch: Codeunit "QVT Switch";
        TempBlob: Record "Tenant Media" temporary;
        Log: Record "QVT Log";
        Own: Record "QVT Own";
        Out: OutStream;
        Value: Integer;
        Result: Boolean;
    begin
        Start();
        Own.Id := 3;
        Own.Name := 'THREE';
        Own.Insert();
        Log.DeleteAll();
        Commit();
        Switch.Set(false, false);
        TempBlob.Content.CreateOutStream(Out);
        Q.Open();
        Q.Close();
        Q.SetRange(Id, 3);
        Result := Q.Read();
        Check(Format(Result), Format(false));
    end;

    [Test]
    procedure Change_None_Close_Read()
    var
        Q: Query "QVT Switch Query";
        Switch: Codeunit "QVT Switch";
        TempBlob: Record "Tenant Media" temporary;
        Log: Record "QVT Log";
        Own: Record "QVT Own";
        Out: OutStream;
        Value: Integer;
        Result: Boolean;
    begin
        Start();
        Own.Id := 3;
        Own.Name := 'THREE';
        Own.Insert();
        Log.DeleteAll();
        Commit();
        Switch.Set(false, false);
        TempBlob.Content.CreateOutStream(Out);
        Q.Open();
        Q.Read();
        Q.Close();
        Result := Q.Read();
        Check(Format(Result), Format(false));
    end;

    [Test]
    procedure Format0_Used_RowsGoOn()
    var
        Q: Query "QVT Switch Query";
        Switch: Codeunit "QVT Switch";
        TempBlob: Record "Tenant Media" temporary;
        Log: Record "QVT Log";
        Own: Record "QVT Own";
        Out: OutStream;
        Value: Integer;
        Result: Boolean;
    begin
        Start();
        Own.Id := 3;
        Own.Name := 'THREE';
        Own.Insert();
        Log.DeleteAll();
        Commit();
        Switch.Set(false, false);
        TempBlob.Content.CreateOutStream(Out);
        Q.Open();
        Q.Read();
        Check(Format(Q.SaveAsCsv(Out, 0, '')), Format(false));
        Check(Format(Q.Read()), Format(true));
        Check(Format(Q.Id), '2');
    end;

    [Test]
    procedure TopInTrigger_Open_Read()
    var
        Q: Query "QVT Top Trigger";
        Switch: Codeunit "QVT Switch";
        TempBlob: Record "Tenant Media" temporary;
        Log: Record "QVT Log";
        Own: Record "QVT Own";
        Out: OutStream;
        Value: Integer;
        Result: Boolean;
    begin
        Start();
        Own.Id := 3;
        Own.Name := 'THREE';
        Own.Insert();
        Log.DeleteAll();
        Commit();
        Switch.Set(false, false);
        TempBlob.Content.CreateOutStream(Out);
        Q.Open();
        Q.Read();
        Result := Q.Read();
        Check(Format(Result), Format(false));
    end;

    [Test]
    procedure Change_Range_Close_Read()
    var
        Q: Query "QVT Switch Query";
        Switch: Codeunit "QVT Switch";
        TempBlob: Record "Tenant Media" temporary;
        Log: Record "QVT Log";
        Own: Record "QVT Own";
        Out: OutStream;
        Value: Integer;
        Result: Boolean;
    begin
        Start();
        Own.Id := 3;
        Own.Name := 'THREE';
        Own.Insert();
        Log.DeleteAll();
        Commit();
        Switch.Set(false, false);
        TempBlob.Content.CreateOutStream(Out);
        Q.Open();
        Q.Read();
        Q.SetRange(Id, 3);
        Q.Close();
        asserterror Q.Read();
        CheckChanged();
        asserterror Q.Read();
        CheckChanged();
    end;

    [Test]
    procedure Change_Filter_Unread_Close_Read()
    var
        Q: Query "QVT Switch Query";
        Switch: Codeunit "QVT Switch";
        TempBlob: Record "Tenant Media" temporary;
        Log: Record "QVT Log";
        Own: Record "QVT Own";
        Out: OutStream;
        Value: Integer;
        Result: Boolean;
    begin
        Start();
        Own.Id := 3;
        Own.Name := 'THREE';
        Own.Insert();
        Log.DeleteAll();
        Commit();
        Switch.Set(false, false);
        TempBlob.Content.CreateOutStream(Out);
        Q.Open();
        Q.SetFilter(Id, '3');
        Q.Close();
        asserterror Q.Read();
        CheckChanged();
    end;

    [Test]
    procedure Change_Top_Close_Close_Read()
    var
        Q: Query "QVT Switch Query";
        Switch: Codeunit "QVT Switch";
        TempBlob: Record "Tenant Media" temporary;
        Log: Record "QVT Log";
        Own: Record "QVT Own";
        Out: OutStream;
        Value: Integer;
        Result: Boolean;
    begin
        Start();
        Own.Id := 3;
        Own.Name := 'THREE';
        Own.Insert();
        Log.DeleteAll();
        Commit();
        Switch.Set(false, false);
        TempBlob.Content.CreateOutStream(Out);
        Q.Open();
        Q.Read();
        Q.TopNumberOfRows(1);
        Q.Close();
        Q.Close();
        asserterror Q.Read();
        CheckChanged();
    end;

    [Test]
    procedure Change_Read_Column()
    var
        Q: Query "QVT Switch Query";
        Switch: Codeunit "QVT Switch";
        TempBlob: Record "Tenant Media" temporary;
        Log: Record "QVT Log";
        Own: Record "QVT Own";
        Out: OutStream;
        Value: Integer;
        Result: Boolean;
    begin
        Start();
        Own.Id := 3;
        Own.Name := 'THREE';
        Own.Insert();
        Log.DeleteAll();
        Commit();
        Switch.Set(false, false);
        TempBlob.Content.CreateOutStream(Out);
        Q.Open();
        Q.Read();
        Q.SetRange(Id, 3);
        asserterror Q.Read();
        CheckChanged();
        asserterror Value := Q.Id;
        CheckNoRow();
    end;

    [Test]
    procedure Change_SaveTrigger_Close_Read()
    var
        Q: Query "QVT Switch Query";
        Switch: Codeunit "QVT Switch";
        TempBlob: Record "Tenant Media" temporary;
        Log: Record "QVT Log";
        Own: Record "QVT Own";
        Out: OutStream;
        Value: Integer;
        Result: Boolean;
    begin
        Start();
        Own.Id := 3;
        Own.Name := 'THREE';
        Own.Insert();
        Log.DeleteAll();
        Commit();
        Switch.Set(false, false);
        TempBlob.Content.CreateOutStream(Out);
        Q.Open();
        Q.Read();
        Switch.Set(true, false);
        Q.SaveAsCsv(Out);
        Q.Close();
        asserterror Q.Read();
        CheckChanged();
        asserterror Q.Read();
        CheckChanged();
    end;

    [Test]
    procedure Failed_Used_RowsGoOn()
    var
        Q: Query "QVT Switch Query";
        Switch: Codeunit "QVT Switch";
        TempBlob: Record "Tenant Media" temporary;
        Log: Record "QVT Log";
        Own: Record "QVT Own";
        Out: OutStream;
        Value: Integer;
        Result: Boolean;
    begin
        Start();
        Own.Id := 3;
        Own.Name := 'THREE';
        Own.Insert();
        Log.DeleteAll();
        Commit();
        Switch.Set(false, false);
        TempBlob.Content.CreateOutStream(Out);
        Q.Open();
        Q.Read();
        Switch.Set(false, true);
        Check(Format(Q.SaveAsCsv(Out)), Format(false));
        Check(Format(Q.Read()), Format(true));
        Check(Format(Q.Id), '2');
    end;

    [Test]
    procedure Failed_Asserted_RowsGoOn()
    var
        Q: Query "QVT Switch Query";
        Switch: Codeunit "QVT Switch";
        TempBlob: Record "Tenant Media" temporary;
        Log: Record "QVT Log";
        Own: Record "QVT Own";
        Out: OutStream;
        Value: Integer;
        Result: Boolean;
    begin
        Start();
        Own.Id := 3;
        Own.Name := 'THREE';
        Own.Insert();
        Log.DeleteAll();
        Commit();
        Switch.Set(false, false);
        TempBlob.Content.CreateOutStream(Out);
        Q.Open();
        Q.Read();
        Switch.Set(false, true);
        asserterror Q.SaveAsCsv(Out);
        Check(Format(Q.Read()), Format(true));
        Check(Format(Q.Id), '2');
    end;

    [Test]
    procedure Failed_Filtered_ReadRaises()
    var
        Q: Query "QVT Switch Query";
        Switch: Codeunit "QVT Switch";
        TempBlob: Record "Tenant Media" temporary;
        Log: Record "QVT Log";
        Own: Record "QVT Own";
        Out: OutStream;
        Value: Integer;
        Result: Boolean;
    begin
        Start();
        Own.Id := 3;
        Own.Name := 'THREE';
        Own.Insert();
        Log.DeleteAll();
        Commit();
        Switch.Set(false, false);
        TempBlob.Content.CreateOutStream(Out);
        Q.Open();
        Q.Read();
        Switch.Set(true, true);
        Check(Format(Q.SaveAsCsv(Out)), Format(false));
        asserterror Q.Read();
        CheckChanged();
    end;

    [Test]
    procedure Format0_Dropped_Error()
    var
        Q: Query "QVT Switch Query";
        Switch: Codeunit "QVT Switch";
        TempBlob: Record "Tenant Media" temporary;
        Log: Record "QVT Log";
        Own: Record "QVT Own";
        Out: OutStream;
        Value: Integer;
        Result: Boolean;
    begin
        Start();
        Own.Id := 3;
        Own.Name := 'THREE';
        Own.Insert();
        Log.DeleteAll();
        Commit();
        Switch.Set(false, false);
        TempBlob.Content.CreateOutStream(Out);
        Q.Open();
        Q.Read();
        asserterror Q.SaveAsCsv(Out, 0, '');
        Check(GetLastErrorText(), 'The query output cannot be saved. The following error occurred: Missing or invalid argument: Positions');
        Check(Format(Q.Read()), Format(true));
        Check(Format(Q.Id), '2');
    end;

    [Test]
    procedure Writes_Used_Stay()
    var
        Q: Query "QVT Writes";
        Switch: Codeunit "QVT Switch";
        TempBlob: Record "Tenant Media" temporary;
        Log: Record "QVT Log";
        Own: Record "QVT Own";
        Out: OutStream;
        Value: Integer;
        Result: Boolean;
    begin
        Start();
        Own.Id := 3;
        Own.Name := 'THREE';
        Own.Insert();
        Log.DeleteAll();
        Commit();
        Switch.Set(false, false);
        TempBlob.Content.CreateOutStream(Out);
        Check(Format(Q.SaveAsCsv(Out)), Format(false));
        Check(Format(Log.Count()), '1');
    end;

    [Test]
    procedure Writes_Asserted_RollBack()
    var
        Q: Query "QVT Writes";
        Switch: Codeunit "QVT Switch";
        TempBlob: Record "Tenant Media" temporary;
        Log: Record "QVT Log";
        Own: Record "QVT Own";
        Out: OutStream;
        Value: Integer;
        Result: Boolean;
    begin
        Start();
        Own.Id := 3;
        Own.Name := 'THREE';
        Own.Insert();
        Log.DeleteAll();
        Commit();
        Switch.Set(false, false);
        TempBlob.Content.CreateOutStream(Out);
        asserterror Q.SaveAsCsv(Out);
        Check(Format(Log.Count()), '0');
    end;

    [Test]
    procedure Field_CountColumn_Open()
    var
        Q: Query "QVT Field Count";
        Switch: Codeunit "QVT Switch";
        TempBlob: Record "Tenant Media" temporary;
        Log: Record "QVT Log";
        Own: Record "QVT Own";
        Out: OutStream;
        Value: Integer;
        Result: Boolean;
    begin
        Start();
        Own.Id := 3;
        Own.Name := 'THREE';
        Own.Insert();
        Log.DeleteAll();
        Commit();
        Switch.Set(false, false);
        TempBlob.Content.CreateOutStream(Out);
        asserterror Q.Open();
        Check(GetLastErrorText(), Virtual);
    end;

    [Test]
    procedure Field_TopCall_Open()
    var
        Q: Query "QVT Field";
        Switch: Codeunit "QVT Switch";
        TempBlob: Record "Tenant Media" temporary;
        Log: Record "QVT Log";
        Own: Record "QVT Own";
        Out: OutStream;
        Value: Integer;
        Result: Boolean;
    begin
        Start();
        Own.Id := 3;
        Own.Name := 'THREE';
        Own.Insert();
        Log.DeleteAll();
        Commit();
        Switch.Set(false, false);
        TempBlob.Content.CreateOutStream(Out);
        Q.TopNumberOfRows(1);
        asserterror Q.Open();
        Check(GetLastErrorText(), Virtual);
    end;
}

query 78716 "QVT Column Trigger"
{
    elements { dataitem(D; "QVT Own") { column(Id; Id) { } column(Name; Name) { } } }

    trigger OnBeforeOpen()
    var
        Switch: Codeunit "QVT Switch";
    begin
        if Switch.Filtering() then
            Switch.Put(Format(CurrQuery.Id) + '[' + CurrQuery.Name + ']');
    end;
}

query 78717 "QVT Field Ordered"
{
    OrderBy = ascending(TableNo);
    elements { dataitem(D; Field) { column(TableNo; TableNo) { } } }
}

codeunit 78716 "QVT Column Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Start()
    var
        Own: Record "QVT Own";
        Switch: Codeunit "QVT Switch";
    begin
        Own.DeleteAll();
        Own.Id := 1;
        Own.Name := 'ONE';
        Own.Insert();
        Own.Id := 2;
        Own.Name := '';
        Own.Insert();
        Commit();
        Switch.Set(false, false);
        Switch.Put('no run');
        ClearLastError();
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('actual [%1] expected [%2]', Actual, Expected);
    end;

    local procedure Arm()
    var
        Switch: Codeunit "QVT Switch";
    begin
        Switch.Set(true, false);
    end;

    local procedure SaveReads(var Q: Query "QVT Column Trigger"; Expected: Text)
    var
        Switch: Codeunit "QVT Switch";
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
    begin
        Arm();
        TempBlob.Content.CreateOutStream(Out);
        Q.SaveAsCsv(Out);
        Check(Switch.Get(), Expected);
    end;

    local procedure SaveRaisesIllegal(var Q: Query "QVT Column Trigger")
    var
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
    begin
        Arm();
        TempBlob.Content.CreateOutStream(Out);
        asserterror Q.SaveAsCsv(Out);
        Check(GetLastErrorCode(), 'QueryIllegalCallInTrigger');
    end;

    [Test]
    procedure Column_Save_OpenRow()
    var
        Q: Query "QVT Column Trigger";
    begin
        Start();
        Q.Open();
        Q.Read();
        SaveReads(Q, '1[ONE]');
    end;

    [Test]
    procedure Column_Save_DefaultValueRow()
    var
        Q: Query "QVT Column Trigger";
    begin
        Start();
        Q.Open();
        Q.Read();
        Q.Read();
        SaveReads(Q, '2[]');
    end;

    [Test]
    procedure Column_Save_NotOpen()
    var
        Q: Query "QVT Column Trigger";
    begin
        Start();
        SaveRaisesIllegal(Q);
    end;

    [Test]
    procedure Column_Save_BeforeFirstRead()
    var
        Q: Query "QVT Column Trigger";
    begin
        Start();
        Q.Open();
        SaveRaisesIllegal(Q);
    end;

    [Test]
    procedure Column_Save_AfterLastRow()
    var
        Q: Query "QVT Column Trigger";
    begin
        Start();
        Q.Open();
        while Q.Read() do;
        SaveRaisesIllegal(Q);
    end;

    [Test]
    procedure Column_Save_Closed()
    var
        Q: Query "QVT Column Trigger";
    begin
        Start();
        Q.Open();
        Q.Read();
        Q.Close();
        SaveRaisesIllegal(Q);
    end;

    [Test]
    procedure Column_Open()
    var
        Q: Query "QVT Column Trigger";
    begin
        Start();
        Arm();
        asserterror Q.Open();
        Check(GetLastErrorCode(), 'QueryIllegalCallInTrigger');
    end;

    [Test]
    procedure FailedOpen_Changed_ReadAnswersNo()
    var
        Q: Query "QVT Switch Query";
        Switch: Codeunit "QVT Switch";
    begin
        Start();
        Q.Open();
        Q.Read();
        Q.SetRange(Id, 2);
        Q.Close();
        Switch.Set(false, true);
        asserterror Q.Open();
        Check(Format(Q.Read()), Format(false));
    end;

    [Test]
    procedure FailedOpen_Unchanged_ReadAnswersNo()
    var
        Q: Query "QVT Switch Query";
        Switch: Codeunit "QVT Switch";
    begin
        Start();
        Q.Open();
        Q.Read();
        Q.Close();
        Switch.Set(false, true);
        asserterror Q.Open();
        Check(Format(Q.Read()), Format(false));
    end;

    [Test]
    procedure FailedOpen_Unread_ReadAnswersNo()
    var
        Q: Query "QVT Switch Query";
        Switch: Codeunit "QVT Switch";
    begin
        Start();
        Q.Open();
        Switch.Set(false, true);
        asserterror Q.Open();
        Check(Format(Q.Read()), Format(false));
    end;

    [Test]
    procedure FailedSave_Unread_ReadsFirstRow()
    var
        TempBlob: Record "Tenant Media" temporary;
        Out: OutStream;
        Q: Query "QVT Switch Query";
        Switch: Codeunit "QVT Switch";
    begin
        Start();
        Q.Open();
        Switch.Set(false, true);
        TempBlob.Content.CreateOutStream(Out);
        asserterror Q.SaveAsCsv(Out);
        Check(Format(Q.Read()), Format(true));
        Check(Format(Q.Id), '1');
    end;

    [Test]
    procedure Field_OrderBy_Open()
    var
        Q: Query "QVT Field Ordered";
    begin
        Start();
        asserterror Q.Open();
        Check(GetLastErrorText(), 'A query cannot be based on a virtual table. Please contact your system administrator.');
    end;
}
