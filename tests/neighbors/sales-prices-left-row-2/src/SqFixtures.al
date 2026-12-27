table 50100 "SQ Price"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Item No."; Code[20]) { }
        field(2; "Sales Type"; Option) { OptionMembers = Customer,"Customer Price Group","All Customers",Campaign; }
        field(3; "Sales Code"; Code[20]) { }
        field(4; "Starting Date"; Date) { }
        field(5; "Unit Price"; Decimal) { }
        field(6; "Ending Date"; Date) { }
        field(7; "Minimum Quantity"; Decimal) { }
        field(8; Tag; Code[10]) { }
    }
    keys
    {
        key(PK; "Item No.", "Sales Type", "Sales Code", "Starting Date", "Minimum Quantity") { Clustered = true; }
    }
}

tableextension 50101 "SQ Price Ext" extends "SQ Price"
{
    fields
    {
        field(50101; "SQ Extra A"; Decimal) { DataClassification = SystemMetadata; }
        field(50109; "SQ Item Count"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("SQ Item" where("No." = field("Item No.")));
        }
        field(50102; "SQ Extra B"; Boolean) { DataClassification = SystemMetadata; }
    }
}

table 50102 "SQ Log"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; Line; Text[250]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50104 "SQ Item"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

codeunit 50103 "SQ Log Mgt"
{
    procedure Add(Value: Text)
    var
        Log: Record "SQ Log";
    begin
        Log.Line := CopyStr(Value, 1, 250);
        Log.Insert();
    end;

    procedure Take() Result: Text
    var
        Log: Record "SQ Log";
    begin
        if Log.FindSet() then
            repeat
                if Result <> '' then
                    Result += ';';
                Result += Log.Line;
            until Log.Next() = 0;
        Log.DeleteAll();
    end;

    procedure Clear()
    var
        Log: Record "SQ Log";
    begin
        Log.DeleteAll();
    end;

    // Rows in key order. W = WorkDate. W0 I0 expired; X0 I1 Customer C1; R1 I1 expired, R2 and R3 valid, R4 future; Q1 I2 expired,
    // Q2 I2 future; T1 I3 valid. Unit Price 10 on R2, R3 and T1, else 5.
    procedure Seed()
    var
        Price: Record "SQ Price";
        Item: Record "SQ Item";
        ItemNo: Text;
    begin
        Price.DeleteAll();
        Item.DeleteAll();
        foreach ItemNo in 'I0,I1,I2,I3'.Split(',') do begin
            Item."No." := CopyStr(ItemNo, 1, 20);
            Item.Insert();
        end;
        AddRow('W0', 'I0', 2, '', -30, -20, 5);
        AddRow('X0', 'I1', 0, 'C1', -20, 0, 5);
        AddRow('R1', 'I1', 2, '', -10, -5, 5);
        AddRow('R2', 'I1', 2, '', -3, 0, 10);
        AddRow('R3', 'I1', 2, '', -1, 5, 10);
        AddRow('R4', 'I1', 2, '', 5, 0, 5);
        AddRow('Q1', 'I2', 2, '', -10, -5, 5);
        AddRow('Q2', 'I2', 2, '', 3, 0, 5);
        AddRow('T1', 'I3', 2, '', -2, 0, 10);
    end;

    local procedure AddRow(Tag: Code[10]; ItemNo: Code[20]; SalesType: Integer; SalesCode: Code[20]; StartOffset: Integer; EndOffset: Integer; UnitPrice: Decimal)
    var
        Price: Record "SQ Price";
    begin
        Price.Tag := Tag;
        Price."Item No." := ItemNo;
        Price."Sales Type" := SalesType;
        Price."Sales Code" := SalesCode;
        Price."Starting Date" := WorkDate() + StartOffset;
        if EndOffset <> 0 then
            Price."Ending Date" := WorkDate() + EndOffset;
        Price."Unit Price" := UnitPrice;
        Price.Insert();
    end;
}
