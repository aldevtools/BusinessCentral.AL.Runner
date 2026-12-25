table 77240 "NB RI Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }

    keys
    {
        key(PK; Id) { }
    }
}

table 77241 "NB RI Side"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }

    keys
    {
        key(PK; Id) { }
    }
}

report 77242 "NB RI Both"
{
    UsageCategory = None;
    UseRequestPage = false;
    InherentPermissions = X;
    InherentEntitlements = X;
    ProcessingOnly = true;

    dataset
    {
        dataitem(R; "NB RI Row")
        {
            column(Id; Id) { }
        }
    }

    trigger OnPostReport()
    var
        Side: Record "NB RI Side";
    begin
        Side.Id := 1;
        Side.Insert();
    end;
}

report 77243 "NB RI Save"
{
    UsageCategory = None;
    UseRequestPage = false;
    InherentPermissions = X;

    dataset
    {
        dataitem(R; "NB RI Row")
        {
            column(Id; Id) { }
        }
    }
}
