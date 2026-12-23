// Fixture of tests/al-language/table-objects/extensions/cross-app-order (cross-app table extension order probe, runner PR 10793).

codeunit 65003 "LT TX Log"
{
    SingleInstance = true;
    var
        Text1: Text;
    procedure Add(Tag: Text)
    begin
        if Text1 <> '' then
            Text1 += ' ';
        Text1 += Tag;
    end;
    procedure Take() Result: Text
    begin
        Result := Text1;
        Text1 := '';
    end;
}

codeunit 65004 "LT TX Bulk Log"
{
    SingleInstance = true;
    var
        Text1: Text;
    procedure Add(Tag: Text)
    begin
        if Text1 <> '' then
            Text1 += ' ';
        Text1 += Tag;
    end;
    procedure Take() Result: Text
    begin
        Result := Text1;
        Text1 := '';
    end;
}

table 65005 "LT TX Log"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
        field(4; Note; Text[80]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 65006 "LT TX Set"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
        field(4; Note; Text[80]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 65007 "LT TX Err"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
        field(4; Note; Text[80]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 65008 "LT TX Ord"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
        field(4; Note; Text[80]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 65009 "LT TX Val"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
        field(4; Note; Text[80]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 65010 "LT TX B1"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
        field(4; Note; Text[80]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

table 65011 "LT TX B2"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
        field(4; Note; Text[80]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

table 65012 "LT TX B3"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
        field(4; Note; Text[80]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

table 65013 "LT TX B6"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
        field(4; Note; Text[80]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

table 65014 "LT TX B7"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
        field(4; Note; Text[80]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

table 65015 "LT TX B8"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
        field(4; Note; Text[80]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

tableextension 65024 "LT TX T B1 Ext" extends "LT TX B1"
{
    var
        Log: Codeunit "LT TX Bulk Log";
    trigger OnModify()
    begin
        Log.Add('T.OM rk=' + Rec.CurrentKey + ' xk=' + xRec.CurrentKey);
    end;
    trigger OnDelete()
    begin
        Log.Add('T.OD rf=' + Rec.GetFilters);
    end;
}

tableextension 65025 "LT TX T B2 Ext" extends "LT TX B2"
{
    var
        Log: Codeunit "LT TX Bulk Log";
    trigger OnModify()
    begin
        Log.Add('T.OM rk=' + Rec.CurrentKey + ' xk=' + xRec.CurrentKey);
    end;
    trigger OnDelete()
    begin
        Log.Add('T.OD rf=' + Rec.GetFilters);
    end;
}

tableextension 65026 "LT TX T B3 Ext" extends "LT TX B3"
{
    var
        Log: Codeunit "LT TX Bulk Log";
    trigger OnModify()
    begin
        Log.Add('T.OM rk=' + Rec.CurrentKey + ' xk=' + xRec.CurrentKey);
    end;
    trigger OnDelete()
    begin
        Log.Add('T.OD rf=' + Rec.GetFilters);
    end;
}

tableextension 65027 "LT TX T B6 Ext" extends "LT TX B6"
{
    var
        Log: Codeunit "LT TX Bulk Log";
    trigger OnModify()
    begin
        Log.Add('T.OM rk=' + Rec.CurrentKey + ' xk=' + xRec.CurrentKey);
    end;
    trigger OnDelete()
    begin
        Log.Add('T.OD rf=' + Rec.GetFilters);
    end;
}


codeunit 65037 "LT TX Mx Log"
{
    SingleInstance = true;
    var
        Text1: Text;
    procedure Add(Tag: Text)
    begin
        if Text1 <> '' then
            Text1 += ' ';
        Text1 += Tag;
    end;
    procedure Take() Result: Text
    begin
        Result := Text1;
        Text1 := '';
    end;
}

table 65028 "LT TX K0"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 65029 "LT TX K1"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 65030 "LT TX K2"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 65031 "LT TX K3"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 65032 "LT TX K4"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 65033 "LT TX K5"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 65034 "LT TX K6"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 65035 "LT TX K7"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 65036 "LT TX K8"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}
