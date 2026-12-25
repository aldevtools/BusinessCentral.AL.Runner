// The table of the probe (corpus PR 2594), and two Option fields next to it: one whose OptionCaption has no unit in the da-DK
// file, one without an OptionCaption.
table 91600 "LT DK Row"
{
    Caption = 'TC Row Cap';
    DataClassification = SystemMetadata;

    fields
    {
        field(1; K; Integer) { Caption = 'TC Key Cap'; }
        field(2; NoCap; Code[10]) { }
        field(3; Opt; Option)
        {
            OptionMembers = Draft,Posted;
            OptionCaption = 'Draft Cap,Posted Cap';
        }
        field(4; MLField; Text[20]) { CaptionML = ENU = 'ML Field', DAN = 'ML Felt'; }
        field(8; NoUnit; Option)
        {
            OptionMembers = One,Two;
            OptionCaption = 'One Cap,Two Cap';
        }
        field(9; NoOptionCaption; Option) { OptionMembers = Aa,Bb; }
    }
    keys { key(PK; K) { Clustered = true; } }
}
