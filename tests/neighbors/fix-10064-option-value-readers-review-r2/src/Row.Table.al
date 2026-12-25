// Two da-DK files: the translation lookup is refused. A reader main serves keeps main's text and carries the
// assumption id (`translated-option-fieldref-value-text`).
table 91660 "TWF Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; K; Integer) { }
        field(2; Opt; Option)
        {
            OptionMembers = Draft,Posted;
            OptionCaption = 'Draft Src,Posted Src';
        }
    }
    keys { key(PK; K) { Clustered = true; } }
}
