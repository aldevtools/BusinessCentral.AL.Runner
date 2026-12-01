// A removed source field in another app than the target table.
table 50450 "NTR Other Src"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(5; Opt; Option) { OptionMembers = None,Alpha,Beta; ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

// Enums of another app than the tables of the main app: one closed, one open that the main app extends.
enum 50451 "NTR Dep Kind" { Extensible = false; value(0; None) { } value(1; Alpha) { } }
enum 50452 "NTR Dep Open Kind" { Extensible = true; value(0; None) { } value(1; Alpha) { } }
