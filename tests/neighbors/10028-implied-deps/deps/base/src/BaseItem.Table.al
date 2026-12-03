// A stand-in for a table of Base Application: the app the stand-in Application aggregate depends on.
table 50290 "NB Base Item"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Description; Text[50]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}
