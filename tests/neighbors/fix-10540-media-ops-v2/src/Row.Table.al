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
        field(9; Nest; Text[100])
        {
            trigger OnValidate()
            var
                RecRef: RecordRef;
                FR: FieldRef;
                V: Variant;
            begin
                V := '{00000000-0000-0000-0000-000000000000}';
                RecRef.GetTable(Rec);
                FR := RecRef.Field(2);
                if NestAssigns then
                    FR.Validate := V
                else
                    FR.Validate(V);
            end;
        }
        field(10; NestAssigns; Boolean) { }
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
