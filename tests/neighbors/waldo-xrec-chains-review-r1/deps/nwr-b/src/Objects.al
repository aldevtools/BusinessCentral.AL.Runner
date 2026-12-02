// Review round 1 of the xRec chains (al-runner issue 6924): a second dependency app. The codeunit of each chain here, while the
// table extension that calls it is in XApp A: a placement corpus PR 1837 did not run (both were in its XApp A).
codeunit 54950 "NWR B Reader"
{
    procedure ReadAndChangeSalesLine(xSalesLine: Record "Sales Line"): Text
    begin
        xSalesLine."Description 2" := 'CUB';
        xSalesLine.Quantity := 97;
        exit(xSalesLine."Description 2" + '|' + Format(xSalesLine.Quantity));
    end;

    procedure ReadCustomer(var Customer: Record Customer; var xCustomer: Record Customer): Text
    begin
        exit('B r=' + Customer."VAT Registration No." + ' x=' + xCustomer."VAT Registration No.");
    end;
}
