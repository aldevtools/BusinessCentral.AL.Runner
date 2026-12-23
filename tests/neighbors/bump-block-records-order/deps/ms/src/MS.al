table 51690 "NB BBR Ms Own"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

tableextension 51691 "NB BBR MS Own Ext" extends "NB BBR Ms Own"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('MS.OnInsert');
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('MS.OnModify');
    end;
}

