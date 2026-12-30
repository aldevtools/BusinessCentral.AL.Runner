table 65315 "OPM2 Row"
{
    fields { field(1; PK; Integer) { } }
    keys { key(PK; PK) { Clustered = true; } }
}

table 65316 "OPM2 Other"
{
    fields { field(1; PK; Integer) { } }
    keys { key(PK; PK) { Clustered = true; } }
}

codeunit 65315 "OPM2 Log"
{
    SingleInstance = true;

    var
        T: Text;
        W: Integer;

    // Takes a value the cell does not record.
    procedure Use(V: Text)
    begin
    end;

    procedure Add(S: Text)
    begin
        T += S + ';';
    end;

    procedure Take(): Text
    var
        R: Text;
    begin
        R := T;
        T := '';
        exit(R);
    end;

    procedure SetWhich(N: Integer)
    begin
        W := N;
    end;

    procedure Which(): Integer
    begin
        exit(W);
    end;
}
