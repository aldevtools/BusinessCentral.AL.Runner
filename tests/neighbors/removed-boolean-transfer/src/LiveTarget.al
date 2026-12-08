// local object: the destination keeps a live field with the retired field's number.
table 99471 "REC Removed Boolean Target"
{
    fields
    {
        field(1; Id; Integer) { }
        field(20; "Feature Enabled"; Boolean) { }
        field(30; Description; Text[30]) { }
    }
    keys { key(PK; Id) { } }
}
