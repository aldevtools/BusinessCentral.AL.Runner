// Small copies of reports 302 "Get Demand To Reserve" and 35 "Document Entries" for `dependency_sibling_items.rs`.
table 50860 "Demand Row"
{
    fields { field(1; Kind; Code[10]) { } field(2; "No."; Integer) { } field(3; Qty; Decimal) { } field(4; Data; Blob) { } }
    keys { key(PK; Kind, "No.") { } }
}

codeunit 50860 "Demand Trace"
{
    SingleInstance = true;

    var
        Events: Text;
        TraceMode: Integer;

    procedure Push(Value: Text)
    begin
        if Events <> '' then
            Events += '|';
        Events += Value;
    end;

    procedure Read(): Text
    begin
        exit(Events);
    end;

    procedure SetMode(NewMode: Integer)
    begin
        TraceMode := NewMode;
    end;

    procedure Mode(): Integer
    begin
        exit(TraceMode);
    end;
}

report 50860 "Get Demand"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(FilterItem; "Demand Row")
        {
            DataItemTableView = where(Kind = const('ITEM'));
            dataitem(SalesOrderLine; "Demand Row")
            {
                DataItemTableView = where(Kind = const('SOL'), Qty = filter(<> 0));

                trigger OnPreDataItem()
                begin
                    if not (Demand in ['ALL', 'SOL']) then
                        CurrReport.Break();
                end;

                trigger OnAfterGetRecord()
                begin
                    Sales += Format(Qty, 0, 9) + ';';
                end;
            }
            dataitem(TransferOrderLine; "Demand Row")
            {
                DataItemTableView = where(Kind = const('TRANSFER'));
            }
        }
    }

    requestpage
    {
        SaveValues = true; // as report 302 has
        layout
        {
            area(Content)
            {
                field(DemandType; Demand) { ApplicationArea = All; }
            }
        }
    }

    protected var
        Demand: Text;

    var
        Sales: Text;

    procedure SetParameters(NewDemand: Text)
    begin
        Demand := NewDemand;
    end;

    procedure GetSales(): Text
    begin
        exit(Sales);
    end;
}

report 50861 "Doc Entries"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(FilterItem; "Demand Row")
        {
            DataItemTableView = where(Kind = const('ITEM'));
            column(ItemNo; "No.") { }
            dataitem(ShipmentHeader; "Demand Row")
            {
                DataItemTableView = where(Kind = const('SHIP'));
                column(ShipNo; "No.") { }
            }
        }
    }
}
