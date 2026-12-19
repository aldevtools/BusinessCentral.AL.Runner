namespace NbFlag;

// The live table of the name: an app that main does not see on BC (`flag-mid` does not propagate its dependencies).
table 50200 "NB Flag Row"
{
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}
