tableextension 71230 "KPA B Ext" extends "KP Shared A"
{
    fields
    {
        field(71240; YaLive; Integer) { }
        field(71241; YaOff; Integer) { }
        field(71242; YaOffSum; Integer) { }
        field(71243; YaRem; Integer) { }
        field(71244; YaLast; Integer) { }
        field(71245; YaAmt; Decimal) { }
    }
    keys
    {
        key(YaKLive; YaLive) {  }
        key(YaKOff; YaOff) { Enabled = false; }
        key(YaKOffSum; YaOffSum) { Enabled = false; SumIndexFields = YaAmt; }
        key(YaKRem; YaRem) { ObsoleteState = Removed; ObsoleteReason = 'r'; ObsoleteTag = '1.0'; }
        key(YaKLast; YaLast) {  }
    }
}

tableextension 71231 "KPB A Ext" extends "KP Shared B"
{
    fields
    {
        field(71250; YzLive; Integer) { }
        field(71251; YzOff; Integer) { }
        field(71252; YzOffSum; Integer) { }
        field(71253; YzRem; Integer) { }
        field(71254; YzLast; Integer) { }
        field(71255; YzAmt; Decimal) { }
    }
    keys
    {
        key(YzKLive; YzLive) {  }
        key(YzKOff; YzOff) { Enabled = false; }
        key(YzKOffSum; YzOffSum) { Enabled = false; SumIndexFields = YzAmt; }
        key(YzKRem; YzRem) { ObsoleteState = Removed; ObsoleteReason = 'r'; ObsoleteTag = '1.0'; }
        key(YzKLast; YzLast) {  }
    }
}
