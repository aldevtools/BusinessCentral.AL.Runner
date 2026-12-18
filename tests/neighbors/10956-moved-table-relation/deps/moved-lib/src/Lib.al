// A table of a dependency app; a Moved table of the main app names this app in MovedTo.
table 50000 "NB Lib Plain"
{
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}
