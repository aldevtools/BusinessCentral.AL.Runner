table 50100 "P36 ABCDEFGHIJ KLMNOPQRS TUVWXYZ abc"
{
    TableType = CDS;
    ExternalName = 't36';
    fields
    {
        field(1; Id; Guid) { ExternalName = 'id'; ExternalType = 'Uniqueidentifier'; ExternalAccess = Insert; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50101 "Short Cds"
{
    TableType = CDS;
    ExternalName = 'short';
    fields
    {
        field(1; Id; Guid) { ExternalName = 'id'; ExternalType = 'Uniqueidentifier'; ExternalAccess = Insert; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
