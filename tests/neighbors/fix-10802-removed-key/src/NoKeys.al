table 71301 "Chk RK NK Live Gone"
{
    fields
    {
        field(1; Id; Integer) { }
    }
}

tableextension 71301 "Chk RK NK Live Gone Ext" extends "Chk RK NK Live Gone"
{
    fields
    {
        field(71301; ELive; Integer) { }
        field(71302; EGone; Integer) { }
    }
    keys
    {
        key(ELiveKey; ELive) { }
        key(EGoneKey; EGone) { ObsoleteState = Removed; ObsoleteReason = 'gone'; }
    }
}

table 71302 "Chk RK NK Live"
{
    fields
    {
        field(1; Id; Integer) { }
    }
}

tableextension 71302 "Chk RK NK Live Ext" extends "Chk RK NK Live"
{
    fields
    {
        field(71303; ELive; Integer) { }
    }
    keys
    {
        key(ELiveKey; ELive) { }
    }
}
