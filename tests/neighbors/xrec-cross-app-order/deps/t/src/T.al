// The table whose extensions two other apps add, and the log they write to.
table 50600 "NB XCO Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Qty; Integer) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

codeunit 50601 "NB XCO Log"
{
    SingleInstance = true;

    var
        Text: Text;

    procedure Reset()
    begin
        Text := '';
    end;

    procedure Add(Entry: Text)
    begin
        Text += Entry + ';';
    end;

    procedure Taken(): Text
    begin
        exit(Text);
    end;
}
