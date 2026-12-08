// Neighbor copy of corpus PR 2040 (two cells left out: they run without the by-value mark, on main as well).
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/recordref/recordref-keyindex-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); own objects 78773..78779 (BVK Line, BVK Log, BVK Reader, BVK Publisher,
//   BVK Subscriber, BVK Ref Tests, BVK Describer Impl, interface BVK Describer)
// What this probe measures: a record handed by value to an integration event (or to a procedure) reaches a RecordRef through
//   RecordRef.GetTable (from a Variant, or from the Record parameter directly). On that RecordRef: RecordRef.KeyIndex (the
//   primary key's fields, a secondary key, KeyCount, KeyRef.Record) and FieldRef.CalcField of a Blob field, read back through
//   the System Application's Temp Blob.FromRecordRef (it calls FieldRef.CalcField when the Blob is not loaded). One cell per
//   state of the caller's record: after FindSet with a group-0 filter, in group 2, with the Blob loaded, with the Blob written
//   and not modified, a row that is not stored, a row deleted before the raise, a temporary record, a by-value procedure
//   parameter whose view is in group 1, a by-value parameter of a table's own procedure and of an interface
//   procedure, SetLoadFields without the Blob.
// Measured on: BC 27.5, 28.5, 29.0.

table 78773 "BVK Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
        field(3; Payload; Blob) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByName; Name) { }
    }

    // The record reaches a procedure of its own table by value, as Row.Proc(Row).
    procedure Show(Line: Record "BVK Line"): Text
    var
        Reader: Codeunit "BVK Reader";
    begin
        exit(Reader.Describe(Line));
    end;
}

interface "BVK Describer"
{
    procedure DescribeLine(Line: Record "BVK Line"): Text;
}

codeunit 78779 "BVK Describer Impl" implements "BVK Describer"
{
    procedure DescribeLine(Line: Record "BVK Line"): Text
    var
        Reader: Codeunit "BVK Reader";
    begin
        exit(Reader.Describe(Line));
    end;
}

codeunit 78774 "BVK Log"
{
    SingleInstance = true;

    var
        Entries: Dictionary of [Text, Text];

    procedure Put(EntryKey: Text; Value: Text)
    begin
        Entries.Set(EntryKey, Value);
    end;

    procedure Take(EntryKey: Text): Text
    var
        Value: Text;
    begin
        if not Entries.Get(EntryKey, Value) then
            exit('<none>');
        Entries.Remove(EntryKey);
        exit(Value);
    end;

    procedure Reset()
    begin
        Clear(Entries);
    end;
}

