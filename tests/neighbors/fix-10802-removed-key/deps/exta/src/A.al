tableextension 71220 "KPA A Ext" extends "KP Shared A"
{
    fields
    {
        field(71220; XaLive; Integer) { }
        field(71221; XaOff; Integer) { }
        field(71222; XaOffSum; Integer) { }
        field(71223; XaRem; Integer) { }
        field(71224; XaLast; Integer) { }
        field(71225; XaAmt; Decimal) { }
    }
    keys
    {
        key(XaKLive; XaLive) {  }
        key(XaKOff; XaOff) { Enabled = false; }
        key(XaKOffSum; XaOffSum) { Enabled = false; SumIndexFields = XaAmt; }
        key(XaKRem; XaRem) { ObsoleteState = Removed; ObsoleteReason = 'r'; ObsoleteTag = '1.0'; }
        key(XaKLast; XaLast) {  }
    }
}

tableextension 71221 "KPB Z Ext" extends "KP Shared B"
{
    fields
    {
        field(71230; XzLive; Integer) { }
        field(71231; XzOff; Integer) { }
        field(71232; XzOffSum; Integer) { }
        field(71233; XzRem; Integer) { }
        field(71234; XzLast; Integer) { }
        field(71235; XzAmt; Decimal) { }
    }
    keys
    {
        key(XzKLive; XzLive) {  }
        key(XzKOff; XzOff) { Enabled = false; }
        key(XzKOffSum; XzOffSum) { Enabled = false; SumIndexFields = XzAmt; }
        key(XzKRem; XzRem) { ObsoleteState = Removed; ObsoleteReason = 'r'; ObsoleteTag = '1.0'; }
        key(XzKLast; XzLast) {  }
    }
}
