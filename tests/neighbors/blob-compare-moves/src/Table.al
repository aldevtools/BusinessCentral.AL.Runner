table 50821 "NB Move Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Bin; Blob) { }
        field(4; BinU; Blob) { Compressed = false; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

tableextension 50822 "NB Move Row Ext" extends "NB Move Row"
{
    fields
    {
        field(50821; BinE; Blob) { }
    }
}

