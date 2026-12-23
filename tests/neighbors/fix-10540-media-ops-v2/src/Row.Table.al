table 69170 "NM Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
        field(4; Src; Blob) { }
        field(5; Txt; Text[100]) { }
        field(6; G; Guid) { }
        field(7; Trig; Media)
        {
            trigger OnValidate()
            begin
                Txt := 'validated';
            end;
        }
        field(8; Cd; Code[50]) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}
