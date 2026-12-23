tableextension 71304 "Chk RK Paths Z" extends "Chk RK Paths"
{
    fields
    {
        field(71304; PGone; Integer) { }
        field(71305; PLive; Integer) { }
    }
    keys
    {
        key(PGoneKey; PGone) { ObsoleteState = Removed; ObsoleteReason = 'gone'; }
        key(PLiveKey; PLive) { }
    }
}
