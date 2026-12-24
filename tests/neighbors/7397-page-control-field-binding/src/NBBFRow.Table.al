table 77310 "NB BF Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Amount; Decimal) { Caption = 'Row Amount Cap'; }
        field(3; Description; Text[50]) { Caption = 'Row Desc Cap'; }
        field(4; "Unit Code"; Code[10]) { Caption = 'Row Unit Cap'; }
        field(5; Qty; Integer) { Caption = 'Row Qty Cap'; }
        field(6; Active; Boolean) { }
        field(7; "Due Date"; Date) { }
        field(8; Total; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NB BF Row".Amount where("No." = field("No.")));
        }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        Amount := 100;
        Description := 'rec desc';
        "Unit Code" := 'RECU';
        Qty := 5;
        Active := true;
        "Due Date" := 20260102D;
    end;
}

tableextension 77311 "NB BF Row Ext" extends "NB BF Row"
{
    fields
    {
        field(77310; "Ext Amount"; Decimal) { InitValue = 7; }
    }
}

table 77344 "NB BF Proc Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Amount; Decimal) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

tableextension 77345 "NB BF Proc Row Ext" extends "NB BF Proc Row"
{
    procedure Amount(): Decimal
    begin
        exit(1);
    end;
}
