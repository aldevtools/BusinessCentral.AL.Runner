table 50100 "WR Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Document No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; "Buy-from Vendor No."; Code[20]) { }
        field(4; "No."; Code[20]) { }
        field(5; "Planned Receipt Date"; Date) { }
        field(6; Tag; Code[10]) { }
    }
    keys
    {
        key(PK; "Document No.", "Line No.") { Clustered = true; }
    }
}

tableextension 50101 "WR Line Ext" extends "WR Line"
{
    fields
    {
        field(50101; "WR Container No."; Code[20]) { DataClassification = SystemMetadata; }
    }
}

codeunit 50102 "WR Log"
{
    SingleInstance = true;

    var
        Buffer: Text;

    procedure Add(Token: Text)
    begin
        if Buffer <> '' then
            Buffer += ' ';
        Buffer += Token;
    end;

    procedure Take() Result: Text
    begin
        Result := Buffer;
        Buffer := '';
    end;

    procedure Reset()
    begin
        Buffer := '';
    end;
}
