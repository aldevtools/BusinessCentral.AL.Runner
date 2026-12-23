table 71200 "KP Dep Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; DLive; Integer) { }
        field(3; DOff; Integer) { }
        field(4; DOffSum; Integer) { }
        field(5; DOffUni; Integer) { }
        field(6; DOffPend; Integer) { }
        field(7; DRem; Integer) { }
        field(8; DRemAll; Integer) { }
        field(9; DLast; Integer) { }
        field(10; DAmt; Decimal) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(DKLive; DLive) {  }
        key(DKOff; DOff) { Enabled = false; }
        key(DKOffSum; DOffSum) { Enabled = false; SumIndexFields = DAmt; }
        key(DKOffUni; DOffUni) { Enabled = false; Unique = true; }
        key(DKOffPend; DOffPend) { Enabled = false; ObsoleteState = Pending; ObsoleteReason = 'r'; ObsoleteTag = '1.0'; }
        key(DKRem; DRem) { ObsoleteState = Removed; ObsoleteReason = 'r'; ObsoleteTag = '1.0'; }
        key(DKRemAll; DRemAll) { Enabled = false; Unique = true; SumIndexFields = DAmt; ObsoleteState = Removed; ObsoleteReason = 'r'; ObsoleteTag = '1.0'; }
        key(DKLast; DLast) {  }
    }
}

table 71201 "KP Shared A"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; SALive; Integer) { }
        field(3; SAOff; Integer) { }
        field(4; SARem; Integer) { }
        field(5; SAAmt; Decimal) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(SAKLive; SALive) {  }
        key(SAKOff; SAOff) { Enabled = false; }
        key(SAKRem; SARem) { ObsoleteState = Removed; ObsoleteReason = 'r'; ObsoleteTag = '1.0'; }
    }
}

table 71202 "KP Shared B"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; SBLive; Integer) { }
        field(3; SBOff; Integer) { }
        field(4; SBRem; Integer) { }
        field(5; SBAmt; Decimal) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(SBKLive; SBLive) {  }
        key(SBKOff; SBOff) { Enabled = false; }
        key(SBKRem; SBRem) { ObsoleteState = Removed; ObsoleteReason = 'r'; ObsoleteTag = '1.0'; }
    }
}
