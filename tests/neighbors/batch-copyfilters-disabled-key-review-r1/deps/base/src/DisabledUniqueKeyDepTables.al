// Tables of another app with a disabled and an enabled unique key, read by test codeunit 73714.
// Values measured on BC 28.5.
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-insert-method
// Scope: in-scope
// Fixtures used: none
table 60700 "LT DKS Dep Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Code[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(K; Name) { Unique = true; Enabled = false; }
    }
}

table 60701 "LT DKS Dep Ena"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Code[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(K; Name) { Unique = true; }
    }
}
