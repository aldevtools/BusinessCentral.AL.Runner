table 51700 "NB BBR Chain"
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

table 51701 "NB BBR Sib"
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

table 51702 "NB BBR Own"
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

table 51703 "NB BBR Partial"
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

table 51704 "NB BBR Two"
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

table 51705 "NB BBR Dwn"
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

tableextension 51710 "NB BBR T Own Ext" extends "NB BBR Own"
{
    trigger OnInsert()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('T.OnInsert');
    end;

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('T.OnModify');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('T.OnDelete');
    end;

    trigger OnBeforeRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('T.OnBeforeRename');
    end;

    trigger OnRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('T.OnRename');
    end;

    trigger OnAfterRename()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('T.OnAfterRename');
    end;
}

tableextension 51711 "NB BBR T Dwn Ext" extends "NB BBR Dwn"
{
    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('T.OnModify');
    end;
}

codeunit 51720 "NB BBR Log"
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

table 51706 "NB BBR SibSet"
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
    }
}

table 51707 "NB BBR SibErr"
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
    }
}

table 51708 "NB BBR ValSet"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Name; Text[30]) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

table 51709 "NB BBR ValPart"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Name; Text[30]) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

table 51710 "NB BBR ZIns0"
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

table 51711 "NB BBR ZIns1"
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

table 51712 "NB BBR ZIns2"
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

table 51713 "NB BBR MixMod"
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

table 51714 "NB BBR MixBef"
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

table 51715 "NB BBR ChainFld"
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
    }
}

table 51716 "NB BBR ChainDecl"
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
    }
}

table 51717 "NB BBR ChainPart"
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
    }
}

table 51718 "NB BBR Three"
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
    }
}

table 51740 "NB BBR Four"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Name; Text[30]) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

table 51741 "NB BBR ThreeRev"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Name; Text[30]) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

table 51742 "NB BBR ThreeOwn"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Name; Text[30]) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

tableextension 51761 "NB BBR T Own1" extends "NB BBR ThreeOwn"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('O1.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('O1.A');
            end;
        }
    }
}

tableextension 51762 "NB BBR T Own2" extends "NB BBR ThreeOwn"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('O2.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('O2.A');
            end;
        }
    }
}

tableextension 51763 "NB BBR T Own3" extends "NB BBR ThreeOwn"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('O3.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('O3.A');
            end;
        }
    }
}

table 51743 "NB BBR FourOwn"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Name; Text[30]) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

tableextension 51774 "NB BBR T Foura" extends "NB BBR FourOwn"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('Ta.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('Ta.A');
            end;
        }
    }

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('Ta.M');
    end;
}

tableextension 51773 "NB BBR T Fourb" extends "NB BBR FourOwn"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('Tb.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('Tb.A');
            end;
        }
    }

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('Tb.M');
    end;
}

tableextension 51772 "NB BBR T Fourc" extends "NB BBR FourOwn"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('Tc.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('Tc.A');
            end;
        }
    }

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('Tc.M');
    end;
}

tableextension 51771 "NB BBR T Fourd" extends "NB BBR FourOwn"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('Td.B');
            end;

            trigger OnAfterValidate()
            var
                Log: Codeunit "NB BBR Log";
            begin
                Log.Add('Td.A');
            end;
        }
    }

    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('Td.M');
    end;
}

table 51744 "NB BBR RevMix"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Name; Text[30]) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}
