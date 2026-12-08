// Neighbors of al-runner issue 10452 (records/by_value_view.rs `by_value_ref_runs`): a record handed by value through an
// integration event, passed on as a Variant to a procedure that takes it with RecordRef.GetTable. The first two tests are the
// reporter's repro; the others vary one fact: the filter group (2, not the measured 0), the key, a member that reads the view.
table 79860 "NRV Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Transaction No."; Integer) { }
        field(2; "Line No."; Integer) { }
        field(3; Description; Text[100]) { }
        field(4; Payload; Blob) { }
        field(5; "Line Count"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NRV Line");
        }
    }

    keys
    {
        key(PK; "Transaction No.", "Line No.") { Clustered = true; }
        key(Desc; Description) { }
    }
}

codeunit 79863 "NRV State"
{
    SingleInstance = true;

    var
        Mode: Integer;

    procedure SetMode(NewMode: Integer)
    begin
        Mode := NewMode;
    end;

    procedure GetMode(): Integer
    begin
        exit(Mode);
    end;
}

codeunit 79861 "NRV Copy"
{
    var
        State: Codeunit "NRV State";

    procedure Run(Group: Integer; Mode: Integer; SecondKey: Boolean): Text
    var
        NRVLine: Record "NRV Line";
        Result: Text;
    begin
        State.SetMode(Mode);
        NRVLine.FilterGroup(Group);
        NRVLine.SetRange("Transaction No.", 1);
        NRVLine.FilterGroup(0);
        if SecondKey then
            NRVLine.SetCurrentKey(Description);
        NRVLine.FindFirst();
        OnBeforeHandleLine(NRVLine, Result);
        exit(Result);
    end;

    local procedure Take(FromRec: Variant): Text
    var
        FromRecRef: RecordRef;
        PrimaryKey: KeyRef;
        FlowRef: FieldRef;
    begin
        FromRecRef.GetTable(FromRec);
        case State.GetMode() of
            0:
                begin
                    PrimaryKey := FromRecRef.KeyIndex(1);
                    exit(Format(PrimaryKey.FieldCount()) + ':' + PrimaryKey.FieldIndex(2).Name());
                end;
            5:
                begin
                    PrimaryKey := FromRecRef.KeyIndex(1);
                    exit(Format(PrimaryKey.Record().Number()));
                end;
            1:
                begin
                    FlowRef := FromRecRef.Field(4);
                    FlowRef.CalcField();
                    exit(Format(FlowRef.Value()));
                end;
            2:
                exit(Format(FromRecRef.CurrentKeyIndex()));
            3:
                exit(FromRecRef.GetFilters());
            4:
                begin
                    FlowRef := FromRecRef.Field(5);
                    FlowRef.CalcField();
                    exit(Format(FlowRef.Value()));
                end;
        end;
    end;

    [IntegrationEvent(false, false)]
    local procedure OnBeforeHandleLine(NRVLine: Record "NRV Line"; var Result: Text)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NRV Copy", 'OnBeforeHandleLine', '', false, false)]
    local procedure CopyOnHandleLine(NRVLine: Record "NRV Line"; var Result: Text)
    begin
        Result := Take(NRVLine);
    end;
}

