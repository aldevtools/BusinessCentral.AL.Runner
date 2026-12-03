table 51280 "NB10128 Int"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 51281 "NB10128 CI"
{
    fields { field(1; C; Code[20]) { } field(2; I; Integer) { } }
    keys { key(PK; C, I) { Clustered = true; } }
}

table 51282 "NB10128 II"
{
    fields { field(1; A; Integer) { } field(2; B; Integer) { } }
    keys { key(PK; A, B) { Clustered = true; } }
}

table 51283 "NB10128 IIC"
{
    fields { field(1; A; Integer) { } field(2; B; Integer) { } field(3; C; Code[20]) { } }
    keys { key(PK; A, B, C) { Clustered = true; } }
}

table 51284 "NB10128 Code"
{
    fields { field(1; C; Code[20]) { } }
    keys { key(PK; C) { Clustered = true; } }
}

table 51285 "NB10128 OptBlank"
{
    fields { field(1; O; Option) { OptionMembers = " ",A,B; } }
    keys { key(PK; O) { Clustered = true; } }
}

table 51286 "NB10128 Holder"
{
    fields { field(1; K; Integer) { } field(2; Rid; RecordId) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 51287 "NB10128 Bool"
{
    fields { field(1; B; Boolean) { } }
    keys { key(PK; B) { Clustered = true; } }
}

table 51288 "NB10128 IC"
{
    fields { field(1; I; Integer) { } field(2; C; Code[20]) { } }
    keys { key(PK; I, C) { Clustered = true; } }
}

table 51289 "NB10128 CO"
{
    fields { field(1; C; Code[20]) { } field(2; O; Option) { OptionMembers = A,B; } }
    keys { key(PK; C, O) { Clustered = true; } }
}