codeunit 78775 "BVK Reader"
{
    // Takes the record as a Variant (or as a Record), GetTable, then KeyIndex and the Blob read of the System Application.
    procedure Describe(V: Variant): Text
    var
        Ref: RecordRef;
    begin
        Ref.GetTable(V);
        exit(DescribeRef(Ref));
    end;

    procedure DescribeDirect(Line: Record "BVK Line"): Text
    var
        Ref: RecordRef;
    begin
        Ref.GetTable(Line);
        exit(DescribeRef(Ref));
    end;

    local procedure DescribeRef(var Ref: RecordRef): Text
    var
        Res: Text;
        Payload: Text;
    begin
        Res := 'id=' + Format(Ref.Field(1).Value) + ' name=' + Format(Ref.Field(2).Value);
        if TryKeys(Ref, Payload) then
            Res += ' keys=' + Payload
        else
            Res += ' keys=ERR:' + GetLastErrorText();
        ClearLastError();
        if TryPayload(Ref, Payload) then
            Res += ' payload=' + Payload
        else
            Res += ' payload=ERR:' + GetLastErrorText();
        ClearLastError();
        exit(Res);
    end;

    [TryFunction]
    local procedure TryKeys(var Ref: RecordRef; var Result: Text)
    var
        PrimaryKey: KeyRef;
        SecondKey: KeyRef;
    begin
        PrimaryKey := Ref.KeyIndex(1);
        SecondKey := Ref.KeyIndex(2);
        Result := Format(Ref.KeyCount()) + '/' + Format(PrimaryKey.FieldCount()) + ':' + PrimaryKey.FieldIndex(1).Name()
            + '/' + Format(SecondKey.FieldCount()) + ':' + SecondKey.FieldIndex(1).Name() + '/rec=' + Format(PrimaryKey.Record().Number());
    end;

    [TryFunction]
    local procedure TryPayload(var Ref: RecordRef; var Result: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
    begin
        TempBlob.FromRecordRef(Ref, 3);
        TempBlob.CreateInStream(InStr);
        Result := '';
        if not InStr.EOS() then
            InStr.ReadText(Result);
    end;
}

codeunit 78776 "BVK Publisher"
{
    procedure RaiseVariant(var Line: Record "BVK Line"; var Note: Text)
    begin
        OnVariant(Note, Line);
    end;

    procedure RaiseDirect(var Line: Record "BVK Line"; var Note: Text)
    begin
        OnDirect(Note, Line);
    end;

    // The record reaches a procedure by value, with no event.
    procedure HandOff(Line: Record "BVK Line"): Text
    var
        Reader: Codeunit "BVK Reader";
    begin
        exit(Reader.Describe(Line));
    end;

    [IntegrationEvent(false, false)]
    local procedure OnVariant(var Note: Text; Line: Record "BVK Line")
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnDirect(var Note: Text; Line: Record "BVK Line")
    begin
    end;

    procedure RaiseCopy(var Line: Record "BVK Line"; var Note: Text)
    begin
        OnCopy(Note, Line);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnCopy(var Note: Text; Line: Record "BVK Line")
    begin
    end;
}

tableextension 78780 "BVK Line Ext" extends "BVK Line"
{
    procedure ShowExt(Line: Record "BVK Line"): Text
    var
        Reader: Codeunit "BVK Reader";
    begin
        exit(Reader.Describe(Line));
    end;
}

page 78781 "BVK Describer Page"
{
    PageType = List;
    SourceTable = "BVK Line";

    procedure DescribePage(Line: Record "BVK Line"): Text
    var
        Reader: Codeunit "BVK Reader";
    begin
        exit(Reader.Describe(Line));
    end;
}

report 78782 "BVK Describer Report"
{
    ProcessingOnly = true;

    procedure DescribeReport(Line: Record "BVK Line"): Text
    var
        Reader: Codeunit "BVK Reader";
    begin
        exit(Reader.Describe(Line));
    end;
}

xmlport 78783 "BVK Describer XmlPort"
{
    schema
    {
        textelement(Root) { }
    }

    procedure DescribeXmlPort(Line: Record "BVK Line"): Text
    var
        Reader: Codeunit "BVK Reader";
    begin
        exit(Reader.Describe(Line));
    end;
}

codeunit 78777 "BVK Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVK Publisher", 'OnVariant', '', false, false)]
    local procedure HandleVariant(var Note: Text; Line: Record "BVK Line")
    var
        Reader: Codeunit "BVK Reader";
        Log: Codeunit "BVK Log";
    begin
        Note += '+variant';
        Log.Put('sub', Reader.Describe(Line));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVK Publisher", 'OnDirect', '', false, false)]
    local procedure HandleDirect(var Note: Text; Line: Record "BVK Line")
    var
        Reader: Codeunit "BVK Reader";
        Log: Codeunit "BVK Log";
    begin
        Note += '+direct';
        Log.Put('sub', Reader.DescribeDirect(Line));
    end;

    // A Record that Copy filled from the by-value parameter.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BVK Publisher", 'OnCopy', '', false, false)]
    local procedure HandleCopy(var Note: Text; Line: Record "BVK Line")
    var
        Copied: Record "BVK Line";
        Reader: Codeunit "BVK Reader";
        Log: Codeunit "BVK Log";
    begin
        Note += '+copy';
        Copied.Copy(Line);
        Log.Put('sub', Reader.Describe(Copied));
    end;
}

