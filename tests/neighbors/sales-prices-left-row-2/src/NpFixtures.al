table 50500 "NP Price"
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

table 50502 "NP Log"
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

table 50504 "NP Item"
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

codeunit 50503 "NP Log Mgt"
{
    // The log lives in memory: a database write inside a TryFunction is an error on BC.
    SingleInstance = true;

    var
        Lines: Text;

    procedure Add(Value: Text)
    begin
        if Lines <> '' then
            Lines += ';';
        Lines += CopyStr(Value, 1, 250);
    end;

    procedure Take() Result: Text
    begin
        Result := Lines;
        Lines := '';
    end;

    // Rows in key order. X0 I1 Customer C1; R1 I1 expired, R2 and R3 valid, R4 future; Q1 I2 expired, Q2 I2 future.
    procedure Seed()
    var
        Price: Record "NP Price";
        Item: Record "NP Item";
        ItemNo: Text;
    begin
        Lines := '';
        Price.DeleteAll();
        Item.DeleteAll();
        foreach ItemNo in 'I1,I2'.Split(',') do begin
            Item."No." := CopyStr(ItemNo, 1, 20);
            Item.Insert();
        end;
        AddRow('X0', 'I1', 0, 'C1', -20, 0, 5);
        AddRow('R1', 'I1', 2, '', -10, -5, 5);
        AddRow('R2', 'I1', 2, '', -3, 0, 10);
        AddRow('R3', 'I1', 2, '', -1, 5, 10);
        AddRow('R4', 'I1', 2, '', 5, 0, 5);
        AddRow('Q1', 'I2', 2, '', -10, -5, 5);
        AddRow('Q2', 'I2', 2, '', 3, 0, 5);
    end;

    local procedure AddRow(Tag: Code[10]; ItemNo: Code[20]; SalesType: Integer; SalesCode: Code[20]; StartOffset: Integer; EndOffset: Integer; UnitPrice: Decimal)
    var
        Price: Record "NP Price";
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
