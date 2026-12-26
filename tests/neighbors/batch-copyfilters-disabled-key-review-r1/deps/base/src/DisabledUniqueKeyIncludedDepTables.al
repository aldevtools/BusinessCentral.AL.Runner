// Tables of another app with disabled keys that have IncludedFields, and with an enabled unique key, read by test codeunits 73720 and 73721.
// Values measured on BC 28.5.
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-insert-method
// Scope: in-scope
// Fixtures used: none
// local object: another app must declare these tables
table 60703 "LT DKS Dep Inc"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Code[20]) { }
        field(3; Amount; Decimal) { }
        field(4; Code2; Code[20]) { }
        field(5; F3; Integer) { }
        field(6; F4; Integer) { }
        field(7; F5; Integer) { }
        field(8; F6; Integer) { }
        field(9; F7; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(K2; Name) { Enabled = false; IncludedFields = Amount; }
        key(K3; Code2) { Unique = true; Enabled = false; IncludedFields = Amount; }
        key(K4; F3) { IncludedFields = Amount; }
        key(K5; F4) { Enabled = false; }
        key(K6; F5) { Enabled = false; IncludedFields = F3; SumIndexFields = Amount; }
        key(K7; F6) { Enabled = false; IncludedFields = Amount; ObsoleteState = Pending; ObsoleteReason = 'x'; ObsoleteTag = '1'; }
        key(K8; F7) { Enabled = false; IncludedFields = Amount; MaintainSqlIndex = false; }
    }
}
table 60704 "LT DKS Dep Ref Ena"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Code[20]) { }
        field(3; Mode; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(K; Name) { Unique = true; }
    }
}
