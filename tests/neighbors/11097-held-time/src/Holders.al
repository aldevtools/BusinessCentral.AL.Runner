// One SingleInstance codeunit per held value type, so that no shape reads the value of another.

table 79900 "NB Held Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Stamp; DateTime) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 79901 "NB Hold Variant"
{
    SingleInstance = true;
    var
        V: Variant;

    procedure Hold(T: DateTime) begin V := T; end;

    procedure Held(): DateTime
    var
        T: DateTime;
    begin
        T := V;
        exit(T);
    end;
}

codeunit 79902 "NB Hold Date"
{
    SingleInstance = true;
    var
        D: Date;

    procedure Hold(V: Date) begin D := V; end;

    procedure Held(): Date begin exit(D); end;
}

codeunit 79903 "NB Hold Time"
{
    SingleInstance = true;
    var
        T: Time;

    procedure Hold(V: Time) begin T := V; end;

    procedure Held(): Time begin exit(T); end;
}

codeunit 79904 "NB Hold Text"
{
    SingleInstance = true;
    var
        S: Text;

    procedure Hold(V: DateTime) begin S := Format(V, 0, 9); end;

    procedure Held(): DateTime
    var
        T: DateTime;
    begin
        Evaluate(T, S, 9);
        exit(T);
    end;
}

codeunit 79905 "NB Hold Array"
{
    SingleInstance = true;
    var
        A: array[2] of DateTime;

    procedure Hold(V: DateTime) begin A[1] := V; end;

    procedure Held(): DateTime begin exit(A[1]); end;
}

codeunit 79906 "NB Hold Record"
{
    SingleInstance = true;
    var
        R: Record "NB Held Row" temporary;

    procedure Hold(V: DateTime) begin R.Id := 1; R.Stamp := V; R.Insert(); end;

    procedure Held(): DateTime begin R.Get(1); exit(R.Stamp); end;
}

codeunit 79907 "NB Hold List"
{
    SingleInstance = true;
    var
        L: List of [DateTime];

    procedure Hold(V: DateTime) begin L.Add(V); end;

    procedure Held(): DateTime begin exit(L.Get(1)); end;
}

codeunit 79908 "NB Hold Ahead"
{
    SingleInstance = true;
    var
        T: DateTime;

    procedure Hold(V: DateTime) begin T := V; end;

    procedure Held(): DateTime begin exit(T); end;
}

codeunit 79909 "NB Hold Scalar"
{
    SingleInstance = true;
    var
        T: DateTime;

    procedure Hold(V: DateTime) begin T := V; end;

    procedure Held(): DateTime begin exit(T); end;
}

codeunit 79910 "NB Hold OnRun"
{
    SingleInstance = true;
    var
        T: DateTime;

    procedure Hold(V: DateTime) begin T := V; end;

    procedure Held(): DateTime begin exit(T); end;
}
