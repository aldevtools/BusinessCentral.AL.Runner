tableextension 71305 "Chk RK Paths A" extends "Chk RK Paths"
{
    fields
    {
        field(71306; QGone; Integer) { }
        field(71307; QLive; Integer) { }
    }
    keys
    {
        key(QGoneKey; QGone) { ObsoleteState = Removed; ObsoleteReason = 'gone'; }
        key(QLiveKey; QLive) { }
    }
}
