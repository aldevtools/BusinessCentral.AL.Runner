table 50460 "NRC Src"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(5; Removed; Code[10]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(6; Long; Code[20]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(7; LongText; Text[140]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50461 "NRC Tgt"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(5; C20; Code[20]) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50467 "NRC Tgt Long" { fields { field(1; "No."; Code[20]) { } field(6; Long; Code[20]) { } } keys { key(PK; "No.") { } } }
table 50462 "NRC Tgt C10" { fields { field(1; "No."; Code[20]) { } field(5; F; Code[10]) { } field(9; Keep; Integer) { } } keys { key(PK; "No.") { } } }
table 50463 "NRC Tgt C5" { fields { field(1; "No."; Code[20]) { } field(5; F; Code[5]) { } field(9; Keep; Integer) { } } keys { key(PK; "No.") { } } }
table 50464 "NRC Tgt T30" { fields { field(1; "No."; Code[20]) { } field(5; F; Text[30]) { } field(9; Keep; Integer) { } } keys { key(PK; "No.") { } } }
table 50465 "NRC Tgt T50" { fields { field(1; "No."; Code[20]) { } field(5; F; Text[50]) { } field(9; Keep; Integer) { } } keys { key(PK; "No.") { } } }
table 50468 "NRC Tgt P140"
{
    fields { field(1; "No."; Code[20]) { } field(7; F; Text[140]) { ObsoleteState = Pending; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } }
    keys { key(PK; "No.") { } }
}
table 50469 "NRC Tgt Date" { fields { field(1; "No."; Code[20]) { } field(7; F; Date) { } } keys { key(PK; "No.") { } } }
table 50466 "NRC Tgt Int" { fields { field(1; "No."; Code[20]) { } field(5; F; Integer) { } field(9; Keep; Integer) { } } keys { key(PK; "No.") { } } }

tableextension 50460 "NRC Cust Ext" extends "NRC Cust"
{
    fields { field(50000; "Company No."; Code[10]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } }
}

tableextension 50461 "NRC Cont Ext" extends "NRC Cont"
{
    fields { field(50000; "Prior No."; Code[20]) { } }
}
