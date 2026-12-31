enum 78750 "BE Space First"
{
    Extensible = true;

    value(0; None) { Caption = ' '; }
    value(1; Last) { Caption = 'Last cap'; }
}

enum 78751 "BE Empty Mid"
{
    value(0; First) { Caption = 'First cap'; }
    value(1; None) { Caption = ''; }
    value(2; Last) { Caption = 'Last cap'; }
}

enum 78752 "BE Two Blank"
{
    value(0; None) { Caption = ''; }
    value(1; Other) { Caption = ' '; }
    value(2; Last) { Caption = 'Last cap'; }
}

enum 78753 "BE Extended"
{
    Extensible = true;

    value(0; None) { Caption = ' '; }
    value(1; Last) { Caption = 'Last cap'; }
}

enumextension 78754 "BE Extended Ext" extends "BE Extended"
{
    value(10; Added) { Caption = 'Added cap'; }
}

table 78755 "BE Row"
{
    DataClassification = SystemMetadata;
    TableType = Temporary;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Enum "BE Space First") { }
    }

    keys { key(PK; Id) { Clustered = true; } }
}
