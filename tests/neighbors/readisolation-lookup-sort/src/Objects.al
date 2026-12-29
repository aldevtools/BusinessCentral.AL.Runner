table 76000 "RIN Header"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Posting Date"; Date) { }
        field(3; "Customer No."; Code[20]) { }
        field(4; "Changed At"; DateTime) { }
        field(5; Released; Boolean) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 76001 "RIN Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Document No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; "Item No."; Code[20]) { }
        field(4; "Posting Date"; Date)
        {
            FieldClass = FlowField;
            CalcFormula = lookup("RIN Header"."Posting Date" where("No." = field("Document No.")));
        }
        field(5; "Customer No."; Code[20])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("RIN Header"."Customer No." where("No." = field("Document No.")));
        }
        field(6; "Changed At"; DateTime)
        {
            FieldClass = FlowField;
            CalcFormula = lookup("RIN Header"."Changed At" where("No." = field("Document No.")));
        }
        field(7; Released; Boolean)
        {
            FieldClass = FlowField;
            CalcFormula = lookup("RIN Header".Released where("No." = field("Document No.")));
        }
    }
    keys { key(PK; "Document No.", "Line No.") { Clustered = true; } }
}

tableextension 76002 "RIN Line Ext" extends "RIN Line"
{
    fields
    {
        field(76000; "Ext Date"; Date)
        {
            FieldClass = FlowField;
            CalcFormula = lookup("RIN Header"."Posting Date" where("No." = field("Document No.")));
        }
    }
}
