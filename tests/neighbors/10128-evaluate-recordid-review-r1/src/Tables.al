table 51300 "NB10128R OptML"
{
    fields { field(1; O; Option) { OptionMembers = Alpha,Beta; OptionCaptionML = ENU = 'Alpha,Beta'; } }
    keys { key(PK; O) { Clustered = true; } }
}

table 51301 "NB10128R OptCapSame"
{
    fields { field(1; O; Option) { OptionMembers = Alpha,Beta; OptionCaption = 'Alpha,Beta'; } }
    keys { key(PK; O) { Clustered = true; } }
}

table 51302 "NB10128R Opt"
{
    fields { field(1; O; Option) { OptionMembers = Alpha,Beta; } }
    keys { key(PK; O) { Clustered = true; } }
}

table 51303 "NB10128R CodeOptML"
{
    fields { field(1; C; Code[20]) { } field(2; O; Option) { OptionMembers = Alpha,Beta; OptionCaptionML = ENU = 'Alpha,Beta'; } }
    keys { key(PK; C, O) { Clustered = true; } }
}

table 51304 "NB10128R Int"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 51305 "NB10128R OptCapDiff"
{
    fields { field(1; O; Option) { OptionMembers = Alpha,Beta; OptionCaption = 'First,Second'; } }
    keys { key(PK; O) { Clustered = true; } }
}

table 51320 "NB10128R Code"
{
    fields { field(1; C; Code[20]) { } }
    keys { key(PK; C) { Clustered = true; } }
}

table 51321 "NB10128R IntCode"
{
    fields { field(1; I; Integer) { } field(2; C; Code[20]) { } }
    keys { key(PK; I, C) { Clustered = true; } }
}
