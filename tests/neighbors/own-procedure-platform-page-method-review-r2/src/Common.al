table 65360 "OPR2 Row"
{
    fields { field(1; PK; Integer) { } }
    keys { key(PK; PK) { Clustered = true; } }
}

table 65361 "OPR2 Other"
{
    fields { field(1; PK; Integer) { } }
    keys { key(PK; PK) { Clustered = true; } }
}

codeunit 65360 "OPR2 Log"
{
    SingleInstance = true;

    var
        T: Text;
        W: Integer;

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
