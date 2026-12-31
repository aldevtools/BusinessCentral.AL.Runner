// CDS tables with short names only: main does not compile one with a longer name, and the tool needs a main run.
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

// Main compiles a long enum name.
enum 50102 "Long Enum ABCDEFGHIJ KLMNOPQRSTUVW"
{
    Extensible = true;
    Caption = 'Declared caption';
    value(0; A) { }
}

enum 50103 "Short Enum"
{
    Caption = 'A declared caption that is longer than thirty characters';
    value(0; A) { }
}

table 50104 "Enum Lookup"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Looked; Text[30])
        {
            FieldClass = FlowField;
            CalcFormula = lookup(AllObj."Object Name" where("Object Type" = const(Enum), "Object ID" = const(50102)));
        }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
