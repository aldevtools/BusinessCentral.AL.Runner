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

// Review round 1: member lists and enums next to the measured ones (corpus PR 1743, TransferFieldsRemovedOption.al:16-18,
// :142-149).
table 50409 "NTR Tgt Other Order"
{
    fields { field(1; "No."; Code[20]) { } field(5; Opt; Option) { OptionMembers = None,Beta,Alpha; } field(9; Keep; Integer) { } }
    keys { key(PK; "No.") { } }
}

table 50410 "NTR Tgt Partial Overlap"
{
    fields { field(1; "No."; Code[20]) { } field(5; Opt; Option) { OptionMembers = None,Alpha,Blue; } field(9; Keep; Integer) { } }
    keys { key(PK; "No.") { } }
}

table 50411 "NTR Tgt Other First"
{
    fields { field(1; "No."; Code[20]) { } field(5; Opt; Option) { OptionMembers = Zero,Red,Blue; } field(9; Keep; Integer) { } }
    keys { key(PK; "No.") { } }
}

enum 50402 "NTR Open Kind" { Extensible = true; value(0; None) { } value(1; Alpha) { } }
enum 50403 "NTR Default Kind" { value(0; None) { } value(1; Alpha) { } }
enumextension 50404 "NTR Dep Open Ext" extends "NTR Dep Open Kind" { value(10; Extra) { } }

table 50412 "NTR Src Open Enum"
{
    fields { field(1; "No."; Code[20]) { } field(6; Kind; Enum "NTR Open Kind") { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } }
    keys { key(PK; "No.") { } }
}

table 50413 "NTR Tgt Open Enum"
{
    fields { field(1; "No."; Code[20]) { } field(6; Kind; Enum "NTR Open Kind") { } }
    keys { key(PK; "No.") { } }
}

table 50414 "NTR Src Default Enum"
{
    fields { field(1; "No."; Code[20]) { } field(6; Kind; Enum "NTR Default Kind") { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } }
    keys { key(PK; "No.") { } }
}

table 50415 "NTR Tgt Default Enum"
{
    fields { field(1; "No."; Code[20]) { } field(6; Kind; Enum "NTR Default Kind") { } }
    keys { key(PK; "No.") { } }
}

table 50416 "NTR Src Dep Enum"
{
    fields { field(1; "No."; Code[20]) { } field(6; Kind; Enum "NTR Dep Kind") { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } }
    keys { key(PK; "No.") { } }
}

table 50417 "NTR Tgt Dep Enum"
{
    fields { field(1; "No."; Code[20]) { } field(6; Kind; Enum "NTR Dep Kind") { } }
    keys { key(PK; "No.") { } }
}

table 50418 "NTR Src Extended Enum"
{
    fields { field(1; "No."; Code[20]) { } field(6; Kind; Enum "NTR Dep Open Kind") { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; } }
    keys { key(PK; "No.") { } }
}

table 50419 "NTR Tgt Extended Enum"
{
    fields { field(1; "No."; Code[20]) { } field(6; Kind; Enum "NTR Dep Open Kind") { } }
    keys { key(PK; "No.") { } }
}
