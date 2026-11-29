interface "NB1 Calc"
{
    procedure Calc(): Integer;
}

codeunit 50100 "NB1 Impl" implements "NB1 Calc"
{
    procedure Calc(): Integer
    begin
        exit(7);
    end;
}

table 50100 "NB1 Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure TInt(): Integer
    begin
        exit(3);
    end;

    procedure TOwnInt(): Integer
    begin
        exit(4);
    end;

    // AL0130 shape 2628 in a table procedure.
    procedure ClearOwn()
    begin
        Clear(TOwnInt());
    end;

    procedure Take(var I: Interface "NB1 Calc"): Integer
    begin
        exit(I.Calc());
    end;

    // AL0133 shape 3833 in a table procedure.
    procedure RunTake(): Integer
    var
        C: Codeunit "NB1 Impl";
    begin
        exit(Take(C));
    end;
}

page 50100 "NB1 Page"
{
    SourceTable = "NB1 Row";
    ApplicationArea = All;

    procedure PgGuids(): array[2] of Guid
    var
        G: array[2] of Guid;
    begin
        exit(G);
    end;

    procedure PgInt(): Integer
    begin
        exit(5);
    end;

    // AL0130 shape 2628 in a page procedure.
    procedure ClearOwn()
    begin
        Clear(PgInt());
    end;

    procedure TakeP(var I: Interface "NB1 Calc"): Integer
    begin
        exit(I.Calc());
    end;

    // AL0133 shape 3833 in a page procedure.
    procedure RunTake(): Integer
    var
        C: Codeunit "NB1 Impl";
    begin
        exit(TakeP(C));
    end;
}

codeunit 50101 "NB1 Provider"
{
    procedure GetGuids(): array[2] of Guid
    var
        G: array[2] of Guid;
    begin
        exit(G);
    end;
}

// AL0130 shape 2628 in a codeunit trigger.
codeunit 50102 "NB1 Clear OnRun"
{
    trigger OnRun()
    begin
        Clear(GetInt());
    end;

    procedure GetInt(): Integer
    begin
        exit(6);
    end;
}

// AL0133 shape 3833 in a codeunit trigger.
codeunit 50103 "NB1 Take OnRun"
{
    trigger OnRun()
    var
        C: Codeunit "NB1 Impl";
    begin
        Take(C);
    end;

    procedure Take(var I: Interface "NB1 Calc")
    begin
    end;
}
