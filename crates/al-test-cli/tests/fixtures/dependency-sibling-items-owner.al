// The items Base Application's report extensions 929, 5932 (report 302), 6465 and 99000965 (report 35) add.
reportextension 50862 "Asm Get Demand" extends "Get Demand"
{
    dataset
    {
        addafter(TransferOrderLine)
        {
            dataitem(AssemblyLine; "Demand Row")
            {
                DataItemTableView = where(Kind = const('ASM'), Qty = filter(<> 0));

                trigger OnPreDataItem()
                begin
                    if not (Demand in ['ALL', 'ASM']) then
                        CurrReport.Break();
                end;

                trigger OnAfterGetRecord()
                begin
                    Assembly += Format(Qty, 0, 9) + ';';
                end;
            }
        }
    }

    var
        Assembly: Text;

    procedure GetAssembly(): Text
    begin
        exit(Assembly);
    end;
}

reportextension 50863 "Serv Get Demand" extends "Get Demand"
{
    dataset
    {
        addafter(TransferOrderLine)
        {
            dataitem(ServiceOrderLine; "Demand Row")
            {
                DataItemTableView = where(Kind = const('SV'));

                trigger OnPreDataItem()
                begin
                    if not (Demand in ['ALL', 'SV']) then
                        CurrReport.Break();
                end;
            }
        }
    }
}

reportextension 50864 "Serv Doc Entries" extends "Doc Entries"
{
    dataset
    {
        addbefore(ShipmentHeader)
        {
            dataitem(ServiceEntry; "Demand Row")
            {
                DataItemTableView = where(Kind = const('SERVENTRY'));
            }
        }
    }
}

reportextension 50865 "Cap Doc Entries" extends "Doc Entries"
{
    dataset
    {
        addafter(ShipmentHeader)
        {
            dataitem(CapacityEntry; "Demand Row")
            {
                DataItemTableView = where(Kind = const('CAPENTRY'));
            }
        }
    }
}
