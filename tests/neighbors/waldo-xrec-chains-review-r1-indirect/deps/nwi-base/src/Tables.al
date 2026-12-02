// Stand-ins for Base Application's Sales Header and Sales Line under their ids and names, in an app that is not Base
// Application: chain A of corpus PR 1837 ran on Base Application's tables only, so the test keeps main's answer here. It runs
// unchanged against Base Application when the app files name it instead of this app (the per-fact runs of the pull request).
table 36 "Sales Header"
{
    fields
    {
        field(1; "Document Type"; Option) { OptionMembers = Quote,Order; }
        field(3; "No."; Code[20]) { }
    }
    keys
    {
        key(PK; "Document Type", "No.") { Clustered = true; }
    }
}

table 37 "Sales Line"
{
    fields
    {
        field(1; "Document Type"; Option) { OptionMembers = Quote,Order; }
        field(3; "Document No."; Code[20]) { }
        field(4; "Line No."; Integer) { }
        field(5; Type; Option) { OptionMembers = " ","G/L Account"; }
        field(6; "No."; Code[20]) { }
        field(11; Description; Text[100]) { }
        field(12; "Description 2"; Text[50]) { }
        field(15; Quantity; Decimal) { }
        field(53; "Reserved Quantity"; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("Sales Line".Quantity where("Document No." = field("Document No.")));
        }
    }
    keys
    {
        key(PK; "Document Type", "Document No.", "Line No.") { Clustered = true; }
    }
}
