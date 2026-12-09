// Stands in for a table of Microsoft's: an app whose publisher is Microsoft (neighbor apps stay small; Base Application does not fit the
// memory limit of the neighbor run). No Microsoft code.
table 50550 "NB Ms Row"
{
    fields { field(1; Code; Code[10]) { } field(2; Description; Text[30]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 50551 "NB Ms Other Row"
{
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 50552 "NB Ms Order Row"
{
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 50553 "NB Ms Name Row"
{
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 50554 "NB Ms Mixed Row"
{
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 50555 "NB Ms Modify Row"
{
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 50556 "NB Ms Skip Row"
{
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 50557 "NB Ms Del Row"
{
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 50558 "NB Ms MixMod Row"
{
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}
