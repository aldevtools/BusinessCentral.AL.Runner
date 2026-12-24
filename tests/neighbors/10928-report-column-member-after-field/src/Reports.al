// The sources next to `"Dq. Row".Qty.Foo` (AL0132) that compile on both binaries.
report 50101 "RCM Dotted"
{
    dataset
    {
        dataitem("Dq. Row"; "RCM Row")
        {
            column(Qty; "Dq. Row".Qty) { }
            column(QtyText; "Dq. Row".Qty.ToText()) { }
            column(NameUpper; "Dq. Row".Name.ToUpper()) { }
        }
    }
}

report 50102 "RCM Undotted"
{
    dataset
    {
        dataitem(DqRow; "RCM Row")
        {
            column(Qty; DqRow.Qty) { }
            column(QtyText; DqRow.Qty.ToText()) { }
        }
    }
}