codeunit 79862 "NRV Tests"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    local procedure Seed()
    var
        NRVLine: Record "NRV Line";
        OutStr: OutStream;
    begin
        if NRVLine.Get(1, 10000) then
            exit;
        NRVLine."Transaction No." := 1;
        NRVLine."Line No." := 10000;
        NRVLine.Description := 'First';
        NRVLine.Payload.CreateOutStream(OutStr);
        OutStr.WriteText('*');
        NRVLine.Insert();
    end;

    [Test]
    procedure Reporter_KeyIndex_Group0()
    var
        Copy: Codeunit "NRV Copy";
    begin
        Seed();
        Check(Copy.Run(0, 0, false), '2:Line No.');
    end;

    [Test]
    procedure Reporter_CalcField_Blob_Group0()
    var
        Copy: Codeunit "NRV Copy";
    begin
        Seed();
        Check(Copy.Run(0, 1, false), '*');
    end;

    [Test]
    procedure KeyIndex_FilterInGroup2()
    var
        Copy: Codeunit "NRV Copy";
    begin
        Seed();
        Check(Copy.Run(2, 0, false), '2:Line No.');
    end;

    [Test]
    procedure CalcField_Blob_FilterInGroup2()
    var
        Copy: Codeunit "NRV Copy";
    begin
        Seed();
        Check(Copy.Run(2, 1, false), '*');
    end;

    [Test]
    procedure KeyIndex_SecondaryKeyCurrent()
    var
        Copy: Codeunit "NRV Copy";
    begin
        Seed();
        Check(Copy.Run(0, 0, true), '2:Line No.');
    end;

    [Test]
    procedure KeyIndex_KeyRecord_RunsOnTheMark()
    var
        Copy: Codeunit "NRV Copy";
    begin
        Seed();
        Check(Copy.Run(0, 5, false), '79860');
    end;

    [Test]
    procedure CurrentKeyIndex_ReadsTheView_StaysRefused()
    var
        Copy: Codeunit "NRV Copy";
    begin
        Seed();
        Check(Copy.Run(0, 2, false), '1');
    end;

    [Test]
    procedure GetFilters_ReadsTheView_StaysRefused()
    var
        Copy: Codeunit "NRV Copy";
    begin
        Seed();
        Check(Copy.Run(0, 3, false), '');
    end;

    [Test]
    procedure CalcField_FlowField_ReadsTheFlowFilters_StaysRefused()
    var
        Copy: Codeunit "NRV Copy";
    begin
        Seed();
        Check(Copy.Run(0, 4, false), '1');
    end;
}

// The xRec of a table extension's Insert(true) trigger reaches a RecordRef through a Variant (mark XREC_OPERATION_REF, assumption
// xrec-one-per-operation): the CalcField of a Blob field there is not one of the members that mark measures, so it stays refused.
table 79865 "NRV XRow"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Payload; Blob) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

tableextension 79866 "NRV XRow Ext" extends "NRV XRow"
{
    trigger OnBeforeInsert()
    var
        XLog: Codeunit "NRV XLog";
    begin
        XLog.Add(xRec);
    end;
}

codeunit 79867 "NRV XLog"
{
    procedure Add(X: Variant)
    var
        XRef: RecordRef;
        BlobRef: FieldRef;
    begin
        XRef.GetTable(X);
        BlobRef := XRef.Field(2);
        BlobRef.CalcField();
    end;
}

codeunit 79868 "NRV XRec Tests"
{
    Subtype = Test;

    [Test]
    procedure CalcField_Blob_XRecOfInsertTrigger_StaysRefused()
    var
        XRow: Record "NRV XRow";
    begin
        XRow.Code := 'A';
        XRow.Insert(true);
    end;
}

// Sources of the by-value copy that corpus PR 2040 does not measure (assumption `by-value-ref-keyindex-blob-calcfield`): the
// copy is handed on from table code, not from a codeunit. The RecordRef members refuse, on main and on head.
tableextension 79869 "NRV Source Ext" extends "BVK Line"
{
    procedure ViaReportFromTable(Line: Record "BVK Line"): Text
    var
        Rep: Report "BVK Describer Report";
    begin
        exit(Rep.DescribeReport(Line));
    end;

    procedure ViaOwnLocalFromTable(): Text
    var
        Own: Record "BVK Line";
        Rep: Report "BVK Describer Report";
    begin
        Own.FilterGroup(1);
        Own.SetRange(Id, 1);
        Own.FilterGroup(0);
        Own.FindFirst();
        exit(Rep.DescribeReport(Own));
    end;

    // The parameter of a measured source, handed on to a Variant parameter of a procedure that is not a codeunit's.
    procedure ViaVariantOfTable(Line: Record "BVK Line"): Text
    begin
        exit(KeysOfVariant(Line));
    end;

    // The parameter of a measured source hands its filters, not itself, to a local record (the cells measure Copy only).
    procedure ViaCopyFilters(Line: Record "BVK Line"): Text
    var
        Other: Record "BVK Line";
        Ref: RecordRef;
        PrimaryKey: KeyRef;
    begin
        Other.CopyFilters(Line);
        Ref.GetTable(Other);
        PrimaryKey := Ref.KeyIndex(1);
        exit(Format(PrimaryKey.FieldCount()));
    end;

    procedure KeysOfVariant(V: Variant): Text
    var
        Ref: RecordRef;
        PrimaryKey: KeyRef;
    begin
        Ref.GetTable(V);
        PrimaryKey := Ref.KeyIndex(1);
        exit(Format(PrimaryKey.FieldCount()));
    end;
}

