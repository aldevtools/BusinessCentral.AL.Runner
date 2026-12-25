table 77200 "NB RP Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 77203 "NB RP Side"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

report 77217 "NB RP Proc"
{
    UsageCategory = None;
    UseRequestPage = false;
    MaximumDatasetSize = 2;
    ProcessingOnly = true;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }
        }
    }
}
