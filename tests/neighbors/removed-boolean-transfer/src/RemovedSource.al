// local object: the source field has ObsoleteState = Removed.
table 99470 "REC Removed Boolean Source"
{
    fields
    {
        field(1; Id; Integer) { }
        field(20; "Feature Enabled"; Boolean)
        {
            ObsoleteState = Removed;
            ObsoleteReason = 'Neutral fixture for a retired field.';
            ObsoleteTag = '1.0';
        }
        field(30; Description; Text[30]) { }
    }
    keys { key(PK; Id) { } }
}
