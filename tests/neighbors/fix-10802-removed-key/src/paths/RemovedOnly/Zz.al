tableextension 71393 "Chk RK O LiveRem Live" extends "Chk RK O LiveRem"
{
    fields
    {
        field(71393; A; Integer) { }
    }
    keys
    {
        key(AKey; A) {  }
    }
}
tableextension 71395 "Chk RK O TwoRem Low" extends "Chk RK O TwoRem"
{
    fields
    {
        field(71395; A; Integer) { }
    }
    keys
    {
        key(AKey; A) { ObsoleteState = Removed; ObsoleteReason = 'gone'; }
    }
}
tableextension 71397 "Chk RK O DisRem Dis" extends "Chk RK O DisRem"
{
    fields
    {
        field(71397; A; Integer) { }
    }
    keys
    {
        key(AKey; A) { Enabled = false; }
    }
}
