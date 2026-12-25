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
