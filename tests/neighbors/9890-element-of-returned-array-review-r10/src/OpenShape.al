// An index call that changes the array a returned row belongs to is not measured: the head refuses the read.
codeunit 50290 "RAX Open"
{
    var
        G: array[2, 3] of Integer;

    local procedure Echo(var A: array[3] of Integer): array[3] of Integer
    begin
        exit(A);
    end;

    local procedure Change(): Integer
    begin
        G[1, 2] := 99;
        exit(2);
    end;

    local procedure Keep(): Integer
    begin
        exit(2);
    end;

    procedure ReadChanged(): Integer
    begin
        G[1, 2] := 7;
        exit(Echo(G[1])[Change()]);
    end;

    procedure ReadKept(): Integer
    begin
        G[1, 2] := 7;
        exit(Echo(G[1])[Keep()]);
    end;
}

codeunit 50291 "RAX T Open"
{
    Subtype = Test;

    [Test]
    procedure Open_RowChanged_Refused()
    var
        P: Codeunit "RAX Open";
    begin
        P.ReadChanged();
    end;

    [Test]
    procedure Open_RowKept_Reads()
    var
        P: Codeunit "RAX Open";
    begin
        if P.ReadKept() <> 7 then
            Error('7 expected');
    end;
}
