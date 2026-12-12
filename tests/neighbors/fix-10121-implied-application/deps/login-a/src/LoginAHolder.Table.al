// A stand-in for an app of the workspace that the app under test declares (Login A of corpus PR 1869).
table 50300 "NB Login A Holder"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Value; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}
