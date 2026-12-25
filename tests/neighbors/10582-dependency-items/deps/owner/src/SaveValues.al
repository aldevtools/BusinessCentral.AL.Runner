// SaveValues reports that the consumer app extends: corpus pull request 2736 measured the report's own app and one extension.
report 50836 "SVX Dep Saved"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "NB Row") { }
    }

    requestpage
    {
        SaveValues = true;
        layout { area(Content) { } }
    }
}

report 50837 "SVX Dep Two"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "NB Row") { }
    }

    requestpage
    {
        SaveValues = true;
        layout { area(Content) { } }
    }
}

reportextension 50838 "SVX Dep Two Owner" extends "SVX Dep Two"
{
    requestpage { layout { addlast(Content) { field(OwnerFlag; OwnerFlag) { ApplicationArea = All; } } } }

    trigger OnPreReport()
    begin
    end;

    var
        OwnerFlag: Boolean;
}
