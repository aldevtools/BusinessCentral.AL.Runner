// Tables of another app, which the neighbor app extends (as Customer and Contact of Base Application).
table 50490 "NRC Cust" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
table 50491 "NRC Cont" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
table 50493 "NRC Cust2" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }
table 50494 "NRC Cont2" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { } } }

// A removed Code[10] field declared by this app, not by the neighbor app.
table 50492 "NRC Other Src"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(11; Removed; Code[10]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
    }
    keys { key(PK; "No.") { } }
}
