// Invented tables: fields whose TableRelation names a table and no field, in the same app and in others (issue 10396).
table 50100 "NB RWF Box"
{
    fields { field(1; "Code"; Code[20]) { } field(2; Name; Text[50]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50101 "NB RWF Old Box"
{
    ObsoleteState = Pending;
    ObsoleteReason = 'Neighbor of issue 10396.';
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50110 "NB RWF Parcel"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Kind; Option) { OptionMembers = A,B; }
        field(10; Box; Code[20]) { TableRelation = "NB RWF Box"; }
        field(11; Vendor; Code[20]) { TableRelation = Vendor; }
        field(12; Currency; Code[10]) { TableRelation = Currency; }
        field(13; "Set ID"; Integer) { TableRelation = "Dimension Set Entry"; }
        field(14; "Vendor Named"; Code[20]) { TableRelation = Vendor."No."; }
        field(20; "Guid Source"; Guid) { TableRelation = "NB RWF Box"; }
        field(21; "Option Source"; Option) { OptionMembers = A,B; TableRelation = "NB RWF Box"; }
        field(22; "BigInteger Source"; BigInteger) { TableRelation = "Dimension Set Entry"; }
        field(23; "Two Wheres"; Code[20]) { TableRelation = Vendor where("Country/Region Code" = const('XX'), "Currency Code" = const('YY')); }
        field(24; "Old Field"; Code[20]) { TableRelation = Vendor; ObsoleteState = Pending; ObsoleteReason = 'Neighbor of issue 10396.'; }
        field(25; "Disabled Field"; Code[20]) { TableRelation = Vendor; Enabled = false; }
        field(26; "Own Table"; Code[20]) { TableRelation = "NB RWF Parcel"; }
        field(27; "Old Bin"; Code[20]) { TableRelation = "NBO Old Bin"; }
        field(28; "Hidden Bin"; Code[20]) { TableRelation = "NBO Hidden Bin"; }
        field(29; "Buffer Bin"; Code[20]) { TableRelation = "NBO Buffer Bin"; }
        field(30; "Old Box"; Code[20]) { TableRelation = "NB RWF Old Box"; }
        field(31; "Conditional"; Code[20]) { TableRelation = if (Kind = const(A)) Vendor where("Country/Region Code" = const('XX')) else Currency; }
        field(32; "User Guid"; Guid) { TableRelation = User; }
        field(33; "Filter Two Keys"; Code[20]) { FieldClass = FlowFilter; TableRelation = "Dimension Value" where("Dimension Code" = field("No.")); }
        field(34; "Old Box 10"; Code[10]) { TableRelation = "NB RWF Old Box"; }
        field(35; "Unread 10"; Code[10]) { TableRelation = "NB RWF Box" where(Name = filter('<>''')); }
        field(36; "Two Unread 10"; Code[10]) { TableRelation = "NB RWF Box" where(Name = filter('<>'''), "Code" = const('Y')); }
        field(37; "Unread 20"; Code[20]) { TableRelation = "NB RWF Box" where(Name = filter('<>''')); }
        field(38; "Two Unread 20"; Code[20]) { TableRelation = "NB RWF Box" where(Name = filter('<>'''), "Code" = const('Y')); }
        field(39; "MediaSet Source"; MediaSet) { TableRelation = "NB RWF Box"; }
        field(40; "Filter Branch"; Code[20]) { TableRelation = if (Kind = filter(A | B)) Vendor; }
        field(41; "CRM Guid"; Guid) { TableRelation = "CRM Account"; }
        // Kinds of where() that no family lists at their count (review of PR 10861, round 5, HIGH 1).
        field(42; "Four Filters"; Code[20]) { TableRelation = Vendor where("Country/Region Code" = filter('XX'), "Currency Code" = filter('YY'), "Vendor Posting Group" = filter('ZZ'), "Language Code" = filter('LL')); }
        field(43; "Two Field Wheres"; Code[20]) { TableRelation = "NB RWF Box" where(Name = field("No."), "Code" = field(Box)); }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50111 "NB RWF Own Shelf"
{
    fields { field(1; "No."; Code[20]) { } field(2; "No Relation 10"; Code[10]) { } field(3; "No Relation 20"; Code[20]) { } field(4; "Vendor Then Where"; Code[20]) { TableRelation = Vendor; } }
    keys { key(PK; "No.") { Clustered = true; } }
}

tableextension 50122 "NB RWF Own Shelf Ext" extends "NB RWF Own Shelf"
{
    fields
    {
        modify("No Relation 10") { TableRelation = "NB RWF Box"; }
        modify("No Relation 20") { TableRelation = "NB RWF Box"; }
        modify("Vendor Then Where") { TableRelation = "NB RWF Box" where(Name = const('X')); }
    }
}

table 50113 "NB RWF Hidden Box"
{
    Access = Internal;
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50112 "NB RWF Gone Parcel"
{
    ObsoleteState = Removed;
    ObsoleteReason = 'Neighbor of issue 10396.';
    fields { field(1; "No."; Code[20]) { } field(2; "Vendor Ref"; Code[20]) { TableRelation = Vendor; } }
    keys { key(PK; "No.") { Clustered = true; } }
}

tableextension 50120 "NB RWF Shelf Ext" extends "NBO Shelf"
{
    fields
    {
        field(50120; "Ext Vendor"; Code[20]) { TableRelation = Vendor; }
        field(50121; "Ext Bin"; Code[20]) { TableRelation = "NBO Bin"; }
        field(50123; "Ext Box"; Code[20]) { TableRelation = "NB RWF Box"; }
        field(50124; "Ext Hidden Box"; Code[20]) { TableRelation = "NB RWF Hidden Box"; }
        modify("No Relation") { TableRelation = "NB RWF Box"; }
        modify("Bin Code") { TableRelation = "NB RWF Box"; }
        modify("No Relation 10") { TableRelation = "NBO Bin"; }
        modify("No Relation 20") { TableRelation = "NBO Bin"; }
        modify("Bin Then Condition") { TableRelation = if ("No." = const('A')) "NB RWF Box"; }
        modify("No Relation Where") { TableRelation = "NB RWF Box" where(Name = const('X')); }
        modify("Bin Key Then Condition") { TableRelation = if ("No." = const('A')) "NB RWF Box"; }
        modify("Bin Alt Then Condition") { TableRelation = if ("No." = const('A')) "NB RWF Box"; }
        modify("Pending Move Then Condition") { TableRelation = if ("No." = const('A')) "NB RWF Box"; }
        modify("Crm Then Condition") { TableRelation = if ("No." = const('A')) "NBO Crm Bin"; }
    }
}

tableextension 50121 "NB RWF Old Shelf Ext" extends "NBO Old Shelf"
{
    fields { field(50122; "Ext Vendor"; Code[20]) { TableRelation = Vendor; } }
}
