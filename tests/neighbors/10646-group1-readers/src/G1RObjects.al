table 97960 "G1R Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Tag; Integer) { }
        field(3; Flag; Boolean) { }
        field(4; Name; Code[20]) { }
        field(5; Amt; Decimal) { }
        field(6; Txt; Text[20]) { }
        field(7; Fl; Code[20]) { FieldClass = FlowFilter; }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByTag; Tag) { }
    }
}

// The same fields, with a subscriber of its insert event.
table 97961 "G1R Sub Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Tag; Integer) { }
        field(3; Flag; Boolean) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 97962 "G1R Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"G1R Sub Row", OnAfterInsertEvent, '', false, false)]
    local procedure OnAfterInsert(var Rec: Record "G1R Sub Row")
    begin
    end;
}

// One table per entry form that no test takes back: such an entry stays for the session.
table 97964 "G1R Dec Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Tag; Integer) { }
        field(3; Flag; Boolean) { }
        field(5; Amt; Decimal) { }
        field(6; Txt; Text[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

// One table per entry form that no test takes back: such an entry stays for the session.
table 97965 "G1R Txt Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Tag; Integer) { }
        field(3; Flag; Boolean) { }
        field(5; Amt; Decimal) { }
        field(6; Txt; Text[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

// One table per entry form that no test takes back: such an entry stays for the session.
table 97966 "G1R Key Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Tag; Integer) { }
        field(3; Flag; Boolean) { }
        field(5; Amt; Decimal) { }
        field(6; Txt; Text[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

// One table per entry form that no test takes back: such an entry stays for the session.
table 97967 "G1R Ref Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Tag; Integer) { }
        field(3; Flag; Boolean) { }
        field(5; Amt; Decimal) { }
        field(6; Txt; Text[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}