codeunit 79870 "NRV Source Tests"
{
    Subtype = Test;

    local procedure Seed(var Line: Record "BVK Line")
    begin
        Line.DeleteAll();
        Line.Id := 1;
        Line.Name := 'B-ONE';
        Line.Insert();
        Line.FindFirst();
    end;

    [Test]
    procedure KeyIndex_ReportProcedureCalledFromTableCode_Refuses()
    var
        Line: Record "BVK Line";
    begin
        Seed(Line);
        Line.FilterGroup(1);
        Line.SetRange(Id, 1);
        Line.FilterGroup(0);
        asserterror Line.ViaReportFromTable(Line);
        if GetLastErrorText() = '' then
            Error('KeyIndex of a copy handed on from table code ran');
        Line.FilterGroup(1);
        Line.SetRange(Id);
        Line.FilterGroup(0);
    end;

}

// A refused group-1 cell leaves its filter for the rest of its codeunit, so each refusal has its own.
codeunit 79871 "NRV Source Variant Tests"
{
    Subtype = Test;

    local procedure Seed(var Line: Record "BVK Line")
    begin
        Line.DeleteAll();
        Line.Id := 1;
        Line.Name := 'B-ONE';
        Line.Insert();
        Line.FindFirst();
    end;

    [Test]
    procedure KeyIndex_VariantOfTableProcedure_Refuses()
    var
        Line: Record "BVK Line";
    begin
        Seed(Line);
        Line.FilterGroup(1);
        Line.SetRange(Id, 1);
        Line.FilterGroup(0);
        asserterror Line.ViaVariantOfTable(Line);
        if GetLastErrorText() = '' then
            Error('KeyIndex of a copy handed on to a table procedure Variant ran');
        Line.FilterGroup(1);
        Line.SetRange(Id);
        Line.FilterGroup(0);
    end;

}

// A refused group-1 cell leaves its filter for the rest of its codeunit, so each refusal has its own.
codeunit 79872 "NRV Source Local Tests"
{
    Subtype = Test;

    local procedure Seed(var Line: Record "BVK Line")
    begin
        Line.DeleteAll();
        Line.Id := 1;
        Line.Name := 'B-ONE';
        Line.Insert();
        Line.FindFirst();
    end;

    [Test]
    procedure KeyIndex_OwnLocalOfTableCode_Refuses()
    var
        Line: Record "BVK Line";
    begin
        Seed(Line);
        asserterror Line.ViaOwnLocalFromTable();
        if GetLastErrorText() = '' then
            Error('KeyIndex of a table-code local ran');
        Line.FilterGroup(1);
        Line.SetRange(Id);
        Line.FilterGroup(0);
    end;
}

codeunit 79873 "NRV Source CopyFilters Tests"
{
    Subtype = Test;

    local procedure Seed(var Line: Record "BVK Line")
    begin
        Line.DeleteAll();
        Line.Id := 1;
        Line.Name := 'B-ONE';
        Line.Insert();
        Line.FindFirst();
    end;

    [Test]
    procedure KeyIndex_CopyFiltersOfParameter_Refuses()
    var
        Line: Record "BVK Line";
    begin
        Seed(Line);
        Line.FilterGroup(2);
        Line.SetRange(Id, 1);
        Line.FilterGroup(0);
        asserterror Line.ViaCopyFilters(Line);
        if GetLastErrorText() = '' then
            Error('KeyIndex of a record that took the filters of a copy ran');
    end;
}
