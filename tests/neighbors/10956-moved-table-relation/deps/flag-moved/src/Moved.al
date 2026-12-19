namespace NbFlag;

table 50250 "NB Flag Row"
{
    ObsoleteState = Moved;
    ObsoleteReason = 'Moved to the live app.';
    ObsoleteTag = '1.0';
    MovedTo = '1a2b3c4d-0001-4a5b-8c6d-7e8f9a0b1c01';
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}
