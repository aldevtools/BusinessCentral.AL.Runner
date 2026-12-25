// A second table: a unit the en-US file alone has, a short translated list, a blank entry, a field no file has.
table 91601 "OVR Fallback Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; K; Integer) { }
        field(2; Opt; Option)
        {
            Caption = 'Opt Src';
            OptionMembers = Draft,Posted;
            OptionCaption = 'Draft Src,Posted Src';
        }
        field(3; Short; Option)
        {
            Caption = 'Short Src';
            OptionMembers = Aa,Bb,Cc;
            OptionCaption = 'A Src,B Src,C Src';
        }
        field(4; Blank; Option)
        {
            Caption = 'Blank Src';
            OptionMembers = Aa,Bb,Cc;
            OptionCaption = 'A Src,B Src,C Src';
        }
        field(5; NoUnit; Option)
        {
            Caption = 'NoUnit Src';
            OptionMembers = One,Two;
            OptionCaption = 'One Src,Two Src';
        }
    }
    keys { key(PK; K) { Clustered = true; } }
}
