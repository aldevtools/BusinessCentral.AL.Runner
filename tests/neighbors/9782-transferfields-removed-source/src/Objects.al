enum 50400 "NTR Kind" { Extensible = false; value(0; None) { } value(1; Alpha) { } value(2; Beta) { } }
enum 50401 "NTR Other Kind" { Extensible = false; value(0; None) { } value(1; Alpha) { } value(2; Beta) { } }

table 50400 "NTR Src"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(5; Opt; Option) { OptionMembers = None,Alpha,Beta; ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(6; Kind; Enum "NTR Kind") { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(7; Num; Integer) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50401 "NTR Tgt"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(5; Opt; Option) { OptionMembers = None,Alpha,Beta; }
        field(6; Kind; Enum "NTR Kind") { }
        field(7; Num; Integer) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50402 "NTR Tgt Fewer"
{
    fields { field(1; "No."; Code[20]) { } field(5; Opt; Option) { OptionMembers = None,Alpha; } field(9; Keep; Integer) { } }
    keys { key(PK; "No.") { } }
}

table 50403 "NTR Tgt More"
{
    fields { field(1; "No."; Code[20]) { } field(5; Opt; Option) { OptionMembers = None,Alpha,Beta,Gamma; } field(9; Keep; Integer) { } }
    keys { key(PK; "No.") { } }
}

table 50404 "NTR Tgt Other Names"
{
    fields { field(1; "No."; Code[20]) { } field(5; Opt; Option) { OptionMembers = None,Red,Blue; } field(9; Keep; Integer) { } }
    keys { key(PK; "No.") { } }
}

table 50405 "NTR Tgt Code20"
{
    fields { field(1; "No."; Code[20]) { } field(5; Opt; Code[20]) { } field(9; Keep; Integer) { } }
    keys { key(PK; "No.") { } }
}

table 50406 "NTR Tgt Other Enum"
{
    fields { field(1; "No."; Code[20]) { } field(6; Kind; Enum "NTR Other Kind") { } field(9; Keep; Integer) { } }
    keys { key(PK; "No.") { } }
}

table 50407 "NTR Src Live Tgt Removed"
{
    fields { field(1; "No."; Code[20]) { } field(5; Opt; Option) { OptionMembers = None,Alpha,Beta; } field(9; Keep; Integer) { } }
    keys { key(PK; "No.") { } }
}

table 50408 "NTR Tgt Removed"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(5; Opt; Option) { OptionMembers = None,Alpha,Beta; ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
