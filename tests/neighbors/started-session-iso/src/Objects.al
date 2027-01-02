table 50100 "NB Setup"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Mode; Text[30]) { }
    }
    keys { key(PK; Id) { } }
}

table 50102 "NB Other"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}

codeunit 50100 "NB Note"
{
    procedure Mode(): Text
    var
        Setup: Record "NB Setup";
    begin
        if Setup.Get(1) then
            exit(Setup.Mode);
    end;
}

codeunit 50104 "NB Empty"
{
    trigger OnRun()
    begin
    end;
}
