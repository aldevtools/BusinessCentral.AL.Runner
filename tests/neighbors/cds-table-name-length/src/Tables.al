// Short names only: main does not compile a CDS table with a longer one, and the tool needs a main run.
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
