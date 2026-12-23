table 52700 "NB BLK Bulk"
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

tableextension 52701 "NB BLK T Ext" extends "NB BLK Bulk"
{
    trigger OnModify()
    var
        Log: Codeunit "NB BLK Log";
    begin
        Log.Add('T.OM rk=' + Rec.CurrentKey + ' xk=' + xRec.CurrentKey);
    end;
}

codeunit 52702 "NB BLK Log"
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