codeunit 78778 "BVK Ref Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Publisher: Codeunit "BVK Publisher";
        Log: Codeunit "BVK Log";

    // Rows 1 (Name 'B-ONE', Blob 'P1'), 2 (Name 'A-TWO', Blob 'P2').
    local procedure Seed()
    var
        Line: Record "BVK Line";
    begin
        Line.DeleteAll();
        AddLine(1, 'B-ONE', 'P1');
        AddLine(2, 'A-TWO', 'P2');
        Log.Reset();
    end;

    // A filter in group 1 is seen by every record of the table in the session: take it off again.
    local procedure ClearGroup1(var Line: Record "BVK Line")
    begin
        Line.FilterGroup(1);
        Line.SetRange(Id);
        Line.FilterGroup(0);
    end;

    local procedure AddLine(Id: Integer; Name: Text[20]; PayloadText: Text)
    var
        Line: Record "BVK Line";
    begin
        Line.Id := Id;
        Line.Name := Name;
        WritePayload(Line, PayloadText);
        Line.Insert();
    end;

    local procedure WritePayload(var Line: Record "BVK Line"; PayloadText: Text)
    var
        OutStr: OutStream;
    begin
        Line.Payload.CreateOutStream(OutStr);
        OutStr.WriteText(PayloadText);
    end;

    local procedure PayloadOf(var Line: Record "BVK Line"): Text
    var
        InStr: InStream;
        Result: Text;
    begin
        Line.Payload.CreateInStream(InStr);
        if not InStr.EOS() then
            InStr.ReadText(Result);
        exit(Result);
    end;

    local procedure ObserveCaller(var Observer: Codeunit "Probe Observer"; var Line: Record "BVK Line"; Note: Text)
    begin
        Observer.Observe('note', Note);
        Observer.Observe('caller after', 'id=' + Format(Line.Id) + ' payload=' + PayloadOf(Line));
        Observer.Observe('stored', StoredPayloads());
    end;

    local procedure StoredPayloads(): Text
    var
        Line: Record "BVK Line";
        Res: Text;
    begin
        if Line.FindSet() then
            repeat
                Line.CalcFields(Payload);
                Res += Format(Line.Id) + '=' + PayloadOf(Line) + ';';
            until Line.Next() = 0;
        exit(Res);
    end;

    [Test]
    procedure EventRef_Group0_FindSet()
    var
        Observer: Codeunit "Probe Observer";
        Line: Record "BVK Line";
        Note: Text;
    begin
        Seed();
        Line.SetRange(Id, 1);
        Line.FindSet();
        Publisher.RaiseVariant(Line, Note);
        Observer.Observe('subscriber', Log.Take('sub'));
        ObserveCaller(Observer, Line, Note);
        Observer.Expect('subscriber', 'id=1 name=B-ONE keys=3/1:Id/1:Name/rec=78773 payload=P1');
        Observer.Expect('note', '+variant');
        Observer.Expect('caller after', 'id=1 payload=');
        Observer.Expect('stored', '1=P1;2=P2;');
        Observer.Verify();
    end;

    [Test]
    procedure EventRef_Group2_FindSet()
    var
        Observer: Codeunit "Probe Observer";
        Line: Record "BVK Line";
        Note: Text;
    begin
        Seed();
        Line.SetRange(Id, 1);
        Line.FilterGroup(2);
        Line.SetRange(Name, 'B-ONE');
        Line.FilterGroup(0);
        Line.FindSet();
        Publisher.RaiseVariant(Line, Note);
        Observer.Observe('subscriber', Log.Take('sub'));
        ObserveCaller(Observer, Line, Note);
        Observer.Expect('subscriber', 'id=1 name=B-ONE keys=3/1:Id/1:Name/rec=78773 payload=P1');
        Observer.Expect('note', '+variant');
        Observer.Expect('caller after', 'id=1 payload=');
        Observer.Expect('stored', '1=P1;2=P2;');
        Observer.Verify();
    end;

    [Test]
    procedure EventRef_BlobLoadedByCaller()
    var
        Observer: Codeunit "Probe Observer";
        Line: Record "BVK Line";
        Note: Text;
    begin
        Seed();
        Line.SetRange(Id, 1);
        Line.FindSet();
        Line.CalcFields(Payload);
        Publisher.RaiseVariant(Line, Note);
        Observer.Observe('subscriber', Log.Take('sub'));
        ObserveCaller(Observer, Line, Note);
        Observer.Expect('subscriber', 'id=1 name=B-ONE keys=3/1:Id/1:Name/rec=78773 payload=P1');
        Observer.Expect('note', '+variant');
        Observer.Expect('caller after', 'id=1 payload=P1');
        Observer.Expect('stored', '1=P1;2=P2;');
        Observer.Verify();
    end;

    [Test]
    procedure EventRef_BlobWrittenNotModified()
    var
        Observer: Codeunit "Probe Observer";
        Line: Record "BVK Line";
        Note: Text;
    begin
        Seed();
        Line.SetRange(Id, 1);
        Line.FindSet();
        WritePayload(Line, 'UNSAVED');
        Publisher.RaiseVariant(Line, Note);
        Observer.Observe('subscriber', Log.Take('sub'));
        ObserveCaller(Observer, Line, Note);
        Observer.Expect('subscriber', 'id=1 name=B-ONE keys=3/1:Id/1:Name/rec=78773 payload=UNSAVED');
        Observer.Expect('note', '+variant');
        Observer.Expect('caller after', 'id=1 payload=UNSAVED');
        Observer.Expect('stored', '1=P1;2=P2;');
        Observer.Verify();
    end;

    [Test]
    procedure EventRef_RowDeletedBeforeRaise()
    var
        Observer: Codeunit "Probe Observer";
        Line: Record "BVK Line";
        Note: Text;
    begin
        Seed();
        Line.SetRange(Id, 1);
        Line.FindSet();
        Line.Delete();
        Publisher.RaiseVariant(Line, Note);
        Observer.Observe('subscriber', Log.Take('sub'));
        ObserveCaller(Observer, Line, Note);
        Observer.Expect('subscriber', 'id=1 name=B-ONE keys=3/1:Id/1:Name/rec=78773 payload=');
        Observer.Expect('note', '+variant');
        Observer.Expect('caller after', 'id=1 payload=');
        Observer.Expect('stored', '2=P2;');
        Observer.Verify();
    end;

    [Test]
    procedure EventRef_TemporaryRecord()
    var
        Observer: Codeunit "Probe Observer";
        Line: Record "BVK Line" temporary;
        Note: Text;
    begin
        Seed();
        Line.Id := 1;
        Line.Name := 'B-ONE';
        WritePayload(Line, 'TEMP1');
        Line.Insert();
        Line.SetRange(Id, 1);
        Line.FindSet();
        Publisher.RaiseVariant(Line, Note);
        Observer.Observe('subscriber', Log.Take('sub'));
        Observer.Observe('note', Note);
        Observer.Observe('stored', StoredPayloads());
        Observer.Expect('subscriber', 'id=1 name=B-ONE keys=3/1:Id/1:Name/rec=78773 payload=P1');
        Observer.Expect('note', '+variant');
        Observer.Expect('stored', '1=P1;2=P2;');
        Observer.Verify();
    end;

    [Test]
    procedure InterfaceRef_ProcedureParameter()
    var
        Observer: Codeunit "Probe Observer";
        Line: Record "BVK Line";
        Describer: Interface "BVK Describer";
        Impl: Codeunit "BVK Describer Impl";
    begin
        Seed();
        Line.SetRange(Id, 1);
        Line.FindSet();
        Describer := Impl;
        Observer.Observe('subscriber', Describer.DescribeLine(Line));
        Observer.Observe('caller after', 'id=' + Format(Line.Id));
        ClearGroup1(Line);
        Observer.Expect('subscriber', 'id=1 name=B-ONE keys=3/1:Id/1:Name/rec=78773 payload=P1');
        Observer.Expect('caller after', 'id=1');
        Observer.Verify();
    end;

    [Test]
    procedure EventRef_DirectGetTable()
    var
        Observer: Codeunit "Probe Observer";
        Line: Record "BVK Line";
        Note: Text;
    begin
        Seed();
        Line.SetRange(Id, 1);
        Line.FindSet();
        Publisher.RaiseDirect(Line, Note);
        Observer.Observe('subscriber', Log.Take('sub'));
        ObserveCaller(Observer, Line, Note);
        Observer.Expect('subscriber', 'id=1 name=B-ONE keys=3/1:Id/1:Name/rec=78773 payload=P1');
        Observer.Expect('note', '+direct');
        Observer.Expect('caller after', 'id=1 payload=');
        Observer.Expect('stored', '1=P1;2=P2;');
        Observer.Verify();
    end;

    [Test]
    procedure EventRef_SetLoadFieldsWithoutBlob()
    var
        Observer: Codeunit "Probe Observer";
        Line: Record "BVK Line";
        Note: Text;
    begin
        Seed();
        Line.SetLoadFields(Id, Name);
        Line.SetRange(Id, 1);
        Line.FindSet();
        Publisher.RaiseVariant(Line, Note);
        Observer.Observe('subscriber', Log.Take('sub'));
        ObserveCaller(Observer, Line, Note);
        Observer.Expect('subscriber', 'id=1 name=B-ONE keys=3/1:Id/1:Name/rec=78773 payload=P1');
        Observer.Expect('note', '+variant');
        Observer.Expect('caller after', 'id=1 payload=');
        Observer.Expect('stored', '1=P1;2=P2;');
        Observer.Verify();
    end;

    [Test]
    procedure TableProc_RowProcRow_Group1()
    var
        Observer: Codeunit "Probe Observer";
        Line: Record "BVK Line";
    begin
        Seed();
        Line.FilterGroup(1);
        Line.SetRange(Id, 1);
        Line.FilterGroup(0);
        Line.FindSet();
        Observer.Observe('subscriber', Line.Show(Line));
        Observer.Observe('caller after', 'id=' + Format(Line.Id));
        ClearGroup1(Line);
        Observer.Expect('subscriber', 'id=1 name=B-ONE keys=3/1:Id/1:Name/rec=78773 payload=P1');
        Observer.Expect('caller after', 'id=1');
        Observer.Verify();
    end;

    [Test]
    procedure TableExtensionProc_Group1()
    var
        Observer: Codeunit "Probe Observer";
        Line: Record "BVK Line";
    begin
        Seed();
        Line.FilterGroup(1);
        Line.SetRange(Id, 1);
        Line.FilterGroup(0);
        Line.FindSet();
        Observer.Observe('subscriber', Line.ShowExt(Line));
        Observer.Observe('caller after', 'id=' + Format(Line.Id));
        ClearGroup1(Line);
        Observer.Expect('subscriber', 'id=1 name=B-ONE keys=3/1:Id/1:Name/rec=78773 payload=P1');
        Observer.Expect('caller after', 'id=1');
        Observer.Verify();
    end;

    [Test]
    procedure PageProc_Group1()
    var
        Observer: Codeunit "Probe Observer";
        Line: Record "BVK Line";
        Pg: Page "BVK Describer Page";
    begin
        Seed();
        Line.FilterGroup(1);
        Line.SetRange(Id, 1);
        Line.FilterGroup(0);
        Line.FindSet();
        Observer.Observe('subscriber', Pg.DescribePage(Line));
        Observer.Observe('caller after', 'id=' + Format(Line.Id));
        ClearGroup1(Line);
        Observer.Expect('subscriber', 'id=1 name=B-ONE keys=3/1:Id/1:Name/rec=78773 payload=P1');
        Observer.Expect('caller after', 'id=1');
        Observer.Verify();
    end;

    [Test]
    procedure ReportProc_Group1()
    var
        Observer: Codeunit "Probe Observer";
        Line: Record "BVK Line";
        Rep: Report "BVK Describer Report";
    begin
        Seed();
        Line.FilterGroup(1);
        Line.SetRange(Id, 1);
        Line.FilterGroup(0);
        Line.FindSet();
        Observer.Observe('subscriber', Rep.DescribeReport(Line));
        Observer.Observe('caller after', 'id=' + Format(Line.Id));
        ClearGroup1(Line);
        Observer.Expect('subscriber', 'id=1 name=B-ONE keys=3/1:Id/1:Name/rec=78773 payload=P1');
        Observer.Expect('caller after', 'id=1');
        Observer.Verify();
    end;

    [Test]
    procedure XmlPortProc_Group1()
    var
        Observer: Codeunit "Probe Observer";
        Line: Record "BVK Line";
        Xp: XmlPort "BVK Describer XmlPort";
    begin
        Seed();
        Line.FilterGroup(1);
        Line.SetRange(Id, 1);
        Line.FilterGroup(0);
        Line.FindSet();
        Observer.Observe('subscriber', Xp.DescribeXmlPort(Line));
        Observer.Observe('caller after', 'id=' + Format(Line.Id));
        ClearGroup1(Line);
        Observer.Expect('subscriber', 'id=1 name=B-ONE keys=3/1:Id/1:Name/rec=78773 payload=P1');
        Observer.Expect('caller after', 'id=1');
        Observer.Verify();
    end;

    [Test]
    procedure EventRef_CopyOfParameter()
    var
        Observer: Codeunit "Probe Observer";
        Line: Record "BVK Line";
        Note: Text;
    begin
        Seed();
        Line.SetRange(Id, 1);
        Line.FindSet();
        Publisher.RaiseCopy(Line, Note);
        Observer.Observe('subscriber', Log.Take('sub'));
        Observer.Observe('note', Note);
        Observer.Expect('subscriber', 'id=1 name=B-ONE keys=3/1:Id/1:Name/rec=78773 payload=P1');
        Observer.Expect('note', '+copy');
        Observer.Verify();
    end;

    // Last: the group 1 filter on the global group stays set for the tests after it in the session.
    [Test]
    procedure ProcedureRef_Group1View()
    var
        Observer: Codeunit "Probe Observer";
        Line: Record "BVK Line";
    begin
        Seed();
        Line.FilterGroup(1);
        Line.SetRange(Id, 1);
        Line.FilterGroup(0);
        Line.FindSet();
        Observer.Observe('subscriber', Publisher.HandOff(Line));
        Observer.Observe('caller after', 'id=' + Format(Line.Id));
        ClearGroup1(Line);
        Observer.Expect('subscriber', 'id=1 name=B-ONE keys=3/1:Id/1:Name/rec=78773 payload=P1');
        Observer.Expect('caller after', 'id=1');
        Observer.Verify();
    end;
}
