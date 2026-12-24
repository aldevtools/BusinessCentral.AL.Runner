#pragma warning disable AL0604
report 77333 "NB BF Request"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        SourceTable = "NB BF Row";

        layout
        {
            area(Content)
            {
                field(AmountCtl; Amount) { ApplicationArea = All; }
            }
        }
    }

    var
        Amount: Decimal;
}
#pragma warning restore AL0604
