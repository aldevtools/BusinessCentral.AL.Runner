table 50460 "NRC Src"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(9; Keep; Integer) { }
        field(11; C10; Code[10]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(12; C20; Code[20]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(13; T30; Text[30]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(14; T140; Text[140]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(15; T50; Text[50]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(20; Parent; Code[20]) { TableRelation = "NRC Parent"; }
    }
    keys { key(PK; "No.") { } }
}

// A parent whose Rename rewrites the referencing rows of NRC Src (`propagate_rename`), which the write log does not hold.
table 50475 "NRC Parent" { fields { field(1; "No."; Code[20]) { } } keys { key(PK; "No.") { } } }

table 50461 "NRC T11 C5" { fields { field(1; "No."; Code[20]) { } field(9; Keep; Integer) { } field(11; F; Code[5]) {  } } keys { key(PK; "No.") { } } }
table 50462 "NRC T12 C250" { fields { field(1; "No."; Code[20]) { } field(9; Keep; Integer) { } field(12; F; Code[250]) {  } } keys { key(PK; "No.") { } } }
table 50463 "NRC T13 Text5" { fields { field(1; "No."; Code[20]) { } field(9; Keep; Integer) { } field(13; F; Text[5]) {  } } keys { key(PK; "No.") { } } }
table 50464 "NRC T14 Text2048" { fields { field(1; "No."; Code[20]) { } field(9; Keep; Integer) { } field(14; F; Text[2048]) {  } } keys { key(PK; "No.") { } } }
table 50465 "NRC T11 Text2048 Pending" { fields { field(1; "No."; Code[20]) { } field(9; Keep; Integer) { } field(11; F; Text[2048]) { ObsoleteState = Pending; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } } keys { key(PK; "No.") { } } }
table 50466 "NRC T11 Text2048" { fields { field(1; "No."; Code[20]) { } field(9; Keep; Integer) { } field(11; F; Text[2048]) {  } } keys { key(PK; "No.") { } } }
table 50467 "NRC T14 Text2048 Pending" { fields { field(1; "No."; Code[20]) { } field(9; Keep; Integer) { } field(14; F; Text[2048]) { ObsoleteState = Pending; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } } keys { key(PK; "No.") { } } }
table 50468 "NRC T11 C20" { fields { field(1; "No."; Code[20]) { } field(9; Keep; Integer) { } field(11; F; Code[20]) {  } } keys { key(PK; "No.") { } } }
table 50469 "NRC T11 Text30" { fields { field(1; "No."; Code[20]) { } field(9; Keep; Integer) { } field(11; F; Text[30]) {  } } keys { key(PK; "No.") { } } }
table 50470 "NRC T11 Int" { fields { field(1; "No."; Code[20]) { } field(9; Keep; Integer) { } field(11; F; Integer) {  } } keys { key(PK; "No.") { } } }
table 50471 "NRC T15 C5" { fields { field(1; "No."; Code[20]) { } field(9; Keep; Integer) { } field(15; F; Code[5]) {  } } keys { key(PK; "No.") { } } }
table 50472 "NRC T14 Text50" { fields { field(1; "No."; Code[20]) { } field(9; Keep; Integer) { } field(14; F; Text[50]) {  } } keys { key(PK; "No.") { } } }
table 50473 "NRC T11 Date" { fields { field(1; "No."; Code[20]) { } field(9; Keep; Integer) { } field(11; F; Date) {  } } keys { key(PK; "No.") { } } }

table 50474 "NRC T11 C10" { fields { field(1; "No."; Code[20]) { } field(9; Keep; Integer) { } field(11; F; Code[10]) { } } keys { key(PK; "No.") { } } }

tableextension 50460 "NRC Cust Ext" extends "NRC Cust"
{
    fields { field(50000; "Company No."; Code[20]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } }
}

tableextension 50461 "NRC Cont Ext" extends "NRC Cont"
{
    fields { field(50000; "Prior No."; Code[20]) { } }
}

// The shape of the issue: Customer's removed Code[10] extension field into Contact's live Code[20] one.
tableextension 50462 "NRC Cust2 Ext" extends "NRC Cust2"
{
    fields { field(50000; "Company No."; Code[10]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } }
}

tableextension 50463 "NRC Cont2 Ext" extends "NRC Cont2"
{
    fields { field(50000; "Prior No."; Code[20]) { } }
}
