// A live table of a dependency app: the table of the main app of the same name is Moved and finds this one in view.
table 50000 "NB Twin"
{
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}
