// The shape of al-runner issue 10586, first item: a subscriber of an integration event of a codeunit takes the event's
// by-value Record parameter and calls SetRange on it. Events here: Base Application's "Document Totals"
// OnAfterSalesLineSetFilters (var Record, Record) and the app's own publishers for the neighbor facts.
tableextension 70960 "NBS Sales Line" extends "Sales Line"
{
    fields
    {
        field(70960; "NBS Skip"; Boolean) { DataClassification = SystemMetadata; }
    }
}

table 70961 "NBS Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
        field(3; Skip; Boolean) { }
        field(4; "Date Filter"; Date) { FieldClass = FlowFilter; }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByName; Name) { }
    }
}

codeunit 70962 "NBS Log"
{
    SingleInstance = true;

    var
        Entries: Dictionary of [Text, Text];
        FromModify: Boolean;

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
        exit(Value);
    end;

    procedure Reset()
    begin
        Clear(Entries);
        FromModify := false;
    end;

    procedure TotalsOnModify(On: Boolean)
    begin
        FromModify := On;
    end;

    procedure TotalsOnModify(): Boolean
    begin
        exit(FromModify);
    end;
}

codeunit 70963 "NBS Totals Subscriber"
{
    // The statement of the issue: SetRange on the by-value record, then reads of the copy's view.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Document Totals", 'OnAfterSalesLineSetFilters', '', false, false)]
    local procedure OnAfterSalesLineSetFilters(SalesLine: Record "Sales Line"; var TotalSalesLine: Record "Sales Line")
    var
        Log: Codeunit "NBS Log";
        Before: Text;
    begin
        Before := SalesLine.GetFilters();
        SalesLine.SetRange("NBS Skip", false);
        Log.Put('totals', StrSubstNo('line=%1 before={%2} after={%3} grp=%4 key=%5 n=%6 total={%7}',
            SalesLine."Line No.", Before, SalesLine.GetFilters(), SalesLine.FilterGroup(), SalesLine.CurrentKey(),
            SalesLine.Count(), TotalSalesLine.GetFilters()));
    end;
}

codeunit 70964 "NBS Modify Subscriber"
{
    // The route of the issue: a subscriber of the table's OnAfterModifyEvent hands its var Rec on to "Document Totals".
    [EventSubscriber(ObjectType::Table, Database::"Sales Line", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnAfterModifySalesLine(var Rec: Record "Sales Line"; var xRec: Record "Sales Line"; RunTrigger: Boolean)
    var
        TotalSalesLine: Record "Sales Line";
        DocumentTotals: Codeunit "Document Totals";
        Log: Codeunit "NBS Log";
        VATAmount: Decimal;
    begin
        if not Log.TotalsOnModify() then
            exit;
        DocumentTotals.CalculateSalesTotals(TotalSalesLine, VATAmount, Rec);
    end;
}

codeunit 70965 "NBS Publisher"
{
    procedure Raise(var Row: Record "NBS Row"; var Other: Record "NBS Row")
    begin
        OnRow(Other, Row);
    end;

    procedure RaiseLocal(Shape: Text)
    var
        Row: Record "NBS Row";
        Other: Record "NBS Row";
    begin
        Row.SetRange(Skip, false);
        Row.FindFirst();
        OnRow(Other, Row);
    end;

    procedure RaiseGlobal()
    var
        Other: Record "NBS Row";
    begin
        GlobalRow.SetRange(Skip, false);
        GlobalRow.FindFirst();
        OnRow(Other, GlobalRow);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRow(var Other: Record "NBS Row"; Row: Record "NBS Row")
    begin
    end;

    var
        GlobalRow: Record "NBS Row";
}

codeunit 70966 "NBS Row Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBS Publisher", 'OnRow', '', false, false)]
    local procedure OnRow(Row: Record "NBS Row")
    var
        Log: Codeunit "NBS Log";
        Before: Text;
    begin
        Before := Row.GetFilters();
        Row.SetRange(Skip, false);
        Log.Put('row', StrSubstNo('id=%1 before={%2} after={%3} grp=%4 key=%5 n=%6',
            Row.Id, Before, Row.GetFilters(), Row.FilterGroup(), Row.CurrentKey(), Row.Count()));
    end;
}

codeunit 70967 "NBS Single Publisher"
{
    SingleInstance = true;

    procedure Raise(var Row: Record "NBS Row")
    begin
        OnSingle(Row);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSingle(Row: Record "NBS Row")
    begin
    end;
}

codeunit 70968 "NBS Single Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBS Single Publisher", 'OnSingle', '', false, false)]
    local procedure OnSingle(Row: Record "NBS Row")
    var
        Log: Codeunit "NBS Log";
    begin
        Row.SetRange(Skip, false);
        Log.Put('single', StrSubstNo('id=%1 after={%2} n=%3', Row.Id, Row.GetFilters(), Row.Count()));
    end;
}

codeunit 70969 "NBS Sender Publisher"
{
    procedure Raise(var Row: Record "NBS Row")
    begin
        OnSender(Row);
    end;

    [IntegrationEvent(true, false)]
    local procedure OnSender(Row: Record "NBS Row")
    begin
    end;
}

codeunit 70970 "NBS Sender Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBS Sender Publisher", 'OnSender', '', false, false)]
    local procedure OnSender(Row: Record "NBS Row")
    var
        Log: Codeunit "NBS Log";
    begin
        Row.SetRange(Skip, false);
        Log.Put('sender', StrSubstNo('id=%1 after={%2} n=%3', Row.Id, Row.GetFilters(), Row.Count()));
    end;
}

codeunit 70971 "NBS Manual Subscriber"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBS Publisher", 'OnRow', '', false, false)]
    local procedure OnRow(Row: Record "NBS Row")
    var
        Log: Codeunit "NBS Log";
    begin
        Row.SetRange(Skip, false);
        Log.Put('manual', StrSubstNo('id=%1 after={%2} n=%3', Row.Id, Row.GetFilters(), Row.Count()));
    end;
}

// One parameter, one subscriber: the shape of corpus "BVV By Value View Tests" with a caller's view that cell does not have.
codeunit 70972 "NBS One Publisher"
{
    procedure Raise(var Row: Record "NBS Row")
    begin
        OnOne(Row);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnOne(Row: Record "NBS Row")
    begin
    end;
}

codeunit 70973 "NBS One Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBS One Publisher", 'OnOne', '', false, false)]
    local procedure OnOne(Row: Record "NBS Row")
    var
        Log: Codeunit "NBS Log";
        Before: Text;
    begin
        Before := Row.GetFilters();
        Row.SetRange(Skip, false);
        Log.Put('one', StrSubstNo('id=%1 before={%2} after={%3} grp=%4 key=%5 n=%6',
            Row.Id, Before, Row.GetFilters(), Row.FilterGroup(), Row.CurrentKey(), Row.Count()));
    end;
}
