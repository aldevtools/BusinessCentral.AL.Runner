table 95600 "Neighbor SFF Parent"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; Id; Integer) { }
        field(2; SumAmount; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("Neighbor SFF Child".Amount where(ParentId = field(Id)));
        }
        field(3; HasChild; Boolean)
        {
            FieldClass = FlowField;
            CalcFormula = exist("Neighbor SFF Child" where(ParentId = field(Id)));
        }
        field(4; LargeSum; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("Neighbor SFF Child".Amount where(ParentId = field(Id), Amount = filter(> 11)));
        }
    }
    keys { key(PK; Id) { Clustered = true; } }

    procedure CountHere(): Integer
    begin
        exit(Count());
    end;
}

table 95601 "Neighbor SFF Child"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; Id; Integer) { }
        field(2; ParentId; Integer) { }
        field(3; Amount; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

permissionset 95600 "Neighbor SFF R"
{
    Assignable = true;
    Permissions = tabledata "Neighbor SFF Parent" = R;
}
